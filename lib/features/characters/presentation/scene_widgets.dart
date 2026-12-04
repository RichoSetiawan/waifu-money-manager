import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bootstrap/providers.dart';
import '../domain/character_models.dart';
import 'character_portrait.dart';

/// Pieces of the full-screen visual-novel scene, shared by reactions and
/// the work alarm.

/// Themed backdrop that cross-fades between characters.
class SceneBackdrop extends StatelessWidget {
  const SceneBackdrop({super.key, required this.profile});
  final CharacterProfile profile;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        // SizedBox.expand: AnimatedSwitcher lays its child out loosely, and
        // a bare CustomPaint would end up 0×0.
        child: SizedBox.expand(key: ValueKey(profile.key), child: SpriteBackdrop(profile: profile)),
      );
}

/// The character filling the screen above the dialogue box.
class SceneCharacter extends ConsumerWidget {
  const SceneCharacter({super.key, required this.character, required this.expression});
  final LoadedCharacter character;
  final String expression;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(characterSettingsProvider).asData?.value ?? const CharacterSettings();
    final sprite = CharacterPortrait.effectiveStyle(character, settings.artStyle) == ArtStyle.sprite;
    final art = LayoutBuilder(builder: (context, box) {
      if (!sprite) {
        final size = (box.maxWidth * 0.7).clamp(160.0, 320.0);
        return Align(
          alignment: const Alignment(0, -0.2),
          child: CharacterPortrait(character: character, expression: expression, size: size, radius: 32),
        );
      }
      if (CharacterPortrait.isRaster(character, ArtStyle.sprite, expression)) {
        // User art / animation of any shape, standing just above the lower
        // part of the dialogue box. The box may be up to 1.6× the screen
        // width: tall art is shown whole, square or wide art gets bigger
        // and only loses a little at the sides (the character is centred).
        final w = box.maxWidth * 1.6;
        return Padding(
          padding: const EdgeInsets.only(bottom: 110),
          child: OverflowBox(
            maxWidth: w,
            alignment: Alignment.bottomCenter,
            child: CharacterPortrait(
              character: character,
              expression: expression,
              style: ArtStyle.sprite,
              size: box.maxHeight - 110,
              width: w,
              radius: 0,
              backdrop: false,
              contain: true,
            ),
          ),
        );
      }
      // As tall as the screen allows, but no wider than ~1.4× the screen
      // so a phone still shows the whole upper body rather than a giant
      // face. The dialogue box overlaps the lower body, like a visual novel.
      final h = box.maxHeight.clamp(0.0, box.maxWidth * 1.9);
      return OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        alignment: Alignment.bottomCenter,
        child: CharacterPortrait(
          character: character,
          expression: expression,
          style: ArtStyle.sprite,
          size: h,
          radius: 0,
          backdrop: false,
        ),
      );
    });
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.03), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey('${character.profile.key}/$expression'), child: art),
    );
  }
}

/// Dark dialogue box: name plate, the line typing out, and a blinking ▼
/// once it is complete.
class SceneDialogueBox extends StatelessWidget {
  const SceneDialogueBox({
    super.key,
    required this.profile,
    required this.text,
    required this.typing,
    required this.blink,
    this.badge,
    this.footer,
  });

  final CharacterProfile profile;
  final String text;

  /// 0..1 progress of the typewriter.
  final Animation<double> typing;
  final Animation<double> blink;

  /// Small text left of the ▼ (e.g. "+2" queued reactions).
  final Widget? badge;

  /// Extra content under the text (e.g. alarm buttons).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Color(profile.themeColor);
    final accent = Color(profile.accentColor);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 140),
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xE6121219), Color(0xF20A0A10)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color.lerp(theme, Colors.white, 0.25)!.withValues(alpha: 0.7), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(profile.displayName,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(profile.franchise,
                overflow: TextOverflow.ellipsis, style: textTheme.labelSmall?.copyWith(color: Colors.white60)),
          ),
        ]),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: typing,
          builder: (context, _) {
            final n = (text.length * typing.value).round().clamp(0, text.length);
            final style = textTheme.bodyLarge?.copyWith(color: Colors.white, height: 1.45, fontSize: 16.5);
            // Reserve the final height so the box does not grow while typing.
            return Stack(children: [
              Opacity(opacity: 0, child: Text(text, style: style)),
              Text(text.substring(0, n), style: style),
            ]);
          },
        ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          ?badge,
          AnimatedBuilder(
            animation: typing,
            builder: (_, _) => Opacity(
              opacity: typing.value >= 1 ? 1 : 0,
              child: FadeTransition(
                opacity: Tween(begin: 0.25, end: 1.0).animate(blink),
                child: Icon(Icons.arrow_drop_down, color: accent, size: 26),
              ),
            ),
          ),
        ]),
        ?footer,
      ]),
    );
  }
}

/// Round translucent icon button over the scene.
class SceneButton extends StatelessWidget {
  const SceneButton({super.key, required this.tooltip, required this.icon, required this.onPressed});
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(backgroundColor: const Color(0x59000000), foregroundColor: Colors.white),
        icon: Icon(icon, size: 20),
      );
}

/// Mute toggle for the scene's top-right corner.
class SceneMuteButton extends ConsumerWidget {
  const SceneMuteButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(characterSettingsProvider).asData?.value ?? const CharacterSettings();
    return SceneButton(
      tooltip: settings.voiceMuted ? 'Nyalakan suara' : 'Bisukan suara',
      icon: settings.voiceMuted ? Icons.volume_off : Icons.volume_up,
      onPressed: () {
        if (!settings.voiceMuted) ref.read(voicePlayerProvider).stop();
        ref.read(characterRepositoryProvider).saveSettings(settings.copyWith(voiceMuted: !settings.voiceMuted));
      },
    );
  }
}
