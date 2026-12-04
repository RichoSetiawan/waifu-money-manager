import '../../characters/domain/character_models.dart';
import '../../characters/domain/reaction_engine.dart';
import 'work_reminder.dart';

/// One step of the escalating alarm, ready for the scene.
class AlarmStage {
  const AlarmStage({required this.index, required this.reaction});

  /// 0 = reminder, 1 = advice, 2 = worried, 3 = annoyed, 4 = angry,
  /// 5 = furious and sulking (stays until dismissed).
  final int index;
  final Reaction reaction;
}

/// The whole script for one alarm: who speaks, the escalation stages and
/// the closing line after the user dismisses it.
class AlarmScript {
  const AlarmScript({required this.character, required this.tier, required this.stages, this.done});

  final LoadedCharacter character;
  final AffectionTier tier;
  final List<AlarmStage> stages;
  final Reaction? done;

  /// Characters that have lines for the alarm.
  static List<LoadedCharacter> eligible(List<LoadedCharacter> chars, Map<String, CharacterPreference> prefs) => [
        for (final c in chars)
          if ((prefs[c.profile.key]?.enabled ?? true) &&
              ReactionEngine.linesFor(c, ReactionContexts.workStage('in', 0), AffectionTier.neutral).isNotEmpty)
            c,
      ]..sort((a, b) => a.profile.key.compareTo(b.profile.key));

  /// The chosen character, or the roster in turn (one per day and kind).
  static LoadedCharacter? pickCharacter(
    List<LoadedCharacter> chars,
    Map<String, CharacterPreference> prefs,
    String? characterKey,
    DateTime day,
    WorkAlarmKind kind,
  ) {
    final all = eligible(chars, prefs);
    if (all.isEmpty) return null;
    if (characterKey != null) {
      final chosen = chars.where((c) => c.profile.key == characterKey).firstOrNull;
      if (chosen != null) return chosen;
    }
    final dayIndex = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    // Each day the next character; clock-out is someone else that day.
    final offset = kind == WorkAlarmKind.clockIn ? 0 : (all.length ~/ 2).clamp(1, all.length);
    return all[(dayIndex + offset) % all.length];
  }

  /// Builds the script. [occurrenceId] (e.g. `2026-12-02/in`) seeds the
  /// choice among line variants, so each day sounds a little different.
  static AlarmScript? build({
    required LoadedCharacter character,
    required AffectionTier tier,
    required WorkAlarmKind kind,
    required AttendanceRisk risk,
    required String occurrenceId,
  }) {
    final c = character;
    final t = c.profile.clampTier(tier);
    final seed = ReactionEngine.fnv1a(occurrenceId);
    final stages = <AlarmStage>[];
    for (var i = 0; i < ReactionContexts.workStages; i++) {
      final ctx = ReactionContexts.workStage(kind.code, i);
      final lines = ReactionEngine.linesFor(c, ctx, t);
      if (lines.isEmpty) {
        if (i == 0) return null;
        break;
      }
      final line = lines[(seed ~/ (i + 1)) % lines.length];
      final noteCtx = noteFor(kind, risk, i);
      final notes = noteCtx == null ? const <DialogueLine>[] : ReactionEngine.linesFor(c, noteCtx, t);
      final note = notes.isEmpty ? null : notes[(seed ~/ 31 + i) % notes.length];
      stages.add(AlarmStage(index: i, reaction: _reaction(c, line, note, '$occurrenceId/$i', ctx)));
    }
    final doneLines = ReactionEngine.linesFor(c, ReactionContexts.workDone(kind.code), t);
    final done = doneLines.isEmpty
        ? null
        : _reaction(c, doneLines[seed % doneLines.length], null, '$occurrenceId/done', ReactionContexts.workDone(kind.code));
    return AlarmScript(character: c, tier: t, stages: stages, done: done);
  }

  /// Which note (if any) follows the line at [stage]. A month close to an
  /// SP brings it up early and often (stages 0, 2, 4); a few late days or
  /// absences are mentioned at stages 1 and 3. Clock-out only mentions
  /// absences: forgetting to clock out usually counts as one.
  static String? noteFor(WorkAlarmKind kind, AttendanceRisk risk, int stage) {
    final late = kind == WorkAlarmKind.clockIn;
    if (risk.absentSp || (late && risk.lateSp)) {
      if (stage.isOdd) return null;
      final both = risk.absentSp && late && risk.lateSp;
      final useLate = late && risk.lateSp && (!both || stage % 4 == 0);
      return useLate ? ReactionContexts.workSpLate : ReactionContexts.workSpAbsent;
    }
    if (risk.hasAbsent || (late && risk.hasLate)) {
      if (stage != 1 && stage != 3) return null;
      final both = risk.hasAbsent && late && risk.hasLate;
      final useLate = late && risk.hasLate && (!both || stage == 1);
      return useLate ? ReactionContexts.workNoteLate : ReactionContexts.workNoteAbsent;
    }
    return null;
  }

  static Reaction _reaction(LoadedCharacter c, DialogueLine line, DialogueLine? note, String id, String ctx) {
    final close = note == null
        ? null
        : DialogueFragment(
            id: note.id, slot: FragmentSlot.close, tier: note.tier, tone: note.tone, text: note.text, speech: note.speech);
    final composed = ComposedLine(line, close: close);
    // Babble fallback when TTS is off: a clip for the line's tone.
    final clips = c.voiceClips[line.tone] ?? c.voiceClips[Tone.neutral] ?? const <String>[];
    return Reaction(
      clip: line.clip ?? (clips.isEmpty ? null : clips[ReactionEngine.fnv1a(id) % clips.length]),
      eventId: id,
      character: c,
      line: line,
      composed: composed,
      text: ReactionEngine.render(composed.text, c.profile),
      expression: c.spriteFiles.containsKey(line.expression) || c.expressionFiles.containsKey(line.expression)
          ? line.expression
          : Expressions.neutral,
      context: ctx,
    );
  }
}
