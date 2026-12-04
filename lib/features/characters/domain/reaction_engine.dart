import '../../../core/events/domain_event.dart';
import 'character_models.dart';

/// Deterministic, rule-based reaction selection (TDD §7.2, ADVISE §8).
///
/// EVENT + PERSONALITY (pack lines) + AFFECTION TIER + COOLDOWN
///   = (character, line, expression, clip)
///
/// All randomness is seeded from the event id, so the same event always
/// yields the same reaction — reproducible for debugging and tests.
abstract final class ReactionEngine {
  /// Reactions older than this (e.g. replayed from the outbox after a
  /// crash) are recorded but not shown.
  static const staleAfter = Duration(minutes: 30);

  /// Maps a committed domain event to a reaction context, or null when the
  /// event is not something characters react to.
  static String? contextFor(DomainEvent e) {
    final tags = (e.payload['tags'] as List?)?.cast<String>() ?? const <String>[];
    return switch (e.type) {
      EventTypes.expensePosted => tags.contains('impulsive') ? ReactionContexts.expenseImpulsive : ReactionContexts.expense,
      EventTypes.incomePosted => ReactionContexts.income,
      EventTypes.transferPosted => ReactionContexts.transfer,
      EventTypes.transactionVoided => ReactionContexts.voided,
      EventTypes.budgetThresholdCrossed => ((e.payload['threshold'] as num?) ?? 0) >= 100
          ? ReactionContexts.budgetExceeded
          : ReactionContexts.budgetWarning,
      EventTypes.goalCompleted => ReactionContexts.goalCompleted,
      EventTypes.dailyLedgerStreakReached => ReactionContexts.streak,
      EventTypes.savingsStreakReached || EventTypes.achievementUnlocked => ReactionContexts.achievement,
      EventTypes.levelUp => ReactionContexts.levelUp,
      _ => null,
    };
  }

  static Reaction? resolve({
    required String eventId,
    required String context,
    required List<LoadedCharacter> characters,
    required Map<String, CharacterPreference> preferences,
    required CharacterSettings settings,
    required DateTime nowUtc,
    DateTime? lastReactionAtUtc,
    bool ignoreFrequency = false,
  }) {
    if (!settings.enabled) return null;
    final important = ReactionContexts.priorityOf(context) >= ReactionContexts.importantPriority;
    if (!important &&
        lastReactionAtUtc != null &&
        nowUtc.difference(lastReactionAtUtc) < Duration(seconds: settings.cooldownSeconds)) {
      return null;
    }
    final seed = fnv1a(eventId);
    if (!ignoreFrequency && !important && settings.frequency.chance < 1) {
      final roll = (seed % 10000) / 10000.0;
      if (roll >= settings.frequency.chance) return null;
    }

    final eligible = <(LoadedCharacter, List<DialogueLine>, AffectionTier)>[];
    for (final c in characters) {
      final pref = preferences[c.profile.key];
      if (pref != null && !pref.enabled) continue;
      if (!_genderOk(c.profile.gender, settings.genderFilter)) continue;
      final tier = c.profile.clampTier(pref?.tier ?? AffectionTier.friendly);
      final lines = linesFor(c, context, tier);
      if (lines.isNotEmpty) eligible.add((c, lines, tier));
    }
    if (eligible.isEmpty) return null;

    eligible.sort((a, b) => a.$1.profile.key.compareTo(b.$1.profile.key));
    final (character, lines, tier) = eligible[seed % eligible.length];
    final line = lines[(seed ~/ 7919) % lines.length];

    final composed = composeParts(character, line, tier, seed);
    return Reaction(
      eventId: eventId,
      character: character,
      line: line,
      composed: composed,
      text: render(composed.text, character.profile),
      expression: character.expressionFiles.containsKey(line.expression) ? line.expression : Expressions.neutral,
      clip: _clipFor(character, line, seed),
      context: context,
    );
  }

  /// Lines for [context] at the best available tier ≤ [tier], falling
  /// back towards `neutral` so a pack need not author every tier, then to
  /// the context's fallback (e.g. `budget_exceeded` → `budget_warning`).
  static List<DialogueLine> linesFor(LoadedCharacter c, String context, AffectionTier tier) {
    for (String? ctx = context; ctx != null; ctx = ReactionContexts.fallbackOf(ctx)) {
      final lines = _linesAtTier(c, ctx, tier);
      if (lines.isNotEmpty) return lines;
    }
    return const [];
  }

  static List<DialogueLine> _linesAtTier(LoadedCharacter c, String context, AffectionTier tier) {
    for (var i = tier.index; i >= 0; i--) {
      final t = AffectionTier.values[i];
      if (!c.profile.supportedTiers.contains(t)) continue;
      final lines = c.lines.where((l) => l.context == context && l.tier == t).toList();
      if (lines.isNotEmpty) return lines;
    }
    return const [];
  }

  static const maxComposedLength = 280;

  /// `[opener] line [closer]`, deterministic for a seed. Fragments must
  /// match the line's tone (or be tone-free), never exceed [tier], and
  /// never come from a non-neutral tier below the line's own tier. At
  /// most one part may contain `{address}`, so the user isn't named twice.
  static String compose(LoadedCharacter c, DialogueLine line, AffectionTier tier, int seed) =>
      composeParts(c, line, tier, seed).text;

  /// Same choice as [compose], keeping the pieces so the spoken version
  /// (possibly in another language) matches the subtitle.
  static ComposedLine composeParts(LoadedCharacter c, DialogueLine line, AffectionTier tier, int seed) {
    if (c.fragments.isEmpty) return ComposedLine(line);
    var addressUsed = line.text.contains('{address}');

    DialogueFragment? pick(FragmentSlot slot, int salt, int chancePercent) {
      final s = fnv1a('$seed/${slot.name}/$salt');
      if (s % 100 >= chancePercent) return null;
      final options = [
        for (final f in c.fragments)
          if (f.slot == slot &&
              (f.tone == null || f.tone == line.tone) &&
              f.tier.index <= tier.index &&
              // A sibling-tier jab must not follow a gentler romantic
              // line: only neutral-tier pieces or ones at/above the line's tier.
              (f.tier == AffectionTier.neutral || f.tier.index >= line.tier.index) &&
              !(addressUsed && f.text.contains('{address}')))
            f,
      ];
      if (options.isEmpty) return null;
      final f = options[(s ~/ 100) % options.length];
      if (f.text.contains('{address}')) addressUsed = true;
      return f;
    }

    final open = pick(FragmentSlot.open, 1, 55);
    final close = pick(FragmentSlot.close, 2, 40);
    var composed = ComposedLine(line, open: open, close: close);
    if (composed.text.length > maxComposedLength) composed = ComposedLine(line, open: open);
    if (composed.text.length > maxComposedLength) composed = ComposedLine(line);
    return composed;
  }

  /// Renders `{address}` for speech in [lang] (falls back to the subtitle
  /// address).
  static String renderSpeech(String template, CharacterProfile p, String lang) =>
      template.replaceAll('{address}', p.addressSpeech[lang] ?? p.addressAs);

  static String render(String template, CharacterProfile p) => template.replaceAll('{address}', p.addressAs);

  /// Exact clip for the line → otherwise a clip for the line's tone →
  /// otherwise none (subtitle only; TDD §9.2).
  static String? _clipFor(LoadedCharacter c, DialogueLine line, int seed) {
    if (line.clip != null) return line.clip;
    final clips = c.voiceClips[line.tone] ?? c.voiceClips[Tone.neutral];
    if (clips == null || clips.isEmpty) return null;
    return clips[(seed ~/ 104729) % clips.length];
  }

  static bool _genderOk(CharacterGender g, GenderFilter f) => switch (f) {
        GenderFilter.all => true,
        GenderFilter.female => g == CharacterGender.female,
        GenderFilter.male => g == CharacterGender.male,
      };

  /// 32-bit FNV-1a; stable across runs and platforms (unlike String.hashCode).
  static int fnv1a(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }
}
