// Generates the bundled fan-made character pack.
//
//   dart run tool/fan_pack/generate.dart
//
// Output: assets/packs/aegis_fanmade.zip (deterministic). Everything is
// generated here: chibi SVG portraits and half-body sprites (6 expressions
// each, sprite.dart), procedural "babble" voice clips (WAV, per tone) and
// the JSON content.
//
// Your own art (tool/fan_pack/custom/<id>/{sprites,expressions}/<expr>.webp,
// imported with import_art.dart) is always included and replaces the drawn
// art for that character. Identical files are stored once (art.json
// aliases). The generator refuses to overwrite a pack zip that contains
// images it did not make (e.g. edited by hand); pass --force to overwrite.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../pack_builder.dart';
import 'fragments.dart';
import 'speech_ja.dart';
import 'speech_ja_fragments.dart';
import 'roster.dart';
import 'roster_romance.dart';
import 'roster_romance_hoyo.dart';
import 'roster_m3.dart';
import 'roster_more.dart';
import 'roster_work.dart';
import 'sprite.dart';

const packId = 'aegis.fanmade';
const expressions = ['neutral', 'happy', 'proud', 'worried', 'angry', 'shocked'];
const tones = ['praise', 'critique', 'advice', 'shocked', 'neutral'];
const clipsPerTone = 2;

Future<void> main(List<String> args) async {
  final work = Directory(p.join('build', 'fan_pack_src', packId));
  if (work.existsSync()) work.deleteSync(recursive: true);
  work.createSync(recursive: true);

  for (final c in roster) {
    final base = p.join(work.path, 'characters', c.id);
    _write(p.join(base, 'profile.json'), _json(_profile(c)));
    _write(p.join(base, 'dialogues', 'id.json'), _json({'lines': _lines(c), 'fragments': _fragments(c)}));
    _art(c, base);
    for (final t in tones) {
      for (var v = 0; v < clipsPerTone; v++) {
        _writeBytes(p.join(base, 'voice', t, '${t}_${v + 1}.wav'), babble(c, t, v));
      }
    }
  }
  _write(
    p.join(work.path, 'manifest.json'),
    _json({
      'pack_id': packId,
      'pack_version': 12,
      'display_name': 'AegisLedger Fanmade Pack',
      'description': 'Fanmade: dialog orisinal bergaya karakter canon, potret chibi + sprite half-body '
          'buatan kode, dan voice babble.',
      'content_schema': 1,
      'locale_default': 'id',
      'license': {
        'owner': 'Fanmade non-komersial. Nama dan karakter milik pemegang hak masing-masing.',
        'permission': _customIds.isEmpty
            ? 'Dialog, potret, dan suara dibuat orisinal untuk AegisLedger; tidak memakai aset resmi.'
            : 'Dialog dan suara dibuat orisinal untuk AegisLedger. Gambar untuk ${_customIds.join(', ')} '
                'ditambahkan sendiri oleh pemilik aplikasi untuk pemakaian pribadi.',
        'usage_scope': 'personal-non-commercial',
        'redistribution': 'not-allowed',
      },
      'characters': [for (final c in roster) c.id],
    }),
  );

  final target = File(p.join('assets', 'packs', 'aegis_fanmade.zip'));
  final foreign = _foreignImages(target, work);
  if (foreign.isNotEmpty && !args.contains('--force')) {
    stderr
      ..writeln('BERHENTI: ${target.path} berisi ${foreign.length} gambar yang tidak dibuat generator, mis.:')
      ..writeln(foreign.take(5).map((f) => '  $f').join('\n'))
      ..writeln('Itu mungkin hasil editmu. Simpan dulu (ekstrak zip-nya), lalu impor:')
      ..writeln('  dart run tool/fan_pack/import_art.dart <folder hasil ekstrak> --ffmpeg <ffmpeg>')
      ..writeln('Atau jalankan ulang dengan --force untuk tetap menimpa.');
    exit(1);
  }
  final out = await buildPack(work, target);
  stdout.writeln('Fan pack: ${roster.length} characters → ${out.path} '
      '(${(out.lengthSync() / 1024).toStringAsFixed(0)} KiB)'
      '${_customIds.isEmpty ? '' : ', art sendiri: ${_customIds.join(', ')}'}');
}

// ---------------------------------------------------------------------- art

final _customIds = <String>[];

/// Drawn SVG art, or the user's own art from `tool/fan_pack/custom/<id>/`.
/// Expressions without their own image fall back to the custom neutral.
/// Identical images are written once; other uses become art.json aliases.
void _art(Char c, String base) {
  final stored = <String, String>{}; // sha1 → stored path (relative to base)
  final alias = <String, String>{};
  var any = false;
  for (final folder in ['sprites', 'expressions']) {
    final dir = Directory(p.join('tool', 'fan_pack', 'custom', c.id, folder));
    final custom = <String, File>{
      if (dir.existsSync())
        for (final f in dir.listSync().whereType<File>())
          if (expressions.contains(p.basenameWithoutExtension(f.path)) &&
              const {'.png', '.webp', '.jpg', '.jpeg'}.contains(p.extension(f.path).toLowerCase()))
            p.basenameWithoutExtension(f.path): f,
    };
    for (final e in expressions) {
      final f = custom[e] ?? custom['neutral'];
      if (f == null) {
        _write(p.join(base, folder, '$e.svg'), folder == 'sprites' ? sprite(c, e) : portrait(c, e));
        continue;
      }
      any = true;
      final bytes = f.readAsBytesSync();
      final key = sha1.convert(bytes).toString();
      final rel = '$folder/$e${p.extension(f.path).toLowerCase()}';
      final existing = stored[key];
      if (existing == null) {
        stored[key] = rel;
        _writeBytes(p.join(base, folder, p.basename(rel)), bytes);
      } else {
        alias['$folder/$e'] = existing;
      }
    }
  }
  if (any) _customIds.add(c.id);
  if (alias.isNotEmpty) _write(p.join(base, 'art.json'), _json({'alias': alias}));
}

/// Raster/video files in an existing pack zip that this run would not
/// produce: someone edited the zip by hand.
List<String> _foreignImages(File zip, Directory work) {
  if (!zip.existsSync()) return const [];
  final produced = {
    for (final f in work.listSync(recursive: true).whereType<File>())
      p.relative(f.path, from: work.path).replaceAll(r'\', '/'),
  };
  try {
    final archive = ZipDecoder().decodeBytes(zip.readAsBytesSync());
    return [
      for (final f in archive.files)
        if (f.isFile &&
            RegExp(r'\.(png|webp|jpe?g|gif|webm|mp4)$', caseSensitive: false).hasMatch(f.name) &&
            !produced.contains(f.name))
          f.name,
    ];
  } catch (_) {
    return const [];
  }
}

// ------------------------------------------------------------------ content

Map<String, Object?> _profile(Char c) => {
      'id': c.id,
      'display_name': c.name,
      'franchise': c.franchise,
      'gender': c.gender,
      'traits': c.traits,
      'affection_tiers': c.tiers,
      'address_as': c.address,
      'theme_color': c.theme,
      'accent_color': c.accent,
      'tagline': c.tagline,
      'voice': {
        'base_pitch_hz': c.pitch,
        'speed': c.speed,
        'brightness': c.brightness,
        'supertonic': {'sid': c.supertonic.$1, 'pitch': c.supertonic.$2},
      },
      'address_speech': {'ja': addressJa[c.id]!},
    };

List<Map<String, Object?>> _lines(Char c) {
  final out = <Map<String, Object?>>[];
  void add(String id, String context, String tier, String text, String ja) {
    if (!c.tiers.contains(tier)) throw StateError('${c.id}: tier $tier not supported ($id)');
    final (tone, expr) = _toneExpr(c, context, tier);
    out.add({
      'id': id,
      'context': context,
      'tier': tier,
      'text': text,
      'tone': tone,
      'expression': expr,
      'speech': {'ja': ja},
    });
  }

  final all = {...c.lines, ...?milestoneLines[c.id]};
  all.forEach((context, byTier) {
    byTier.forEach((tier, text) {
      final ja = speechJa[c.id]?['$context.$tier'];
      if (ja == null) throw StateError('missing Japanese speech: ${c.id} $context.$tier');
      add('$context.$tier', context, tier, text, ja);
    });
  });

  // More variants per tier (roster_more.dart).
  moreLines[c.id]?.forEach((tier, list) {
    if (list.length != moreContexts.length) throw StateError('${c.id}/$tier: expected ${moreContexts.length} variants');
    final n = <String, int>{};
    for (var i = 0; i < list.length; i++) {
      final context = moreContexts[i];
      final k = n[context] = (n[context] ?? 1) + 1;
      add('$context.$tier.v$k', context, tier, list[i].$1, list[i].$2);
    }
  });

  // Romantic-tier extras (roster_romance*.dart): more variants per
  // reaction and "partner" versions of the attendance alarm.
  final romance = {...romanceNikke, ...romanceHoyo}[c.id];
  romance?.forEach((context, list) {
    if (!_romanceContexts.contains(context)) throw StateError('${c.id}: unknown romance context $context');
    for (var i = 0; i < list.length; i++) {
      add('$context.romantic.r${i + 1}', context, 'romantic', list[i].$1, list[i].$2);
    }
  });

  // Work attendance alarm (roster_work.dart): every character needs every
  // stage, note and closing line at least at the neutral tier.
  final work = workLines[c.id];
  if (work == null) throw StateError('${c.id}: no work alarm lines');
  for (final context in _workContexts) {
    final byTier = work[context];
    if (byTier == null || byTier['neutral'] == null) throw StateError('${c.id}: missing $context.neutral');
    byTier.forEach((tier, say) => add('$context.$tier', context, tier, say.$1, say.$2));
  }
  final unknown = work.keys.toSet().difference(_workContexts.toSet());
  if (unknown.isNotEmpty) throw StateError('${c.id}: unknown work contexts $unknown');
  return out;
}

final _romanceContexts = {
  'greeting', 'expense', 'expense_impulsive', 'income', 'transfer', 'budget_warning', 'goal_completed', //
  'budget_exceeded', 'streak', 'achievement', 'level_up', ..._workContexts,
};

final _workContexts = [
  for (final k in ['in', 'out']) ...[for (var i = 0; i < 6; i++) 'work_${k}_$i', 'work_${k}_done'],
  'work_note_late', 'work_note_absent', 'work_sp_late', 'work_sp_absent',
];

(String, String) _toneExpr(Char c, String context, String tier) => switch (context) {
      'expense' => ('neutral', tier == 'romantic' ? 'happy' : 'neutral'),
      'expense_impulsive' => ('critique', (c.id == 'hoshino' || tier == 'romantic') ? 'worried' : 'angry'),
      'income' => ('praise', 'happy'),
      'transfer' => ('neutral', 'neutral'),
      'budget_warning' => ('advice', 'worried'),
      'goal_completed' => ('praise', 'proud'),
      'budget_exceeded' => ('critique', (c.id == 'hoshino' || tier == 'romantic') ? 'worried' : 'shocked'),
      'streak' => ('praise', 'proud'),
      'achievement' => ('praise', 'happy'),
      'level_up' => ('praise', 'proud'),
      'voided' => ('shocked', 'shocked'),
      // Work alarm: calm → advice → worried → annoyed → angry → sulking.
      'work_in_0' || 'work_out_0' => ('neutral', tier == 'neutral' ? 'neutral' : 'happy'),
      'work_in_1' || 'work_out_1' => ('advice', 'neutral'),
      'work_in_2' || 'work_out_2' || 'work_note_late' || 'work_note_absent' => ('advice', 'worried'),
      'work_sp_late' || 'work_sp_absent' => ('advice', 'worried'),
      'work_in_3' || 'work_out_3' => ('critique', 'angry'),
      'work_in_4' || 'work_out_4' => ('critique', 'angry'),
      'work_in_5' || 'work_out_5' => ('critique', 'angry'),
      'work_in_done' || 'work_out_done' => ('praise', 'happy'),
      _ => ('neutral', 'happy'), // greeting
    };

List<Map<String, Object?>> _fragments(Char c) {
  final list = fragments[c.id] ?? const <Frag>[];
  final ja = fragmentsJa[c.id] ?? const <String?>[];
  if (ja.length != list.length) throw StateError('Japanese fragments misaligned for ${c.id}');
  return [
    for (var i = 0; i < list.length; i++)
      {
        'id': '${list[i].slot}.${i + 1}',
        'slot': list[i].slot,
        'tier': list[i].tier,
        if (list[i].tone != null) 'tone': list[i].tone,
        'text': list[i].text,
        if (ja[i] != null) 'speech': {'ja': ja[i]},
      },
  ];
}

// ----------------------------------------------------------------- portrait

const _skin = '#FDE7D7';
const _ink = '#2B1B2E';

String portrait(Char c, String expr) {
  final l = c.look;
  final m = l.male;
  final buf = StringBuffer()
    ..write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">')
    ..write('<defs>'
        '<radialGradient id="bg" cx="50%" cy="38%" r="75%">'
        '<stop offset="0" stop-color="${_shade(c.theme, 0.35)}"/><stop offset="1" stop-color="${c.theme}"/></radialGradient>'
        '<linearGradient id="hair" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="${_shade(l.hair, 0.12)}"/><stop offset="1" stop-color="${_shade(l.hair, -0.18)}"/></linearGradient>'
        '</defs>')
    ..write('<rect width="256" height="256" rx="40" fill="url(#bg)"/>')
    // sparkles in the accent colour
    ..write('<g fill="${c.accent}" opacity="0.55">'
        '<circle cx="34" cy="40" r="4"/><circle cx="220" cy="58" r="3"/><circle cx="210" cy="30" r="2"/>'
        '<path d="M222 196 l4 10 l10 4 l-10 4 l-4 10 l-4 -10 l-10 -4 l10 -4 z"/></g>');

  // back hair (outlined so it reads on same-hue backgrounds)
  final hairStroke = 'stroke="${_shade(l.hair, -0.45)}" stroke-width="2.5" stroke-linejoin="round"';
  buf.write('<g fill="url(#hair)" $hairStroke>');
  switch (l.style) {
    case 'long':
      buf.write('<path d="M62 112 C54 58 92 38 128 38 C164 38 202 58 194 112 L206 224 C178 238 78 238 50 224 Z"/>');
    case 'bob':
      buf.write('<path d="M60 112 C56 60 92 42 128 42 C164 42 200 60 196 112 L200 170 C186 180 70 180 56 170 Z"/>');
    case 'bun':
      buf
        ..write('<path d="M60 112 C56 60 92 42 128 42 C164 42 200 60 196 112 L198 156 C186 166 70 166 58 156 Z"/>')
        ..write('<circle cx="196" cy="160" r="18"/>');
    case 'twintails':
      buf
        ..write('<path d="M60 112 C56 60 92 42 128 42 C164 42 200 60 196 112 L198 160 C186 168 70 168 58 160 Z"/>')
        ..write('<path d="M70 78 C28 92 18 172 34 232 C46 242 62 232 58 218 C48 172 56 120 82 92 Z"/>')
        ..write('<path d="M186 78 C228 92 238 172 222 232 C210 242 194 232 198 218 C208 172 200 120 174 92 Z"/>');
    case 'side_tail':
      buf
        ..write('<path d="M62 112 C54 58 92 38 128 38 C164 38 202 58 194 112 L200 190 C180 200 76 200 56 190 Z"/>')
        ..write('<path d="M186 76 C232 90 240 170 222 230 C210 240 194 230 198 216 C208 170 200 118 172 90 Z"/>');
    default: // short
      buf.write('<path d="M64 110 C60 60 94 42 128 42 C162 42 196 60 192 110 L190 134 C172 122 84 122 66 134 Z"/>');
  }
  buf.write('</g>');

  // shoulders + collar
  buf
    ..write('<path d="M44 256 C52 206 90 186 128 186 C166 186 204 206 212 256 Z" fill="${_shade(c.theme, -0.25)}"/>')
    ..write('<path d="M104 190 L128 216 L152 190" fill="none" stroke="${c.accent}" stroke-width="6" stroke-linejoin="round"/>')
    ..write('<rect x="114" y="168" width="28" height="26" rx="8" fill="${_shade(_skin, -0.06)}"/>')
    ..write('<ellipse cx="128" cy="122" rx="${m ? 56 : 58}" ry="${m ? 62 : 60}" fill="$_skin" stroke="#E2B9A3" stroke-width="2"/>');

  // bangs
  buf.write('<g fill="url(#hair)" $hairStroke>');
  if (m) {
    buf.write('<path d="M68 112 C64 66 96 48 128 48 C160 48 192 66 188 112 L178 94 L170 110 L158 88 L146 106 L134 84 L122 106 L110 86 L98 108 L86 90 L78 110 Z"/>');
  } else {
    buf.write('<path d="M70 108 C68 64 96 50 128 50 C160 50 188 64 186 108 L176 90 L166 108 L154 86 L142 104 L128 82 L114 104 L102 86 L90 108 L80 90 Z"/>');
  }
  buf.write('</g>');
  if (l.streak != null) {
    buf.write('<path d="M150 56 C164 60 176 72 180 96 L172 86 L164 100 L158 80 Z" fill="${l.streak}"/>');
  }
  if (l.ahoge) {
    buf.write('<path d="M128 52 C118 30 142 22 134 6 C152 22 140 42 128 52 Z" fill="url(#hair)" $hairStroke/>');
  }

  _face(buf, c, expr);
  buf.write('</svg>');
  return buf.toString();
}

void _face(StringBuffer b, Char c, String expr) {
  final l = c.look;
  final m = l.male;
  final eyeRy = m ? 10.0 : 13.0;
  final eyeRx = m ? 10.0 : 11.0;
  const ly = 130.0;
  const lx = 104.0;
  const rx = 152.0;
  final brow = m ? 5 : 3.5;

  void eye(double x, String iris, {double ry = 0, double irisR = 0}) {
    final r = ry == 0 ? eyeRy : ry;
    final ir = irisR == 0 ? eyeRx - 3 : irisR;
    b
      ..write('<ellipse cx="$x" cy="$ly" rx="$eyeRx" ry="$r" fill="#FFFFFF"/>')
      ..write('<ellipse cx="$x" cy="${ly + 1}" rx="$ir" ry="${min(r - 2, ir + 2)}" fill="$iris"/>')
      ..write('<ellipse cx="$x" cy="${ly + 2}" rx="${ir / 2}" ry="${ir / 1.6}" fill="${_shade(iris, -0.45)}"/>')
      ..write('<circle cx="${x - 3}" cy="${ly - 3}" r="3" fill="#FFFFFF"/>')
      ..write('<path d="M${x - eyeRx - 1} ${ly - r + 3} Q$x ${ly - r - 3} ${x + eyeRx + 1} ${ly - r + 3}" '
          'fill="none" stroke="$_ink" stroke-width="${m ? 3 : 3.5}" stroke-linecap="round"/>');
  }

  void brows(double lInner, double lOuter, double rInner, double rOuter) => b.write(
      '<path d="M${lx - 12} $lOuter L${lx + 10} $lInner M${rx - 10} $rInner L${rx + 12} $rOuter" '
      'fill="none" stroke="${_shade(l.hair, -0.35)}" stroke-width="$brow" stroke-linecap="round"/>');

  void blush() => b.write('<g fill="#F28CA0" opacity="0.5">'
      '<ellipse cx="88" cy="152" rx="11" ry="5"/><ellipse cx="168" cy="152" rx="11" ry="5"/></g>');

  void mouthStroke(String d) =>
      b.write('<path d="$d" fill="none" stroke="$_ink" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>');

  final iris2 = l.eyes2 ?? l.eyes;
  switch (expr) {
    case 'happy':
      brows(108, 110, 108, 110);
      b.write('<path d="M${lx - 11} ${ly + 2} Q$lx ${ly - 12} ${lx + 11} ${ly + 2} M${rx - 11} ${ly + 2} Q$rx ${ly - 12} ${rx + 11} ${ly + 2}" '
          'fill="none" stroke="$_ink" stroke-width="4" stroke-linecap="round"/>');
      blush();
      b.write('<path d="M112 154 Q128 176 144 154 Z" fill="#B4374B"/><path d="M120 164 Q128 170 136 164 Q128 160 120 164 Z" fill="#F08A9B"/>');
    case 'proud':
      brows(106, 110, 106, 110);
      eye(lx, l.eyes, ry: eyeRy - 3);
      eye(rx, iris2, ry: eyeRy - 3);
      b.write('<path d="M${lx - 12} ${ly - 6} L${lx + 12} ${ly - 4} M${rx - 12} ${ly - 4} L${rx + 12} ${ly - 6}" '
          'stroke="$_skin" stroke-width="7"/>');
      if (!m) blush();
      mouthStroke('M116 158 Q132 166 142 152');
      b.write('<path d="M200 96 l3 7 l7 3 l-7 3 l-3 7 l-3 -7 l-7 -3 l7 -3 z" fill="${c.accent}"/>');
    case 'worried':
      brows(100, 110, 100, 110);
      eye(lx, l.eyes);
      eye(rx, iris2);
      if (!m) blush();
      mouthStroke('M116 162 Q122 156 128 162 Q134 168 140 162');
    case 'angry':
      brows(114, 102, 114, 102);
      eye(lx, l.eyes, ry: eyeRy - 3);
      eye(rx, iris2, ry: eyeRy - 3);
      mouthStroke('M114 164 Q128 152 142 164');
      b.write('<path d="M186 74 q6 -2 6 -8 M196 70 q-2 6 4 8 M190 86 q-6 0 -8 6 M200 82 q0 6 6 8" '
          'fill="none" stroke="#E11D48" stroke-width="4" stroke-linecap="round"/>');
    case 'shocked':
      brows(96, 100, 96, 100);
      eye(lx, l.eyes, ry: eyeRy + 3, irisR: 5);
      eye(rx, iris2, ry: eyeRy + 3, irisR: 5);
      b
        ..write('<ellipse cx="128" cy="164" rx="8" ry="10" fill="#8E2A3A"/>')
        ..write('<path d="M190 96 C182 108 184 118 192 118 C200 118 202 108 190 96 Z" fill="#93C5FD"/>');
    default: // neutral
      brows(106, 108, 106, 108);
      eye(lx, l.eyes);
      eye(rx, iris2);
      mouthStroke('M118 158 Q128 164 138 158');
  }
}

/// Lightens (amount > 0) or darkens (amount < 0) a #RRGGBB colour.
String _shade(String hex, double amount) {
  final v = int.parse(hex.substring(1), radix: 16);
  int ch(int c) {
    final f = amount >= 0 ? c + (255 - c) * amount : c * (1 + amount);
    return f.round().clamp(0, 255);
  }

  final r = ch((v >> 16) & 0xFF), g = ch((v >> 8) & 0xFF), bl = ch(v & 0xFF);
  return '#${[r, g, bl].map((x) => x.toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';
}

// -------------------------------------------------------------------- voice

const _rate = 16000;

/// Procedural babble ("voice blips" à la visual novels): syllables of a
/// harmonic tone whose pitch contour encodes the emotion.
Uint8List babble(Char c, String tone, int variant) {
  final rnd = Random(_seed('${c.id}/$tone/$variant'));
  final syllables = switch (tone) {
    'shocked' => 3 + rnd.nextInt(2),
    'critique' => 4 + rnd.nextInt(3),
    'advice' => 6 + rnd.nextInt(3),
    'praise' => 5 + rnd.nextInt(3),
    _ => 4 + rnd.nextInt(3),
  };
  final samples = <double>[];
  for (var s = 0; s < syllables; s++) {
    final pos = syllables == 1 ? 0.0 : s / (syllables - 1);
    final contour = switch (tone) {
      'praise' => 1.0 + 0.28 * pos + 0.06 * sin(pos * pi * 3),
      'critique' => 1.18 - 0.3 * pos,
      'shocked' => s == 0 ? 1.55 : 1.3 - 0.08 * s,
      'advice' => 1.0 - 0.06 * sin(pos * pi),
      _ => 1.0 + 0.04 * sin(pos * pi * 2),
    };
    final f0 = c.pitch * contour * (1 + (rnd.nextDouble() - 0.5) * 0.12);
    final dur = (0.065 + rnd.nextDouble() * 0.05) / c.speed * (tone == 'shocked' && s == 0 ? 1.6 : 1);
    final n = (dur * _rate).round();
    // Per-syllable "vowel": random harmonic weighting, scaled by brightness.
    final h2 = (0.25 + rnd.nextDouble() * 0.5) * (0.4 + c.brightness);
    final h3 = (0.1 + rnd.nextDouble() * 0.35) * c.brightness;
    final h4 = (0.05 + rnd.nextDouble() * 0.2) * c.brightness;
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final vib = 1 + 0.015 * sin(2 * pi * 6 * t);
      final ph = 2 * pi * f0 * vib * t;
      var v = sin(ph) + h2 * sin(2 * ph) + h3 * sin(3 * ph) + h4 * sin(4 * ph);
      final attack = min(1.0, i / (0.008 * _rate));
      final release = min(1.0, (n - i) / (0.025 * _rate));
      v *= attack * release;
      samples.add(v);
    }
    final gap = ((0.018 + rnd.nextDouble() * 0.03) / c.speed * _rate).round();
    samples.addAll(List.filled(gap, 0.0));
  }
  var peak = 0.0;
  for (final v in samples) {
    peak = max(peak, v.abs());
  }
  final gain = peak == 0 ? 0 : 0.55 / peak;
  return _wav([for (final v in samples) (v * gain * 32767).round().clamp(-32768, 32767)]);
}

Uint8List _wav(List<int> pcm) {
  final data = ByteData(44 + pcm.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + pcm.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, _rate, Endian.little)
    ..setUint32(28, _rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, pcm.length * 2, Endian.little);
  for (var i = 0; i < pcm.length; i++) {
    data.setInt16(44 + i * 2, pcm[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

int _seed(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

// ---------------------------------------------------------------------- io

String _json(Object o) => const JsonEncoder.withIndent('  ').convert(o);

void _write(String path, String text) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(text);
}

void _writeBytes(String path, List<int> bytes) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes);
}
