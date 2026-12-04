import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bootstrap/providers.dart';
import '../application/character_voice.dart';
import '../domain/character_models.dart';
import '../domain/reaction_engine.dart';
import 'character_portrait.dart';
import '../../../platform/tts/tts_model_store.dart';

const _expressionLabels = {
  Expressions.neutral: 'Netral',
  Expressions.happy: 'Senang',
  Expressions.proud: 'Bangga',
  Expressions.worried: 'Cemas',
  Expressions.angry: 'Kesal',
  Expressions.shocked: 'Kaget',
};

/// Full-size art of one character: sprite and chibi, every expression,
/// profile and a sample line at the chosen affection tier.
class CharacterGalleryScreen extends ConsumerStatefulWidget {
  const CharacterGalleryScreen({super.key, required this.characterKey});
  final String characterKey;

  @override
  ConsumerState<CharacterGalleryScreen> createState() => _CharacterGalleryScreenState();
}

class _CharacterGalleryScreenState extends ConsumerState<CharacterGalleryScreen> {
  /// TTS when enabled (and a model is installed), else the babble clip.
  Future<void> _play(LoadedCharacter c, ComposedLine composed, String text, CharacterSettings settings) async {
    if (settings.voiceMuted) return;
    final line = composed.line;
    final player = ref.read(voicePlayerProvider);
    String? path;
    TtsModelInfo? model;
    if (settings.voiceMode == VoiceMode.tts) {
      try {
        model = await ref.read(ttsModelProvider.future);
      } catch (_) {}
    }
    if (!mounted) return;
    if (settings.voiceMode == VoiceMode.tts && model != null) {
      final req = speechRequestFor(
        composed: composed,
        subtitleText: text,
        tone: line.tone,
        profile: c.profile,
        model: model,
        lang: settings.speechLanguage,
      );
      if (req != null) {
        path = (await ref
                .read(characterVoiceServiceProvider)
                .speakRequest(c.profile, req,
                    override: ref.read(voiceOverridesProvider).value?[c.profile.key],
                    roster: [for (final x in ref.read(loadedCharactersProvider).value ?? const <LoadedCharacter>[]) x.profile]))
            ?.path;
      }
    }
    if (path == null) {
      final reader = ref.read(packReadersProvider)[c.profile.packId];
      final clips = c.voiceClips[line.tone] ?? c.voiceClips[Tone.neutral];
      if (reader == null || clips == null || clips.isEmpty) return;
      path = reader.resolve(line.clip ?? clips.first);
    }
    if (!mounted) return;
    await player.stop();
    await player.play(path, volume: settings.volume);
  }

  String _expression = Expressions.neutral;
  ArtStyle? _style;
  int _sample = 0;

  @override
  Widget build(BuildContext context) {
    final chars = ref.watch(loadedCharactersProvider).value ?? const <LoadedCharacter>[];
    final c = chars.where((x) => x.profile.key == widget.characterKey).firstOrNull;
    if (c == null) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    final settings = ref.watch(characterSettingsProvider).asData?.value ?? const CharacterSettings();
    final pref = ref.watch(characterPreferencesProvider).asData?.value[c.profile.key];
    final tier = c.profile.clampTier(pref?.tier ?? AffectionTier.friendly);
    final style = CharacterPortrait.effectiveStyle(c, _style ?? settings.artStyle);
    final p = c.profile;
    final theme = Color(p.themeColor);
    final t = Theme.of(context).textTheme;

    final contexts = [for (final ctx in ReactionContexts.events) if (ReactionEngine.linesFor(c, ctx, tier).isNotEmpty) ctx];
    final ctx = contexts.isEmpty ? null : contexts[_sample % contexts.length];
    final options = ctx == null ? const <DialogueLine>[] : ReactionEngine.linesFor(c, ctx, tier);
    final seed = ReactionEngine.fnv1a('gallery/${p.key}/$_sample');
    final line = options.isEmpty ? null : options[seed % options.length];

    final art = LayoutBuilder(builder: (context, box) {
      final maxH = (MediaQuery.sizeOf(context).height * 0.55).clamp(220.0, 460.0);
      final h = (box.maxWidth / (style == ArtStyle.sprite ? 0.75 : 1)).clamp(200.0, maxH);
      return Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: CharacterPortrait(
            key: ValueKey('$style/$_expression'),
            character: c,
            expression: _expression,
            style: style,
            size: h,
            radius: 24,
            contain: CharacterPortrait.isRaster(c, style, _expression),
          ),
        ),
      );
    });

    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(p.displayName, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Wrap(spacing: 6, runSpacing: 6, children: [
        Chip(label: Text(p.franchise), backgroundColor: theme.withValues(alpha: 0.15)),
        Chip(label: Text('Memanggilmu "${p.addressAs}"')),
        Chip(label: Text(tier.label)),
      ]),
      if (p.tagline != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(p.tagline!)),
      const SizedBox(height: 8),
      Text('Sifat: ${p.traits.join(', ')}', style: t.bodySmall),
      const SizedBox(height: 16),
      SegmentedButton<ArtStyle>(
        showSelectedIcon: false,
        segments: [
          for (final a in ArtStyle.values)
            ButtonSegment(
              value: a,
              label: Text(a.label),
              enabled: a == ArtStyle.sprite ? c.spriteFiles.isNotEmpty : c.expressionFiles.isNotEmpty,
            ),
        ],
        selected: {style},
        onSelectionChanged: (s) => setState(() => _style = s.first),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final e in Expressions.all)
          ChoiceChip(
            label: Text(_expressionLabels[e] ?? e),
            selected: _expression == e,
            onSelected: (_) => setState(() => _expression = e),
          ),
      ]),
      if (line != null) ...[
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border(left: BorderSide(color: theme, width: 4)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ctx!, style: t.labelSmall),
            const SizedBox(height: 4),
            Text(ReactionEngine.render(ReactionEngine.compose(c, line, tier, seed), p)),
          ]),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              setState(() => _sample++);
              final ctxNext = contexts[_sample % contexts.length];
              final opts = ReactionEngine.linesFor(c, ctxNext, tier);
              final seedNext = ReactionEngine.fnv1a('gallery/${p.key}/$_sample');
              final next = opts[seedNext % opts.length];
              setState(() => _expression =
                  c.expressionFiles.containsKey(next.expression) || c.spriteFiles.containsKey(next.expression)
                      ? next.expression
                      : Expressions.neutral);
              final parts = ReactionEngine.composeParts(c, next, tier, seedNext);
              _play(c, parts, ReactionEngine.render(parts.text, p), settings);
            },
            icon: const Icon(Icons.navigate_next),
            label: const Text('Dialog lain'),
          ),
        ),
      ],
      if (ref.watch(ttsModelProvider).value != null) ...[
        const SizedBox(height: 8),
        _VoiceTuner(
          character: c,
          onPreview: () {
            if (line == null) return;
            final parts = ReactionEngine.composeParts(c, line, tier, seed);
            _play(c, parts, ReactionEngine.render(parts.text, p), settings.copyWith(voiceMode: VoiceMode.tts));
          },
        ),
      ],
    ]);

    return Scaffold(
      appBar: AppBar(title: Text(p.displayName)),
      body: LayoutBuilder(builder: (context, box) {
        if (box.maxWidth >= 760) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 340, child: art),
              const SizedBox(width: 24),
              Expanded(child: SingleChildScrollView(child: info)),
            ]),
          );
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(width: box.maxWidth.clamp(0, 320).toDouble(), child: art),
          const SizedBox(height: 16),
          info,
        ]);
      }),
    );
  }
}

/// Per-character TTS fine-tuning (pitch/tempo multipliers).
class _VoiceTuner extends ConsumerWidget {
  const _VoiceTuner({required this.character, required this.onPreview});
  final LoadedCharacter character;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = character.profile.key;
    final o = ref.watch(voiceOverridesProvider).value?[key] ?? const VoiceOverride();
    final model = ref.watch(ttsModelProvider).value;
    final repo = ref.read(characterRepositoryProvider);
    final roster = [for (final x in ref.watch(loadedCharactersProvider).value ?? const <LoadedCharacter>[]) x.profile];
    final params =
        model == null ? null : CharacterVoiceService.paramsFor(character.profile, model, override: o, roster: roster);
    void save(VoiceOverride v) => repo.saveVoiceOverride(key, v);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Suara TTS', style: Theme.of(context).textTheme.titleSmall),
            const Spacer(),
            if (params != null)
              Text('nada ×${params.pitch.toStringAsFixed(2)} · tempo ×${params.speed.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall),
          ]),
          Row(children: [
            const SizedBox(width: 56, child: Text('Nada')),
            Expanded(
              child: Slider(
                value: o.pitch,
                min: 0.75,
                max: 1.35,
                divisions: 24,
                label: '×${o.pitch.toStringAsFixed(2)}',
                onChanged: (v) => save(VoiceOverride(pitch: v, speed: o.speed, speakerId: o.speakerId)),
              ),
            ),
          ]),
          Row(children: [
            const SizedBox(width: 56, child: Text('Tempo')),
            Expanded(
              child: Slider(
                value: o.speed,
                min: 0.7,
                max: 1.4,
                divisions: 28,
                label: '×${o.speed.toStringAsFixed(2)}',
                onChanged: (v) => save(VoiceOverride(pitch: o.pitch, speed: v, speakerId: o.speakerId)),
              ),
            ),
          ]),
          if (model != null && model.numSpeakers > 1)
            Row(children: [
              const SizedBox(width: 56, child: Text('Suara')),
              Expanded(
                child: Slider(
                  value: (o.speakerId ?? params!.speakerId).toDouble(),
                  min: 0,
                  max: (model.numSpeakers - 1).toDouble(),
                  divisions: model.numSpeakers - 1,
                  label: () {
                    final sid = o.speakerId ?? params!.speakerId;
                    final hz = model.speakerHz != null && sid < model.speakerHz!.length ? model.speakerHz![sid] : null;
                    final female = model.speakerFemale != null && sid < model.speakerFemale!.length
                        ? model.speakerFemale![sid]
                        : (hz ?? 0) >= CharacterVoiceService.femaleHz;
                    return hz == null ? '#$sid' : '#$sid ${female ? '♀' : '♂'} ${hz.round()} Hz';
                  }(),
                  onChanged: (v) => save(VoiceOverride(pitch: o.pitch, speed: o.speed, speakerId: v.round())),
                ),
              ),
            ]),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => repo.saveVoiceOverride(key, null), child: const Text('Reset')),
            FilledButton.tonalIcon(onPressed: onPreview, icon: const Icon(Icons.play_arrow), label: const Text('Dengar')),
          ]),
        ]),
      ),
    );
  }
}
