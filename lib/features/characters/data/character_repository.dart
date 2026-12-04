import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../application/character_voice.dart';
import '../domain/character_models.dart';

/// Character settings, roster preferences and reaction history.
class CharacterRepository {
  CharacterRepository(this._db);
  final AppDatabase _db;

  static const _settingsKey = 'character.settings';

  // ---------------------------------------------------------------- settings

  Stream<CharacterSettings> watchSettings() =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(_settingsKey)))
          .watchSingleOrNull()
          .map((r) => _decodeSettings(r?.valueJson));

  Future<CharacterSettings> settings() async {
    final r = await (_db.select(_db.appSettings)..where((s) => s.key.equals(_settingsKey))).getSingleOrNull();
    return _decodeSettings(r?.valueJson);
  }

  Future<void> saveSettings(CharacterSettings s) => _db.into(_db.appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: _settingsKey,
          valueJson: jsonEncode({
            'enabled': s.enabled,
            'voice_muted': s.voiceMuted,
            'volume': s.volume,
            'frequency': s.frequency.name,
            'gender_filter': s.genderFilter.name,
            'cooldown_seconds': s.cooldownSeconds,
            'art_style': s.artStyle.name,
            'display': s.display.name,
            'voice_mode': s.voiceMode.name,
            'speech_language': s.speechLanguage,
            'voice_chosen': s.voiceChosen,
          }),
          updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
        ),
      );

  static CharacterSettings _decodeSettings(String? json) {
    if (json == null) return const CharacterSettings();
    try {
      final j = (jsonDecode(json) as Map).cast<String, Object?>();
      const d = CharacterSettings();
      final chosen = j['voice_chosen'] == true;
      return CharacterSettings(
        enabled: j['enabled'] as bool? ?? d.enabled,
        voiceMuted: j['voice_muted'] as bool? ?? d.voiceMuted,
        volume: ((j['volume'] as num?) ?? d.volume).toDouble().clamp(0, 1).toDouble(),
        frequency: ReactionFrequency.values.where((f) => f.name == j['frequency']).firstOrNull ?? d.frequency,
        genderFilter: GenderFilter.values.where((f) => f.name == j['gender_filter']).firstOrNull ?? d.genderFilter,
        cooldownSeconds: ((j['cooldown_seconds'] as num?) ?? d.cooldownSeconds).toInt().clamp(0, 3600),
        artStyle: ArtStyle.values.where((a) => a.name == j['art_style']).firstOrNull ?? d.artStyle,
        display: ReactionDisplay.values.where((a) => a.name == j['display']).firstOrNull ?? d.display,
        // Older versions saved the default babble mode with every other
        // setting; only an explicit choice overrides the defaults.
        voiceMode: chosen
            ? VoiceMode.values.where((a) => a.name == j['voice_mode']).firstOrNull ?? d.voiceMode
            : d.voiceMode,
        speechLanguage: switch (j['speech_language']) {
          final String l when chosen && RegExp(r'^[a-z]{2,3}$').hasMatch(l) => l,
          _ => d.speechLanguage,
        },
        voiceChosen: chosen,
      );
    } catch (_) {
      return const CharacterSettings();
    }
  }

  // ----------------------------------------------------------- bundled voice

  static const _declinedKey = 'tts.bundled_declined';

  Future<bool> bundledVoiceDeclined() async {
    final r = await (_db.select(_db.appSettings)..where((s) => s.key.equals(_declinedKey))).getSingleOrNull();
    return r != null && jsonDecode(r.valueJson) == true;
  }

  Future<void> setBundledVoiceDeclined(bool v) => _db.into(_db.appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: _declinedKey,
          valueJson: jsonEncode(v),
          updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
        ),
      );

  // ---------------------------------------------------------- voice overrides

  static const _overridesKey = 'tts.voice_overrides';

  Stream<Map<String, VoiceOverride>> watchVoiceOverrides() =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(_overridesKey)))
          .watchSingleOrNull()
          .map((r) => _decodeOverrides(r?.valueJson));

  Future<void> saveVoiceOverride(String characterKey, VoiceOverride? o) async {
    final r = await (_db.select(_db.appSettings)..where((s) => s.key.equals(_overridesKey))).getSingleOrNull();
    final all = _decodeOverrides(r?.valueJson);
    if (o == null) {
      all.remove(characterKey);
    } else {
      all[characterKey] = o;
    }
    await _db.into(_db.appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(
          key: _overridesKey,
          valueJson: jsonEncode({for (final e in all.entries) e.key: e.value.toJson()}),
          updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
        ));
  }

  static Map<String, VoiceOverride> _decodeOverrides(String? json) {
    if (json == null) return {};
    try {
      return {
        for (final e in (jsonDecode(json) as Map).entries)
          e.key as String: VoiceOverride.fromJson((e.value as Map).cast<String, Object?>()),
      };
    } catch (_) {
      return {};
    }
  }

  // ------------------------------------------------------------- preferences

  Stream<Map<String, CharacterPreference>> watchPreferences() =>
      _db.select(_db.characterPreferences).watch().map(_toPrefs);

  Future<Map<String, CharacterPreference>> preferences() async =>
      _toPrefs(await _db.select(_db.characterPreferences).get());

  Future<void> savePreference(CharacterPreference p) =>
      _db.into(_db.characterPreferences).insertOnConflictUpdate(CharacterPreferencesCompanion.insert(
            characterKey: p.characterKey,
            enabled: Value(p.enabled),
            affectionTier: p.tier.name,
            updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ));

  static Map<String, CharacterPreference> _toPrefs(List<CharacterPreferenceRow> rows) => {
        for (final r in rows)
          r.characterKey: CharacterPreference(
            characterKey: r.characterKey,
            enabled: r.enabled,
            tier: AffectionTier.values.where((t) => t.name == r.affectionTier).firstOrNull ?? AffectionTier.friendly,
          ),
      };

  // --------------------------------------------------------------- reactions

  Future<bool> hasReaction(String eventId) async =>
      await (_db.select(_db.characterReactions)..where((r) => r.eventId.equals(eventId))).getSingleOrNull() != null;

  /// Insert-or-ignore keyed by event id: replays can never double-react.
  Future<bool> recordReaction(String eventId, {String? characterKey, String? dialogueId, required DateTime atUtc}) async {
    // RETURNING tells us reliably whether the row was inserted (rowid-based
    // results are stale when an insert is ignored).
    final row = await _db.into(_db.characterReactions).insertReturningOrNull(
          CharacterReactionsCompanion.insert(
            eventId: eventId,
            characterKey: Value(characterKey),
            dialogueId: Value(dialogueId),
            createdAt: atUtc.millisecondsSinceEpoch,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return row != null;
  }

  Future<DateTime?> lastShownAt() async {
    final r = await _db
        .customSelect('SELECT MAX(created_at) AS t FROM character_reactions WHERE character_key IS NOT NULL',
            readsFrom: {_db.characterReactions})
        .getSingle();
    final t = r.readNullable<int>('t');
    return t == null ? null : DateTime.fromMillisecondsSinceEpoch(t, isUtc: true);
  }
}
