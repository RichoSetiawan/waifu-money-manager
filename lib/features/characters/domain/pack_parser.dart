import 'dart:convert';

import '../../../core/errors/failures.dart';
import 'character_models.dart';

/// Read-only view over a pack's files (bundled assets or an extracted
/// import). Paths are pack-relative with `/` separators.
abstract interface class PackReader {
  Future<String> readText(String path);
}

/// Parses and validates the content pack format (docs/content_pack_spec.md).
abstract final class PackParser {
  static const contentSchema = 1;
  static final _packId = RegExp(r'^[a-z0-9][a-z0-9._-]{2,63}$');
  static final _charId = RegExp(r'^[a-z0-9][a-z0-9_-]{0,39}$');
  static final _hex64 = RegExp(r'^[0-9a-f]{64}$');
  static final _color = RegExp(r'^#[0-9a-fA-F]{6}$');

  static const imageExtensions = {'svg', 'png', 'webp', 'jpg', 'jpeg'};
  static const audioExtensions = {'wav', 'ogg', 'opus', 'mp3', 'm4a'};
  static const allowedExtensions = {...imageExtensions, ...audioExtensions, 'json', 'txt', 'md'};

  static Future<CharacterPack> load(PackReader reader, {String locale = 'id'}) async {
    final manifest = parseManifest(await _read(reader, 'manifest.json'));
    final characters = <LoadedCharacter>[];
    final seen = <String>{};
    for (final id in manifest.characterIds) {
      if (!seen.add(id)) throw PackFailure('ID karakter ganda: $id');
      final base = 'characters/$id';
      final profile = parseProfile(await _read(reader, '$base/profile.json'), manifest.packId, id);
      final dialoguePath = manifest.assets.containsKey('$base/dialogues/$locale.json')
          ? '$base/dialogues/$locale.json'
          : '$base/dialogues/${manifest.localeDefault}.json';
      final dialogueText = await _read(reader, dialoguePath);
      final lines = parseDialogues(dialogueText, profile);
      final expressionFiles = _images(manifest, '$base/expressions/');
      final spriteFiles = _images(manifest, '$base/sprites/');
      if (manifest.assets.containsKey('$base/art.json')) {
        applyArtAliases(await _read(reader, '$base/art.json'), manifest, base,
            sprites: spriteFiles, expressions: expressionFiles);
      }
      characters.add(LoadedCharacter(
        profile: profile,
        lines: lines,
        expressionFiles: expressionFiles,
        spriteFiles: spriteFiles,
        fragments: parseFragments(dialogueText, profile),
        voiceClips: _voices(manifest, base),
      ));
    }
    return CharacterPack(manifest: manifest, characters: characters);
  }

  static PackManifest parseManifest(String text) {
    final j = _json(text, 'manifest.json');
    final packId = _str(j, 'pack_id');
    if (!_packId.hasMatch(packId)) throw PackFailure('pack_id tidak valid: $packId');
    final schema = j['content_schema'];
    if (schema is! int || schema > contentSchema) {
      throw const PackFailure('Pack membutuhkan versi aplikasi yang lebih baru.');
    }
    final version = j['pack_version'];
    if (version is! int || version < 1) throw const PackFailure('pack_version tidak valid.');
    final lic = j['license'];
    if (lic is! Map) throw const PackFailure('Pack wajib mencantumkan informasi lisensi (license).');
    final license = PackLicense(
      owner: _str(lic, 'owner'),
      permission: _str(lic, 'permission'),
      usageScope: _str(lic, 'usage_scope'),
      redistribution: _str(lic, 'redistribution'),
      attribution: lic['attribution'] as String?,
    );
    final chars = j['characters'];
    if (chars is! List || chars.isEmpty) throw const PackFailure('Pack tidak berisi karakter.');
    final ids = <String>[];
    for (final c in chars) {
      if (c is! String || !_charId.hasMatch(c)) throw PackFailure('ID karakter tidak valid: $c');
      ids.add(c);
    }
    final assets = <String, String>{};
    final rawAssets = j['assets'];
    if (rawAssets is! List) throw const PackFailure('Daftar assets wajib ada.');
    for (final a in rawAssets) {
      if (a is! Map) throw const PackFailure('Entri assets tidak valid.');
      final path = _str(a, 'path');
      final sha = _str(a, 'sha256');
      checkRelativePath(path);
      if (!_hex64.hasMatch(sha)) throw PackFailure('sha256 tidak valid untuk $path');
      if (assets.containsKey(path)) throw PackFailure('Asset ganda: $path');
      assets[path] = sha;
    }
    return PackManifest(
      packId: packId,
      version: version,
      displayName: _str(j, 'display_name'),
      contentSchema: schema,
      localeDefault: (j['locale_default'] as String?) ?? 'id',
      characterIds: ids,
      license: license,
      assets: assets,
      description: j['description'] as String?,
    );
  }

  static CharacterProfile parseProfile(String text, String packId, String expectedId) {
    final j = _json(text, 'profile.json');
    if (_str(j, 'id') != expectedId) throw PackFailure('profile.json id tidak cocok untuk $expectedId');
    final tiers = <AffectionTier>[];
    for (final t in (j['affection_tiers'] as List?) ?? const []) {
      final tier = AffectionTier.values.where((v) => v.name == t).firstOrNull;
      if (tier == null) throw PackFailure('affection tier tidak dikenal: $t');
      if (!tiers.contains(tier)) tiers.add(tier);
    }
    if (tiers.isEmpty) throw PackFailure('$expectedId: affection_tiers kosong.');
    tiers.sort((a, b) => a.index.compareTo(b.index));
    final gender = CharacterGender.values.where((g) => g.name == j['gender']).firstOrNull;
    if (gender == null) throw PackFailure('$expectedId: gender tidak valid.');
    final voice = (j['voice'] as Map?) ?? const {};
    return CharacterProfile(
      packId: packId,
      id: expectedId,
      displayName: _str(j, 'display_name'),
      franchise: _str(j, 'franchise'),
      gender: gender,
      traits: [for (final t in (j['traits'] as List?) ?? const []) t.toString()],
      supportedTiers: tiers,
      addressAs: (j['address_as'] as String?) ?? 'kamu',
      themeColor: _parseColor(j['theme_color'], 0xFF4F46E5),
      accentColor: _parseColor(j['accent_color'], 0xFFF59E0B),
      tagline: j['tagline'] as String?,
      addressSpeech: _speechMap(j['address_speech'], '$expectedId/address_speech', maxLen: 40),
      voice: VoiceProfile(
        basePitchHz: ((voice['base_pitch_hz'] as num?) ?? 260).toDouble().clamp(60, 900).toDouble(),
        speed: ((voice['speed'] as num?) ?? 1).toDouble().clamp(0.5, 2).toDouble(),
        brightness: ((voice['brightness'] as num?) ?? 0.5).toDouble().clamp(0, 1).toDouble(),
        supertonic: switch (voice['supertonic']) {
          {'sid': final int sid, 'pitch': final num pitch} when sid >= 0 && sid < 64 =>
            (sid: sid, pitch: pitch.toDouble().clamp(0.62, 1.35).toDouble()),
          _ => null,
        },
      ),
    );
  }

  static List<DialogueLine> parseDialogues(String text, CharacterProfile p) {
    final j = _json(text, 'dialogues');
    final raw = j['lines'];
    if (raw is! List) throw PackFailure('${p.id}: dialogues.lines wajib berupa list.');
    final out = <DialogueLine>[];
    final ids = <String>{};
    for (final l in raw) {
      if (l is! Map) throw PackFailure('${p.id}: baris dialog tidak valid.');
      final id = _str(l, 'id');
      if (!ids.add(id)) throw PackFailure('${p.id}: id dialog ganda $id');
      final context = _str(l, 'context');
      if (!ReactionContexts.all.contains(context)) throw PackFailure('${p.id}: context tidak dikenal $context');
      final tier = AffectionTier.values.where((t) => t.name == l['tier']).firstOrNull;
      if (tier == null) throw PackFailure('${p.id}/$id: tier tidak valid');
      if (!p.supportedTiers.contains(tier)) {
        throw PackFailure('${p.id}/$id: tier ${tier.name} tidak didukung karakter ini.');
      }
      final text = _str(l, 'text');
      if (text.length > 280) throw PackFailure('${p.id}/$id: teks terlalu panjang');
      final tone = Tone.values.where((t) => t.name == l['tone']).firstOrNull ?? ReactionContexts.defaultTone(context);
      final clip = l['clip'] as String?;
      if (clip != null) checkRelativePath(clip);
      out.add(DialogueLine(
        id: id,
        context: context,
        tier: tier,
        text: text,
        tone: tone,
        expression: (l['expression'] as String?) ?? ReactionContexts.defaultExpression(tone),
        clip: clip,
        speech: _speechMap(l['speech'], '${p.id}/$id'),
      ));
    }
    return out;
  }

  /// Optional `fragments` list in the dialogue file (opener/closer pieces).
  static List<DialogueFragment> parseFragments(String text, CharacterProfile p) {
    final raw = _json(text, 'dialogues')['fragments'];
    if (raw == null) return const [];
    if (raw is! List) throw PackFailure('${p.id}: dialogues.fragments wajib berupa list.');
    final out = <DialogueFragment>[];
    final ids = <String>{};
    for (final f in raw) {
      if (f is! Map) throw PackFailure('${p.id}: fragmen tidak valid.');
      final id = _str(f, 'id');
      if (!ids.add(id)) throw PackFailure('${p.id}: id fragmen ganda $id');
      final slot = FragmentSlot.values.where((s) => s.name == f['slot']).firstOrNull;
      if (slot == null) throw PackFailure('${p.id}/$id: slot harus open atau close');
      final tier = AffectionTier.values.where((t) => t.name == f['tier']).firstOrNull;
      if (tier == null) throw PackFailure('${p.id}/$id: tier tidak valid');
      if (!p.supportedTiers.contains(tier)) {
        throw PackFailure('${p.id}/$id: tier ${tier.name} tidak didukung karakter ini.');
      }
      Tone? tone;
      if (f['tone'] != null) {
        tone = Tone.values.where((t) => t.name == f['tone']).firstOrNull;
        if (tone == null) throw PackFailure('${p.id}/$id: tone tidak valid');
      }
      final t = _str(f, 'text');
      if (t.length > 120) throw PackFailure('${p.id}/$id: fragmen terlalu panjang');
      out.add(DialogueFragment(
          id: id, slot: slot, tier: tier, tone: tone, text: t, speech: _speechMap(f['speech'], '${p.id}/$id', maxLen: 120)));
    }
    return out;
  }

  /// Rejects absolute paths, `..`, backslashes, empty segments, hidden
  /// files and unknown extensions (zip-slip protection, TDD §8.3).
  static void checkRelativePath(String path) {
    if (path.isEmpty ||
        path.length > 200 ||
        path.startsWith('/') ||
        path.contains('\\') ||
        path.contains(':') ||
        path.contains('\u0000')) {
      throw PackFailure('Path tidak aman: $path');
    }
    final parts = path.split('/');
    for (final s in parts) {
      if (s.isEmpty || s == '.' || s == '..' || s.startsWith('.')) throw PackFailure('Path tidak aman: $path');
    }
    final ext = parts.last.contains('.') ? parts.last.split('.').last.toLowerCase() : '';
    if (!allowedExtensions.contains(ext)) throw PackFailure('Jenis file tidak diizinkan: $path');
  }

  /// expression key → image path under [prefix] (`expressions/` for
  /// square portraits, `sprites/` for half-body art).
  static Map<String, String> _images(PackManifest m, String prefix) {
    final out = <String, String>{};
    for (final path in m.assets.keys) {
      if (!path.startsWith(prefix)) continue;
      final file = path.substring(prefix.length);
      if (file.contains('/')) continue;
      final dot = file.lastIndexOf('.');
      if (dot <= 0 || !imageExtensions.contains(file.substring(dot + 1).toLowerCase())) continue;
      final key = file.substring(0, dot);
      // Prefer raster images (user-supplied art) over SVG placeholders.
      final existing = out[key];
      if (existing == null || existing.endsWith('.svg')) out[key] = path;
    }
    return out;
  }

  static final _aliasKey = RegExp(r'^(sprites|expressions)/([a-z_]+)$');

  /// `art.json`: `{"alias": {"sprites/proud": "sprites/happy.webp", ...}}`.
  /// Lets one image serve several expressions (or both art styles) instead
  /// of storing identical copies. Targets must be images of the same
  /// character that are listed in the manifest.
  static void applyArtAliases(
    String text,
    PackManifest m,
    String base, {
    required Map<String, String> sprites,
    required Map<String, String> expressions,
  }) {
    final j = _json(text, '$base/art.json');
    final alias = j['alias'];
    if (alias == null) return;
    if (alias is! Map || alias.length > 64) throw PackFailure('$base/art.json: alias tidak valid.');
    for (final e in alias.entries) {
      final key = e.key, target = e.value;
      final k = key is String ? _aliasKey.firstMatch(key) : null;
      if (k == null || target is! String) throw PackFailure('$base/art.json: alias tidak valid: $key');
      checkRelativePath(target);
      final dot = target.lastIndexOf('.');
      final ext = dot < 0 ? '' : target.substring(dot + 1).toLowerCase();
      final full = '$base/$target';
      if (!(target.startsWith('sprites/') || target.startsWith('expressions/')) ||
          target.substring(target.indexOf('/') + 1).contains('/') ||
          !imageExtensions.contains(ext) ||
          !m.assets.containsKey(full)) {
        throw PackFailure('$base/art.json: target alias tidak ada atau bukan gambar: $target');
      }
      (k.group(1) == 'sprites' ? sprites : expressions)[k.group(2)!] = full;
    }
  }

  static Map<Tone, List<String>> _voices(PackManifest m, String base) {
    final out = <Tone, List<String>>{};
    final prefix = '$base/voice/';
    for (final path in m.assets.keys) {
      if (!path.startsWith(prefix)) continue;
      final rest = path.substring(prefix.length).split('/');
      if (rest.length != 2) continue;
      final tone = Tone.values.where((t) => t.name == rest[0]).firstOrNull;
      final ext = rest[1].split('.').last.toLowerCase();
      if (tone == null || !audioExtensions.contains(ext)) continue;
      (out[tone] ??= []).add(path);
    }
    for (final l in out.values) {
      l.sort();
    }
    return out;
  }

  static final _lang = RegExp(r'^[a-z]{2,3}$');

  /// `{"ja": "..."}` → validated map (language codes, length, placeholders).
  static Map<String, String> _speechMap(Object? raw, String where, {int maxLen = 280}) {
    if (raw == null) return const {};
    if (raw is! Map) throw PackFailure('$where: speech harus berupa object {bahasa: teks}.');
    final out = <String, String>{};
    for (final e in raw.entries) {
      final k = e.key, v = e.value;
      if (k is! String || !_lang.hasMatch(k)) throw PackFailure('$where: kode bahasa tidak valid: $k');
      if (v is! String || v.trim().isEmpty || v.length > maxLen) throw PackFailure('$where: teks ucapan tidak valid ($k)');
      if (v.replaceAll('{address}', '').contains('{')) throw PackFailure('$where: placeholder tidak dikenal ($k)');
      out[k] = v;
    }
    return out;
  }

  static Future<String> _read(PackReader r, String path) async {
    try {
      return await r.readText(path);
    } catch (_) {
      throw PackFailure('File wajib tidak ditemukan: $path');
    }
  }

  static Map<String, Object?> _json(String text, String what) {
    try {
      final v = jsonDecode(text);
      if (v is Map) return v.cast<String, Object?>();
    } catch (_) {}
    throw PackFailure('$what bukan JSON object yang valid.');
  }

  static String _str(Map j, String key) {
    final v = j[key];
    if (v is String && v.trim().isNotEmpty) return v;
    throw PackFailure('Field "$key" wajib diisi.');
  }

  static int _parseColor(Object? v, int fallback) {
    if (v is String && _color.hasMatch(v)) return 0xFF000000 | int.parse(v.substring(1), radix: 16);
    return fallback;
  }
}
