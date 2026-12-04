/// Character content model (TDD §7–§8). Pure Dart: no Flutter, no I/O.
library;

/// Ordered from most distant to closest. Packs declare which tiers each
/// character supports; e.g. characters who are minors in canon stop at
/// [sibling] (no romantic content).
enum AffectionTier { neutral, friendly, sibling, romantic }

extension AffectionTierLabel on AffectionTier {
  String get label => switch (this) {
        AffectionTier.neutral => 'Netral / Kenalan',
        AffectionTier.friendly => 'Akrab / Teman',
        AffectionTier.sibling => 'Seperti saudara',
        AffectionTier.romantic => 'Romantis / Devoted',
      };
}

enum CharacterGender { female, male, other }

enum GenderFilter { all, female, male }

enum Tone { praise, critique, advice, shocked, neutral }

/// Expression keys map to image files `expressions/<key>.<ext>`.
abstract final class Expressions {
  static const neutral = 'neutral';
  static const happy = 'happy';
  static const proud = 'proud';
  static const worried = 'worried';
  static const angry = 'angry';
  static const shocked = 'shocked';
  static const all = [neutral, happy, proud, worried, angry, shocked];
}

/// Situations a character can react to. Derived from domain events.
abstract final class ReactionContexts {
  static const expense = 'expense';
  static const expenseImpulsive = 'expense_impulsive';
  static const income = 'income';
  static const transfer = 'transfer';
  static const voided = 'voided';
  static const budgetWarning = 'budget_warning';
  static const goalCompleted = 'goal_completed';
  static const greeting = 'greeting';
  // Milestone 3
  static const budgetExceeded = 'budget_exceeded';
  static const streak = 'streak';
  static const achievement = 'achievement';
  static const levelUp = 'level_up';

  // Work attendance alarm (escalation stages 0–5, notes, closing line).
  static const workStages = 6;
  static String workStage(String kind, int stage) => 'work_${kind}_$stage';
  static const workNoteLate = 'work_note_late';
  static const workNoteAbsent = 'work_note_absent';
  static const workSpLate = 'work_sp_late';
  static const workSpAbsent = 'work_sp_absent';
  static String workDone(String kind) => 'work_${kind}_done';
  static final work = [
    for (final k in ['in', 'out']) ...[for (var i = 0; i < workStages; i++) 'work_${k}_$i', 'work_${k}_done'],
    workNoteLate, workNoteAbsent, workSpLate, workSpAbsent,
  ];

  static const events = [
    expense, expenseImpulsive, income, transfer, voided, budgetWarning, goalCompleted, greeting,
    budgetExceeded, streak, achievement, levelUp,
  ];
  static final all = [...events, ...work];

  /// Where to look when a pack has no lines for a context, so older or
  /// minimal packs still react to newer events.
  static String? fallbackOf(String context) => switch (context) {
        budgetExceeded => budgetWarning,
        streak || levelUp => achievement,
        achievement => goalCompleted,
        _ => null,
      };

  /// Higher wins when several reactions happen at once. Contexts with
  /// priority ≥ [importantPriority] skip cooldown and frequency limits:
  /// a budget warning must not be swallowed by the expense reaction
  /// shown a moment earlier (TDD §7.2 step 1).
  static int priorityOf(String context) => switch (context) {
        budgetExceeded || goalCompleted => 5,
        budgetWarning || levelUp || achievement => 4,
        streak => 3,
        expenseImpulsive || income => 1,
        _ => 0,
      };
  static const importantPriority = 3;

  static Tone defaultTone(String context) => switch (context) {
        expenseImpulsive => Tone.critique,
        income || goalCompleted || streak || achievement || levelUp => Tone.praise,
        budgetWarning || budgetExceeded || expense => Tone.advice,
        voided => Tone.shocked,
        _ => Tone.neutral,
      };

  static String defaultExpression(Tone tone) => switch (tone) {
        Tone.praise => Expressions.happy,
        Tone.critique => Expressions.angry,
        Tone.advice => Expressions.worried,
        Tone.shocked => Expressions.shocked,
        Tone.neutral => Expressions.neutral,
      };
}

class CharacterProfile {
  const CharacterProfile({
    required this.packId,
    required this.id,
    required this.displayName,
    required this.franchise,
    required this.gender,
    required this.traits,
    required this.supportedTiers,
    required this.addressAs,
    required this.themeColor,
    required this.accentColor,
    required this.voice,
    this.tagline,
    this.addressSpeech = const {},
  });

  final String packId;
  final String id;
  final String displayName;
  final String franchise;
  final CharacterGender gender;
  final List<String> traits;
  final List<AffectionTier> supportedTiers;

  /// How the character addresses the user (e.g. "Sensei", "Commander").
  final String addressAs;
  final int themeColor; // ARGB
  final int accentColor; // ARGB
  final VoiceProfile voice;
  final String? tagline;

  /// How the character addresses the user when *speaking* another
  /// language (e.g. `{'ja': '先生'}`); subtitles use [addressAs].
  final Map<String, String> addressSpeech;

  /// Globally unique key: `<pack_id>/<character_id>`.
  String get key => '$packId/$id';

  AffectionTier get maxTier => supportedTiers.reduce((a, b) => a.index >= b.index ? a : b);

  /// Clamps a requested tier to what this character supports.
  AffectionTier clampTier(AffectionTier requested) {
    final allowed = supportedTiers.where((t) => t.index <= requested.index).toList();
    if (allowed.isEmpty) return supportedTiers.first;
    return allowed.reduce((a, b) => a.index >= b.index ? a : b);
  }
}

/// Parameters for the procedural "babble" voice (fan pack) — also used as
/// a fallback when a pack has no recorded clips.
class VoiceProfile {
  const VoiceProfile({required this.basePitchHz, required this.speed, required this.brightness, this.supertonic});
  final double basePitchHz;
  final double speed;
  final double brightness;

  /// Hand-picked Supertonic voice (speaker id + pitch factor). When set,
  /// the character keeps exactly this voice on Supertonic models, whatever
  /// other characters are installed.
  final ({int sid, double pitch})? supertonic;
}

class DialogueLine {
  const DialogueLine({
    required this.id,
    required this.context,
    required this.tier,
    required this.text,
    required this.tone,
    required this.expression,
    this.clip,
    this.speech = const {},
  });

  final String id;
  final String context;
  final AffectionTier tier;

  /// Spoken text per language for TTS (e.g. Japanese voice with the
  /// Indonesian [text] as subtitle). Same `{address}` placeholder.
  final Map<String, String> speech;

  /// May contain `{address}`; never amounts or merchant data (TDD §7.1).
  final String text;
  final Tone tone;
  final String expression;

  /// Optional pack-relative path to a recorded clip for this exact line.
  final String? clip;
}

/// Short opener/closer combined with a dialogue line (`[open] line
/// [close]`) to multiply variety without generating text.
enum FragmentSlot { open, close }

class DialogueFragment {
  const DialogueFragment({
    required this.id,
    required this.slot,
    required this.tier,
    required this.text,
    this.tone,
    this.speech = const {},
  });
  final String id;
  final FragmentSlot slot;

  /// Usable at this tier and above (never above the character's maximum).
  final AffectionTier tier;

  /// Only combined with lines of this tone; null = any tone.
  final Tone? tone;
  final String text;

  /// Spoken text per language; a missing language means "not spoken".
  final Map<String, String> speech;
}

/// A line as shown and spoken: `[open] line [close]`.
class ComposedLine {
  const ComposedLine(this.line, {this.open, this.close});
  final DialogueFragment? open;
  final DialogueLine line;
  final DialogueFragment? close;

  /// Subtitle template (still contains `{address}`).
  String get text => [?open?.text, line.text, ?close?.text].join(' ');

  /// Pieces to speak in [lang], or null when the main line has no text in
  /// that language. Fragments without that language are simply skipped.
  List<String>? speechPieces(String lang) {
    final main = line.speech[lang];
    if (main == null) return null;
    return [?open?.speech[lang], main, ?close?.speech[lang]];
  }
}

class LoadedCharacter {
  const LoadedCharacter({
    required this.profile,
    required this.lines,
    required this.expressionFiles,
    required this.voiceClips,
    this.spriteFiles = const {},
    this.fragments = const [],
  });

  final CharacterProfile profile;
  final List<DialogueLine> lines;
  final List<DialogueFragment> fragments;

  /// expression key → pack-relative image path (square portrait/chibi).
  final Map<String, String> expressionFiles;

  /// expression key → pack-relative half-body sprite (3:4), optional.
  final Map<String, String> spriteFiles;

  /// tone → pack-relative clip paths.
  final Map<Tone, List<String>> voiceClips;
}

class PackLicense {
  const PackLicense({
    required this.owner,
    required this.permission,
    required this.usageScope,
    required this.redistribution,
    this.attribution,
  });
  final String owner;
  final String permission;
  final String usageScope;
  final String redistribution;
  final String? attribution;
}

class PackManifest {
  const PackManifest({
    required this.packId,
    required this.version,
    required this.displayName,
    required this.contentSchema,
    required this.localeDefault,
    required this.characterIds,
    required this.license,
    required this.assets,
    this.description,
  });

  final String packId;
  final int version;
  final String displayName;
  final int contentSchema;
  final String localeDefault;
  final List<String> characterIds;
  final PackLicense license;

  /// pack-relative path → sha256 hex.
  final Map<String, String> assets;
  final String? description;
}

class CharacterPack {
  const CharacterPack({required this.manifest, required this.characters});
  final PackManifest manifest;
  final List<LoadedCharacter> characters;
}

/// User-controlled per-character settings.
class CharacterPreference {
  const CharacterPreference({required this.characterKey, required this.enabled, required this.tier});
  final String characterKey;
  final bool enabled;
  final AffectionTier tier;
}

enum ReactionFrequency { always, often, sometimes, rarely }

/// How characters speak: synthesized babble clips from the pack, or the
/// offline TTS voice (Milestone 6) when a voice model is installed.
enum VoiceMode { babble, tts }

extension VoiceModeLabel on VoiceMode {
  String get label => switch (this) {
        VoiceMode.babble => 'Babble',
        VoiceMode.tts => 'TTS',
      };
}

/// Which art the UI shows: half-body sprites (visual-novel style) or the
/// square chibi portraits. Falls back to whatever the pack provides.
enum ArtStyle { sprite, chibi }

extension ArtStyleLabel on ArtStyle {
  String get label => switch (this) {
        ArtStyle.sprite => 'Sprite',
        ArtStyle.chibi => 'Chibi',
      };
}

/// How a reaction is presented: a full-screen visual-novel scene that
/// waits for a tap, or a small card that hides itself.
enum ReactionDisplay { scene, card }

extension ReactionDisplayLabel on ReactionDisplay {
  String get label => switch (this) {
        ReactionDisplay.scene => 'Layar penuh',
        ReactionDisplay.card => 'Kartu',
      };
}

extension ReactionFrequencyX on ReactionFrequency {
  /// Probability (0..1) that an eligible event shows a reaction.
  double get chance => switch (this) {
        ReactionFrequency.always => 1,
        ReactionFrequency.often => 0.75,
        ReactionFrequency.sometimes => 0.5,
        ReactionFrequency.rarely => 0.2,
      };

  String get label => switch (this) {
        ReactionFrequency.always => 'Selalu',
        ReactionFrequency.often => 'Sering',
        ReactionFrequency.sometimes => 'Kadang-kadang',
        ReactionFrequency.rarely => 'Jarang',
      };
}

class CharacterSettings {
  const CharacterSettings({
    this.enabled = true,
    this.voiceMuted = false,
    this.volume = 0.8,
    this.frequency = ReactionFrequency.always,
    this.genderFilter = GenderFilter.all,
    this.cooldownSeconds = 15,
    this.artStyle = ArtStyle.sprite,
    this.display = ReactionDisplay.scene,
    this.voiceMode = VoiceMode.tts,
    this.speechLanguage = 'ja',
    this.voiceChosen = false,
  });

  final bool enabled;
  final bool voiceMuted;
  final double volume;
  final ReactionFrequency frequency;
  final GenderFilter genderFilter;
  final int cooldownSeconds;
  final ArtStyle artStyle;
  final ReactionDisplay display;
  final VoiceMode voiceMode;

  /// Language characters *speak* with TTS (`id`, `ja`, ...). Subtitles
  /// always stay in the pack's text language.
  final String speechLanguage;

  /// The user picked [voiceMode]/[speechLanguage] themselves. Until then
  /// the defaults apply (Japanese TTS when a model is installed, babble
  /// otherwise), whatever other setting gets saved in the meantime.
  final bool voiceChosen;

  CharacterSettings copyWith({
    bool? enabled,
    bool? voiceMuted,
    double? volume,
    ReactionFrequency? frequency,
    GenderFilter? genderFilter,
    int? cooldownSeconds,
    ArtStyle? artStyle,
    ReactionDisplay? display,
    VoiceMode? voiceMode,
    String? speechLanguage,
    bool? voiceChosen,
  }) =>
      CharacterSettings(
        enabled: enabled ?? this.enabled,
        voiceMuted: voiceMuted ?? this.voiceMuted,
        volume: volume ?? this.volume,
        frequency: frequency ?? this.frequency,
        genderFilter: genderFilter ?? this.genderFilter,
        cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
        artStyle: artStyle ?? this.artStyle,
        display: display ?? this.display,
        voiceMode: voiceMode ?? this.voiceMode,
        speechLanguage: speechLanguage ?? this.speechLanguage,
        voiceChosen: voiceChosen ?? this.voiceChosen,
      );
}

class Reaction {
  const Reaction({
    required this.eventId,
    required this.character,
    required this.line,
    required this.text,
    required this.expression,
    required this.clip,
    String? context,
    this.composed,
  }) : _context = context;

  /// The pieces this reaction was built from (for multi-language speech).
  final ComposedLine? composed;

  final String eventId;
  final String? _context;
  final LoadedCharacter character;
  final DialogueLine line;
  final String text;
  final String expression;

  /// Pack-relative clip to play, or null for subtitle-only.
  final String? clip;

  /// The situation reacted to (may differ from the line's context when a
  /// fallback line was used).
  String get context => _context ?? line.context;

  int get priority => ReactionContexts.priorityOf(context);
}
