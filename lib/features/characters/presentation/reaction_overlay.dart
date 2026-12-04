import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bootstrap/providers.dart';
import '../domain/character_models.dart';
import 'character_portrait.dart';
import 'reaction_voice.dart';
import 'scene_widgets.dart';

/// Shows character reactions above the app content. Two presentations
/// (user setting): a full-screen visual-novel scene that stays until it is
/// tapped, or a small card that hides itself. Neither affects ledger state.
class ReactionOverlay extends ConsumerStatefulWidget {
  const ReactionOverlay({super.key, required this.child, this.bottomInset = 88});
  final Widget child;
  final double bottomInset;

  @override
  ConsumerState<ReactionOverlay> createState() => _ReactionOverlayState();
}

class _ReactionOverlayState extends ConsumerState<ReactionOverlay> {
  StreamSubscription<Reaction>? _sub;
  Timer? _hide;
  Timer? _waitForHome;

  /// The reaction on screen (card or scene).
  final _current = ValueNotifier<Reaction?>(null);

  /// Number of queued reactions (shown in the scene).
  final _pending = ValueNotifier<int>(0);

  /// Important reactions waiting for the current one (max 3).
  final _queue = <Reaction>[];

  ReactionDisplay _display = ReactionDisplay.scene;
  Route<void>? _scene;
  int _cardRun = 0;

  // Looked up in didChangeDependencies, never from timers or callbacks:
  // an `X.of(context)` call from an element that is being deactivated
  // leaves a stale dependency behind (framework assertion
  // `_dependents.isEmpty`).
  ModalRoute<Object?>? _route;
  NavigatorState? _navigator;

  @override
  void initState() {
    super.initState();
    _sub = ref.read(reactionBusProvider).stream.listen(show);
    ref.listenManual(characterSettingsProvider, (_, next) {
      final d = next.asData?.value.display;
      if (d != null) _display = d;
    }, fireImmediately: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _navigator = Navigator.maybeOf(context);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _hide?.cancel();
    _waitForHome?.cancel();
    final scene = _scene;
    _scene = null;
    // Not while the tree is being torn down: remove the route next frame.
    if (scene != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scene.isActive) scene.navigator?.removeRoute(scene);
      });
    }
    _current.dispose();
    _pending.dispose();
    super.dispose();
  }

  void show(Reaction r) {
    if (!mounted) return;
    final current = _current.value;
    final important = r.priority >= ReactionContexts.importantPriority;
    if (current == null) {
      _present(r);
    } else if (_scene != null || _waitForHome != null) {
      // Never cut a line the user is reading: a more important reaction
      // goes next, other important ones wait their turn.
      if (r.priority > current.priority) {
        _enqueue(r, front: true);
      } else if (important) {
        _enqueue(r);
      }
    } else if (r.priority > current.priority) {
      if (current.priority >= ReactionContexts.importantPriority) _enqueue(current, front: true);
      _present(r);
    } else if (important) {
      _enqueue(r);
    }
    // Minor reactions arriving while one is visible are dropped.
  }

  void _enqueue(Reaction r, {bool front = false}) {
    if (_queue.any((q) => q.eventId == r.eventId)) return;
    front ? _queue.insert(0, r) : _queue.add(r);
    if (_queue.length > 3) _queue.removeLast();
    _pending.value = _queue.length;
  }

  void _present(Reaction r) {
    _hide?.cancel();
    final run = ++_cardRun;
    if (_scene == null && _display == ReactionDisplay.card) {
      setState(() => _current.value = r);
      // Stay until the voice has finished (TTS of a new line can take a
      // few seconds), at least long enough to read, at most ~30 s.
      final minMs = (3500 + r.text.length * 45).clamp(4000, 11000);
      final started = DateTime.now();
      unawaited(() async {
        await _speak(r).timeout(const Duration(seconds: 25), onTimeout: () {});
        if (!mounted || run != _cardRun || _current.value?.eventId != r.eventId) return;
        final left = minMs - DateTime.now().difference(started).inMilliseconds;
        _hide = Timer(Duration(milliseconds: left > 1500 ? left : 1500), _dismiss);
      }());
      return;
    }
    _current.value = r;
    if (_scene != null) {
      unawaited(_speak(r));
    } else {
      _openScene();
    }
  }

  /// Opens the scene once this screen is the top route. Forms and sheets
  /// close themselves right after saving (`Navigator.pop`); opening the
  /// scene before that would let their pop close the scene instead. It
  /// also keeps the scene from covering the settings screens.
  void _openScene() {
    _waitForHome?.cancel();
    _waitForHome = null;
    var tries = 0;
    void attempt() {
      _waitForHome = null;
      if (!mounted || _current.value == null || _scene != null) return;
      final route = _route;
      final navigator = _navigator;
      if (navigator == null) return;
      if (route != null && !route.isCurrent) {
        // Give up after ~30 s; the reaction is dropped silently.
        if (++tries > 200) {
          _clear();
        } else {
          _waitForHome = Timer(const Duration(milliseconds: 150), attempt);
        }
        return;
      }
      final scene = PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => ReactionScene(
          current: _current,
          pending: _pending,
          onAdvance: _dismiss,
          onSkip: _skipAll,
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
      );
      _scene = scene;
      unawaited(navigator.push(scene).then((_) {
        // Closed by the back button (or by us): forget the rest.
        if (_scene != scene) return;
        _scene = null;
        unawaited(ref.read(voicePlayerProvider).stop().catchError((_) {}));
        _clear();
      }));
      final r = _current.value;
      if (r != null) unawaited(_speak(r));
    }

    attempt();
  }

  Future<void> _speak(Reaction r) =>
      speakReaction(ref, r, isCurrent: () => mounted && _current.value?.eventId == r.eventId);

  /// Next reaction in the queue, or close.
  void _dismiss() {
    _hide?.cancel();
    _cardRun++;
    if (!mounted) return;
    if (_scene != null) unawaited(ref.read(voicePlayerProvider).stop().catchError((_) {}));
    if (_queue.isNotEmpty) {
      final next = _queue.removeAt(0);
      _pending.value = _queue.length;
      _present(next);
      return;
    }
    final scene = _scene;
    _scene = null;
    if (scene != null && scene.isActive) scene.navigator?.removeRoute(scene);
    _clear();
  }

  void _skipAll() {
    _queue.clear();
    _pending.value = 0;
    _dismiss();
  }

  void _clear() {
    _hide?.cancel();
    _waitForHome?.cancel();
    _waitForHome = null;
    _queue.clear();
    if (!mounted) return;
    _pending.value = 0;
    setState(() => _current.value = null);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final card = _scene == null && _waitForHome == null && _display == ReactionDisplay.card ? _current.value : null;
    return Stack(children: [
      widget.child,
      Positioned(
        left: wide ? null : 12,
        right: 12,
        bottom: widget.bottomInset + MediaQuery.paddingOf(context).bottom,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (child, anim) => SlideTransition(
            position: Tween(begin: const Offset(0, 0.25), end: Offset.zero)
                .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: card == null
              ? const SizedBox.shrink()
              : ConstrainedBox(
                  key: ValueKey(card.eventId),
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: ReactionCard(reaction: card, onClose: _dismiss),
                ),
        ),
      ),
    ]);
  }
}

/// Opens a one-off reaction (e.g. a preview) in the user's display style.
Future<void> showReactionPreview(BuildContext context, Reaction r, ReactionDisplay display) {
  if (display == ReactionDisplay.card) {
    return showDialog<void>(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ReactionCard(reaction: r, onClose: () => Navigator.pop(c)),
        ),
      ),
    );
  }
  final current = ValueNotifier<Reaction?>(r);
  final pending = ValueNotifier<int>(0);
  late final Route<void> route;
  void close() {
    if (route.isActive) route.navigator?.removeRoute(route);
  }

  route = PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) => ReactionScene(current: current, pending: pending, onAdvance: close, onSkip: close),
    transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
  );
  return Navigator.of(context).push(route).whenComplete(() {
    current.dispose();
    pending.dispose();
  });
}

/// Full-screen visual-novel presentation: the character fills the screen
/// over a themed backdrop and the line types out in a dialogue box near
/// the bottom. A tap finishes the typing, the next tap advances (next
/// queued reaction or close). Nothing hides on its own.
class ReactionScene extends ConsumerStatefulWidget {
  const ReactionScene({
    super.key,
    required this.current,
    required this.pending,
    required this.onAdvance,
    required this.onSkip,
  });

  final ValueListenable<Reaction?> current;
  final ValueListenable<int> pending;
  final VoidCallback onAdvance;
  final VoidCallback onSkip;

  @override
  ConsumerState<ReactionScene> createState() => _ReactionSceneState();
}

class _ReactionSceneState extends ConsumerState<ReactionScene> with TickerProviderStateMixin {
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  late final AnimationController _type = AnimationController(vsync: this);
  late final AnimationController _blink =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);
  Reaction? _shown;

  @override
  void initState() {
    super.initState();
    widget.current.addListener(_onReaction);
    _onReaction();
  }

  @override
  void dispose() {
    widget.current.removeListener(_onReaction);
    _type.dispose();
    _blink.dispose();
    super.dispose();
  }

  void _onReaction() {
    final r = widget.current.value;
    if (r == null || r.eventId == _shown?.eventId) return;
    _shown = r;
    _type
      ..duration = Duration(milliseconds: (r.text.length * 28).clamp(300, 3000))
      ..value = 0;
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _shown?.eventId != r.eventId) return;
      if (_reduceMotion) {
        _type.value = 1;
      } else {
        _type.forward();
      }
    });
  }

  void _tap() {
    if (_type.value < 1) {
      _type.value = 1;
    } else {
      widget.onAdvance();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _shown;
    if (r == null) return const SizedBox.shrink();
    final p = r.character.profile;
    final media = MediaQuery.of(context);
    final textTheme = Theme.of(context).textTheme;
    final box = SceneDialogueBox(
      profile: p,
      text: r.text,
      typing: _type,
      blink: _blink,
      badge: ValueListenableBuilder<int>(
        valueListenable: widget.pending,
        builder: (_, n, _) =>
            n == 0 ? const SizedBox.shrink() : Text('+$n', style: textTheme.labelSmall?.copyWith(color: Colors.white54)),
      ),
    );

    return Semantics(
      liveRegion: true,
      button: true,
      label: '${p.displayName}: ${r.text}',
      hint: 'Ketuk untuk lanjut',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(fit: StackFit.expand, children: [
            SceneBackdrop(profile: p),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              top: media.padding.top + 28,
              child: SceneCharacter(character: r.character, expression: r.expression),
            ),
            Positioned(
              top: media.padding.top + 4,
              right: 8,
              child: Row(children: [
                const SceneMuteButton(),
                SceneButton(tooltip: 'Lewati', icon: Icons.fast_forward, onPressed: widget.onSkip),
              ]),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + media.padding.bottom),
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 880), child: box),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}


class ReactionCard extends ConsumerWidget {
  const ReactionCard({super.key, required this.reaction, this.onClose});
  final Reaction reaction;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = reaction.character.profile;
    final theme = Color(p.themeColor);
    final accent = Color(p.accentColor);
    final settings = ref.watch(characterSettingsProvider).asData?.value ?? const CharacterSettings();
    final scheme = Theme.of(context).colorScheme;

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      color: scheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onClose,
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: theme, width: 6))),
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CharacterPortrait(
              character: reaction.character,
              expression: reaction.expression,
              // Half-body sprites get more room (visual-novel look).
              size: CharacterPortrait.effectiveStyle(reaction.character, settings.artStyle) == ArtStyle.sprite ? 128 : 84,
              radius: 16,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(p.displayName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(color: theme, borderRadius: BorderRadius.circular(6)),
                    child: Text(p.franchise,
                        style: TextStyle(fontSize: 10, color: accent, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis),
                  ),
                ]),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(theme.withValues(alpha: 0.12), scheme.surface),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(14),
                      bottomLeft: Radius.circular(14),
                      bottomRight: Radius.circular(14),
                    ),
                  ),
                  child: _Typewriter(text: reaction.text, key: ValueKey(reaction.eventId)),
                ),
              ]),
            ),
            Column(children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Tutup',
                icon: const Icon(Icons.close, size: 18),
                onPressed: onClose,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: settings.voiceMuted ? 'Nyalakan suara' : 'Bisukan suara',
                icon: Icon(settings.voiceMuted ? Icons.volume_off : Icons.volume_up, size: 18),
                onPressed: () {
                  if (!settings.voiceMuted) ref.read(voicePlayerProvider).stop();
                  ref.read(characterRepositoryProvider).saveSettings(settings.copyWith(voiceMuted: !settings.voiceMuted));
                },
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Typewriter extends StatefulWidget {
  const _Typewriter({super.key, required this.text});
  final String text;

  @override
  State<_Typewriter> createState() => _TypewriterState();
}

class _TypewriterState extends State<_Typewriter> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.text.length * 22).clamp(300, 2500)),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) return Text(widget.text);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final n = (widget.text.length * _c.value).round();
        // Reserve the final layout height to avoid the card jumping.
        return Stack(children: [
          Opacity(opacity: 0, child: Text(widget.text)),
          Text(widget.text.substring(0, n)),
        ]);
      },
    );
  }
}
