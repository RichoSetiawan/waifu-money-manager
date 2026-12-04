import 'package:aegis_ledger/core/events/domain_event.dart';
import 'package:aegis_ledger/features/characters/application/character_reaction_consumer.dart';
import 'package:aegis_ledger/features/characters/domain/character_models.dart';
import 'package:aegis_ledger/features/characters/domain/reaction_engine.dart';
import 'package:flutter_test/flutter_test.dart';

LoadedCharacter _char(List<String> contexts) {
  const profile = CharacterProfile(
    packId: 'test.pack',
    id: 'c',
    displayName: 'C',
    franchise: 'F',
    gender: CharacterGender.female,
    traits: [],
    supportedTiers: [AffectionTier.neutral],
    addressAs: 'kamu',
    themeColor: 0xFF000000,
    accentColor: 0xFFFFFFFF,
    voice: VoiceProfile(basePitchHz: 200, speed: 1, brightness: 0.5),
  );
  return LoadedCharacter(
    profile: profile,
    lines: [
      for (final ctx in contexts)
        DialogueLine(
          id: ctx,
          context: ctx,
          tier: AffectionTier.neutral,
          text: '$ctx line',
          tone: Tone.neutral,
          expression: Expressions.neutral,
        ),
    ],
    expressionFiles: const {},
    voiceClips: const {},
  );
}

DomainEvent _ev(String type, [Map<String, Object?> payload = const {}]) =>
    DomainEvent(id: 'e-$type', type: type, payload: payload, createdAtUtc: DateTime.utc(2026));

void main() {
  test('M3 events map to contexts; threshold ≥ 100 means exceeded', () {
    expect(ReactionEngine.contextFor(_ev(EventTypes.budgetThresholdCrossed, {'threshold': 80})), 'budget_warning');
    expect(ReactionEngine.contextFor(_ev(EventTypes.budgetThresholdCrossed, {'threshold': 100})), 'budget_exceeded');
    expect(ReactionEngine.contextFor(_ev(EventTypes.dailyLedgerStreakReached)), 'streak');
    expect(ReactionEngine.contextFor(_ev(EventTypes.achievementUnlocked)), 'achievement');
    expect(ReactionEngine.contextFor(_ev(EventTypes.savingsStreakReached)), 'achievement');
    expect(ReactionEngine.contextFor(_ev(EventTypes.levelUp)), 'level_up');
    expect(ReactionEngine.contextFor(_ev(EventTypes.goalContributionAdded)), isNull);
  });

  test('packs without M3 lines fall back (exceeded → warning, level_up → achievement → goal)', () {
    final c = _char(['budget_warning', 'goal_completed']);
    expect(ReactionEngine.linesFor(c, 'budget_exceeded', AffectionTier.neutral).single.context, 'budget_warning');
    expect(ReactionEngine.linesFor(c, 'level_up', AffectionTier.neutral).single.context, 'goal_completed');
    expect(ReactionEngine.linesFor(c, 'transfer', AffectionTier.neutral), isEmpty);
  });

  test('important reactions bypass cooldown and frequency; minor ones do not', () {
    final c = _char(['expense', 'budget_warning']);
    final now = DateTime.utc(2026, 1, 1, 12);
    Reaction? resolve(String ctx) => ReactionEngine.resolve(
          eventId: 'x-$ctx',
          context: ctx,
          characters: [c],
          preferences: const {},
          settings: const CharacterSettings(frequency: ReactionFrequency.rarely, cooldownSeconds: 600),
          nowUtc: now,
          lastReactionAtUtc: now.subtract(const Duration(seconds: 1)),
        );
    expect(resolve('expense'), isNull);
    final warn = resolve('budget_exceeded');
    expect(warn, isNotNull);
    expect(warn!.context, 'budget_exceeded'); // keeps the real context for priority
    expect(warn.line.context, 'budget_warning');
    expect(warn.priority, greaterThan(ReactionContexts.priorityOf('expense')));
  });

  test('ReactionBus batches a drain: highest priority first, minor extras dropped', () async {
    final c = _char(['expense', 'income', 'achievement', 'budget_warning']);
    Reaction r(String ctx) => ReactionEngine.resolve(
          eventId: 'b-$ctx',
          context: ctx,
          characters: [c],
          preferences: const {},
          settings: const CharacterSettings(),
          nowUtc: DateTime.utc(2026),
          ignoreFrequency: true,
        )!;
    final bus = ReactionBus();
    final got = <String>[];
    bus.stream.listen((x) => got.add(x.context));

    bus.beginBatch();
    bus.emit(r('expense'));
    bus.emit(r('achievement'));
    bus.emit(r('income'));
    bus.emit(r('budget_warning'));
    await Future<void>.delayed(Duration.zero);
    expect(got, isEmpty, reason: 'held until the drain ends');
    bus.endBatch();
    await Future<void>.delayed(Duration.zero);
    expect(got.first, anyOf('achievement', 'budget_warning'));
    expect(got.toSet(), {'achievement', 'budget_warning'});

    // Outside a batch: immediate delivery.
    bus.emit(r('expense'));
    await Future<void>.delayed(Duration.zero);
    expect(got.last, 'expense');
    await bus.dispose();
  });

  group('sentence composition (opener + line + closer)', () {
    const line = DialogueLine(
        id: 'i', context: 'income', tier: AffectionTier.neutral, text: 'Bagus, {address}.', tone: Tone.praise, expression: 'happy');
    final c = _withFragments(const [
      DialogueFragment(id: 'o1', slot: FragmentSlot.open, tier: AffectionTier.neutral, text: 'Yay!', tone: Tone.praise),
      DialogueFragment(id: 'o2', slot: FragmentSlot.open, tier: AffectionTier.neutral, text: 'Hmm.'),
      DialogueFragment(id: 'o3', slot: FragmentSlot.open, tier: AffectionTier.neutral, text: 'Ugh.', tone: Tone.critique),
      DialogueFragment(id: 'o4', slot: FragmentSlot.open, tier: AffectionTier.neutral, text: 'Hei, {address}.'),
      DialogueFragment(id: 'c1', slot: FragmentSlot.close, tier: AffectionTier.neutral, text: 'Lanjutkan!'),
      DialogueFragment(id: 'c2', slot: FragmentSlot.close, tier: AffectionTier.romantic, text: 'Aku di sini.'),
    ]);

    test('deterministic per seed, varied across seeds', () {
      final texts = {for (var i = 0; i < 200; i++) ReactionEngine.compose(c, line, AffectionTier.neutral, ReactionEngine.fnv1a('e$i'))};
      expect(ReactionEngine.compose(c, line, AffectionTier.neutral, 42), ReactionEngine.compose(c, line, AffectionTier.neutral, 42));
      expect(texts, contains('Bagus, {address}.')); // sometimes the bare line
      expect(texts.length, greaterThanOrEqualTo(4));
      for (final t in texts) {
        expect(t, contains('Bagus, {address}.'));
        expect(t, isNot(contains('Ugh.')), reason: 'tone must match the line');
        expect('{address}'.allMatches(t).length, 1, reason: 'the user is addressed once');
        expect(t, isNot(contains('Aku di sini.')), reason: 'romantic fragment above the tier');
      }
    });

    test('a lower non-neutral tier never follows a higher-tier line', () {
      const romanticLine = DialogueLine(
          id: 'r', context: 'income', tier: AffectionTier.romantic, text: 'Aku bangga.', tone: Tone.praise, expression: 'happy');
      final jab = _withFragments(const [
        DialogueFragment(id: 'j', slot: FragmentSlot.close, tier: AffectionTier.sibling, text: 'Jangan boros!'),
        DialogueFragment(id: 'n', slot: FragmentSlot.close, tier: AffectionTier.neutral, text: 'Lanjut.'),
      ]);
      final texts = {
        for (var i = 0; i < 300; i++) ReactionEngine.compose(jab, romanticLine, AffectionTier.romantic, ReactionEngine.fnv1a('t$i'))
      };
      expect(texts.any((t) => t.contains('Jangan boros!')), isFalse);
      expect(texts.any((t) => t.contains('Lanjut.')), isTrue);
    });

    test('higher tiers unlock their fragments', () {
      final texts = {for (var i = 0; i < 300; i++) ReactionEngine.compose(c, line, AffectionTier.romantic, ReactionEngine.fnv1a('r$i'))};
      expect(texts.any((t) => t.contains('Aku di sini.')), isTrue);
    });
  });
}

LoadedCharacter _withFragments(List<DialogueFragment> fragments) {
  final base = _char(['income']);
  return LoadedCharacter(
    profile: base.profile,
    lines: [
      const DialogueLine(
          id: 'i', context: 'income', tier: AffectionTier.neutral, text: 'Bagus, {address}.', tone: Tone.praise, expression: 'happy'),
    ],
    expressionFiles: const {},
    voiceClips: const {},
    fragments: fragments,
  );
}

