// Half-body "visual novel" sprites for the fan pack (300×400 SVG).
//
// Original fan art drawn in code from each character's well-known design
// cues (hair colour/style, eye colour, outfit palette, halo...). No
// official artwork is copied, traced or embedded.
import 'roster.dart';

const _skin = '#FCE3D3';
const _skinShade = '#EFC3AE';
const _ink = '#2A1A2C';

String shadeHex(String hex, double amount) {
  final v = int.parse(hex.substring(1), radix: 16);
  int ch(int c) {
    final f = amount >= 0 ? c + (255 - c) * amount : c * (1 + amount);
    return f.round().clamp(0, 255);
  }

  final r = ch((v >> 16) & 0xFF), g = ch((v >> 8) & 0xFF), b = ch(v & 0xFF);
  return '#${[r, g, b].map((x) => x.toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';
}

String sprite(Char c, String expr) {
  final l = c.look;
  final o = l.outfit;
  final m = l.male;
  final hair = l.hair;
  final hairDark = shadeHex(hair, -0.38);
  final line = shadeHex(c.theme, -0.6);
  final b = StringBuffer()
    ..write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 400">')
    ..write('<defs>'
        '<linearGradient id="hair" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="${shadeHex(hair, 0.18)}"/>'
        '<stop offset="0.55" stop-color="$hair"/>'
        '<stop offset="1" stop-color="${shadeHex(hair, -0.22)}"/></linearGradient>'
        '<linearGradient id="cloth" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="${shadeHex(o.primary, 0.1)}"/>'
        '<stop offset="1" stop-color="${shadeHex(o.primary, -0.25)}"/></linearGradient>'
        '${_irisGradient('irisL', l.eyes)}${_irisGradient('irisR', l.eyes2 ?? l.eyes)}'
        '</defs>')
    // Transparent cut-out: the app draws the backdrop, so the character can
    // stand over a full-screen scene as well as inside a card.
    ..write('<g>');

  final hairStroke = 'stroke="$hairDark" stroke-width="2" stroke-linejoin="round"';

  // ------------------------------------------------------------- back hair
  b.write('<g fill="url(#hair)" $hairStroke>');
  switch (l.style) {
    case 'long':
      b.write('<path d="M92 132 C82 62 116 46 150 46 C184 46 218 62 208 132 C214 200 224 280 230 352 '
          'C206 372 94 372 70 352 C76 280 86 200 92 132 Z"/>');
    case 'twintails':
      b
        ..write('<path d="M96 130 C88 66 118 50 150 50 C182 50 212 66 204 130 L208 200 C190 212 110 212 92 200 Z"/>')
        ..write('<path d="M104 88 C54 100 36 210 52 330 C58 356 84 352 84 334 C76 262 80 168 116 108 Z"/>')
        ..write('<path d="M196 88 C246 100 264 210 248 330 C242 356 216 352 216 334 C224 262 220 168 184 108 Z"/>');
    case 'bob':
      b.write('<path d="M94 130 C86 64 118 50 150 50 C182 50 214 64 206 130 L212 206 C196 222 104 222 88 206 Z"/>');
    case 'bun':
      // swept back into a low bun that peeks out beside the neck
      b
        ..write('<path d="M94 130 C86 64 118 50 150 50 C182 50 214 64 206 130 L208 184 C196 196 104 196 92 184 Z"/>')
        ..write('<circle cx="204" cy="184" r="21"/>')
        ..write('<path d="M190 176 Q204 168 218 178 M192 190 Q204 198 216 190" fill="none" stroke="$hairDark" stroke-width="1.5" opacity="0.7"/>');
    default: // short
      b.write('<path d="M100 126 C94 70 122 52 150 52 C178 52 206 70 200 126 L198 150 C186 140 114 140 102 150 Z"/>');
  }
  b.write('</g>');
  if (l.style == 'bun') {
    // hair stick through the bun
    b.write('<path d="M184 166 L226 200" stroke="${o.trim}" stroke-width="3.5" stroke-linecap="round"/>');
  }
  if (l.style == 'twintails') {
    // hair ties
    b
      ..write('<circle cx="106" cy="98" r="7" fill="${o.trim}" stroke="$_ink" stroke-width="1.5"/>')
      ..write('<circle cx="194" cy="98" r="7" fill="${o.trim}" stroke="$_ink" stroke-width="1.5"/>');
  }

  // ------------------------------------------------------------ neck & body
  b
    ..write('<path d="M136 182 L136 218 Q150 228 164 218 L164 182 Z" fill="$_skinShade"/>')
    ..write('<path d="M136 196 Q150 212 164 196 L164 182 L136 182 Z" fill="${shadeHex(_skinShade, -0.08)}" opacity="0.6"/>')
    ..write('<path d="M52 400 C54 300 82 246 126 230 L174 230 C218 246 246 300 248 400 Z" fill="url(#cloth)" '
        'stroke="$line" stroke-width="2"/>')
    // sleeves / arm folds
    ..write('<path d="M88 286 Q78 340 76 400 M212 286 Q222 340 224 400" fill="none" '
        'stroke="${shadeHex(o.primary, -0.4)}" stroke-width="3" stroke-linecap="round" opacity="0.7"/>');
  _outfit(b, o, m);

  // ears (visible on short hair)
  if (l.style == 'short') {
    b
      ..write('<ellipse cx="103" cy="140" rx="8" ry="12" fill="$_skin" stroke="$_skinShade" stroke-width="2"/>')
      ..write('<ellipse cx="197" cy="140" rx="8" ry="12" fill="$_skin" stroke="$_skinShade" stroke-width="2"/>');
  }

  // ------------------------------------------------------------------ face
  b.write(m
      ? '<path d="M104 122 C104 84 124 68 150 68 C176 68 196 84 196 122 C196 156 184 178 150 194 '
          'C116 178 104 156 104 122 Z" fill="$_skin" stroke="$_skinShade" stroke-width="2"/>'
      : '<path d="M106 124 C106 84 126 70 150 70 C174 70 194 84 194 124 C194 156 180 180 150 194 '
          'C120 180 106 156 106 124 Z" fill="$_skin" stroke="$_skinShade" stroke-width="2"/>');
  // shadow under the fringe
  b.write('<path d="M108 112 C126 124 174 124 192 112 L192 122 C172 132 128 132 108 122 Z" fill="$_skinShade" opacity="0.45"/>');

  // ------------------------------------------------------------ front hair
  b.write('<g fill="url(#hair)" $hairStroke>');
  if (m) {
    b.write('<path d="M100 120 C98 70 124 56 150 56 C176 56 202 70 200 120 L192 104 L186 122 L176 96 '
        'L166 116 L154 90 L142 114 L130 94 L120 118 L110 100 Z"/>');
  } else {
    b.write('<path d="M102 124 C98 72 124 58 150 58 C176 58 202 72 198 124 L190 106 L184 128 L172 98 '
        'L162 120 L150 92 L138 120 L128 98 L116 128 L110 106 Z"/>');
    // side locks framing the face (longer for long hair)
    final len = switch (l.style) { 'long' => 262.0, 'twintails' => 218.0, _ => 206.0 };
    b
      ..write('<path d="M104 108 C94 150 94 ${len - 40} 102 $len C110 ${len - 20} 114 170 114 126 Z"/>')
      ..write('<path d="M196 108 C206 150 206 ${len - 40} 198 $len C190 ${len - 20} 186 170 186 126 Z"/>');
  }
  b.write('</g>');
  // hair shine
  b.write('<path d="M124 76 Q150 66 176 76" fill="none" stroke="#FFFFFF" stroke-width="4" '
      'stroke-linecap="round" opacity="0.35"/>');
  if (l.streak != null) {
    b.write('<path d="M164 62 C178 68 190 82 192 108 L184 98 L176 112 L170 88 Z" fill="${l.streak}" $hairStroke/>');
  }
  if (l.ahoge) {
    b.write('<path d="M150 60 C138 36 164 26 154 8 C176 26 162 48 150 60 Z" fill="url(#hair)" $hairStroke/>');
  }

  _face(b, c, expr);
  _accessories(b, c);
  b.write('</g>');
  b.write('</svg>');
  return b.toString();
}

String _irisGradient(String id, String color) => '<linearGradient id="$id" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="${shadeHex(color, -0.5)}"/>'
    '<stop offset="0.55" stop-color="$color"/>'
    '<stop offset="1" stop-color="${shadeHex(color, 0.45)}"/></linearGradient>';

void _outfit(StringBuffer b, Outfit o, bool male) {
  final dark = shadeHex(o.primary, -0.35);
  switch (o.kind) {
    case 'blazer':
      b
        ..write('<path d="M126 230 L150 300 L174 230 Z" fill="${o.secondary}" stroke="${shadeHex(o.secondary, -0.2)}" stroke-width="1.5"/>')
        ..write('<path d="M132 228 L150 244 L168 228 L172 236 L150 254 L128 236 Z" fill="${o.secondary}" stroke="${shadeHex(o.secondary, -0.25)}" stroke-width="1.5"/>')
        ..write('<path d="M145 246 L155 246 L160 304 L150 318 L140 304 Z" fill="${o.trim}"/>')
        ..write('<path d="M126 230 L148 304 L118 274 L110 244 Z M174 230 L152 304 L182 274 L190 244 Z" fill="$dark" opacity="0.85"/>')
        ..write('<circle cx="150" cy="340" r="4" fill="${o.trim}"/><circle cx="150" cy="364" r="4" fill="${o.trim}"/>');
    case 'military':
      b
        ..write('<path d="M124 212 L176 212 L180 240 L150 252 L120 240 Z" fill="${o.secondary}" stroke="${o.trim}" stroke-width="2"/>')
        ..write('<path d="M150 252 L150 400" stroke="${o.trim}" stroke-width="3"/>')
        ..write('<g fill="${o.secondary}" stroke="${o.trim}" stroke-width="1.5">'
            '<circle cx="138" cy="282" r="4"/><circle cx="162" cy="282" r="4"/>'
            '<circle cx="138" cy="318" r="4"/><circle cx="162" cy="318" r="4"/>'
            '<circle cx="138" cy="354" r="4"/><circle cx="162" cy="354" r="4"/></g>')
        ..write('<path d="M84 254 L124 238 L126 250 L88 266 Z M216 254 L176 238 L174 250 L212 266 Z" fill="${o.trim}"/>')
        ..write('<path d="M96 250 L204 330" stroke="${o.secondary}" stroke-width="7" opacity="0.85"/>');
    case 'suit':
      b
        ..write('<path d="M128 230 L150 296 L172 230 Z" fill="${o.secondary}"/>')
        ..write('<path d="M145 240 L155 240 L159 296 L150 308 L141 296 Z" fill="${o.trim}"/>')
        ..write('<path d="M128 230 L150 312 L124 300 L104 250 Z M172 230 L150 312 L176 300 L196 250 Z" fill="$dark"/>')
        ..write('<path d="M128 230 L150 312 M172 230 L150 312" stroke="${shadeHex(o.primary, 0.3)}" stroke-width="1.5"/>')
        ..write('<circle cx="150" cy="330" r="4" fill="${shadeHex(o.primary, 0.4)}"/>')
        ..write('<path d="M110 270 L126 268" stroke="${o.trim}" stroke-width="4" stroke-linecap="round"/>');
    case 'jacket':
      b
        ..write('<path d="M124 232 Q150 252 176 232 L184 400 L116 400 Z" fill="${o.secondary}"/>')
        ..write('<path d="M124 232 L116 400 L96 400 C100 320 104 270 124 232 Z M176 232 L184 400 L204 400 C200 320 196 270 176 232 Z" fill="$dark" opacity="0.55"/>')
        ..write('<path d="M118 260 L118 400 M182 260 L182 400" stroke="${o.trim}" stroke-width="3"/>')
        ..write('<path d="M124 232 Q150 252 176 232" fill="none" stroke="${shadeHex(o.secondary, -0.3)}" stroke-width="2"/>');
    case 'hoodie':
      b
        ..write('<path d="M104 236 Q150 276 196 236 Q176 220 150 222 Q124 220 104 236 Z" fill="$dark"/>')
        ..write('<path d="M138 250 L136 300 M162 250 L164 300" stroke="${o.trim}" stroke-width="3" stroke-linecap="round"/>')
        ..write('<circle cx="136" cy="302" r="4" fill="${o.trim}"/><circle cx="164" cy="302" r="4" fill="${o.trim}"/>')
        ..write('<path d="M112 340 Q150 352 188 340 L190 380 Q150 392 110 380 Z" fill="$dark" opacity="0.6"/>')
        ..write('<path d="M150 270 L150 400" stroke="${shadeHex(o.primary, -0.5)}" stroke-width="2" opacity="0.5"/>');
    case 'coat':
      b
        ..write('<path d="M118 206 L182 206 L194 246 L150 266 L106 246 Z" fill="${o.primary}" stroke="${o.trim}" stroke-width="3"/>')
        ..write('<path d="M130 240 L150 300 L170 240 Z" fill="${o.secondary}"/>')
        ..write('<path d="M150 300 L150 400" stroke="${o.trim}" stroke-width="3"/>')
        ..write('<path d="M134 300 L130 400 M166 300 L170 400" stroke="${o.trim}" stroke-width="2" opacity="0.8"/>')
        ..write('<g fill="${o.trim}"><circle cx="150" cy="320" r="4"/><circle cx="150" cy="346" r="4"/><circle cx="150" cy="372" r="4"/></g>')
        ..write('<path d="M82 262 L118 244 L120 256 L86 274 Z M218 262 L182 244 L180 256 L214 274 Z" fill="${o.secondary}" opacity="0.85"/>');
    case 'labcoat':
      // white coat (primary) over a dark high-collar blouse (secondary)
      b
        ..write('<path d="M124 230 L150 322 L176 230 Z" fill="${o.secondary}"/>')
        ..write('<path d="M134 210 L166 210 L168 234 Q150 242 132 234 Z" fill="${o.secondary}" stroke="${shadeHex(o.secondary, -0.4)}" stroke-width="1.5"/>')
        ..write('<path d="M124 230 L150 322 L134 322 L104 250 Z M176 230 L150 322 L166 322 L196 250 Z" '
            'fill="${shadeHex(o.primary, -0.06)}" stroke="${shadeHex(o.primary, -0.3)}" stroke-width="1.5"/>')
        ..write('<path d="M150 322 L150 400" stroke="${shadeHex(o.primary, -0.3)}" stroke-width="2"/>')
        ..write('<g fill="${shadeHex(o.primary, -0.12)}"><circle cx="158" cy="340" r="3.5"/><circle cx="158" cy="368" r="3.5"/></g>')
        ..write('<path d="M98 300 L128 300 L128 306 L98 306 Z" fill="${shadeHex(o.primary, -0.15)}"/>')
        ..write('<path d="M106 296 L106 310 M114 294 L114 310" stroke="${o.trim}" stroke-width="2.5" stroke-linecap="round"/>');
    case 'kimono':
      // wrapped collar (left over right), wide obi with a cord
      b
        ..write('<path d="M126 222 L150 262 L174 222 L180 230 L150 280 L120 230 Z" fill="${o.secondary}" stroke="${shadeHex(o.secondary, -0.3)}" stroke-width="1.5"/>')
        ..write('<path d="M120 230 L150 280 L196 236 L200 252 L150 300 L108 248 Z" fill="${o.primary}" stroke="$dark" stroke-width="1.5"/>')
        ..write('<path d="M126 222 L150 262 M174 222 L150 262" stroke="#F8F1E7" stroke-width="3" opacity="0.9"/>')
        ..write('<path d="M98 300 L202 300 L204 346 L96 346 Z" fill="${o.secondary}" stroke="${shadeHex(o.secondary, -0.35)}" stroke-width="2"/>')
        ..write('<path d="M98 322 L202 322" stroke="${o.trim}" stroke-width="4"/>')
        ..write('<circle cx="150" cy="322" r="6" fill="${o.trim}" stroke="$dark" stroke-width="1.2"/>')
        ..write('<path d="M150 346 L150 400" stroke="$dark" stroke-width="2" opacity="0.6"/>')
        ..write('<g fill="${o.secondary}" opacity="0.55"><circle cx="116" cy="372" r="5"/><circle cx="182" cy="380" r="4"/>'
            '<circle cx="128" cy="388" r="3"/></g>');
  }
}

void _face(StringBuffer b, Char c, String expr) {
  final l = c.look;
  final m = l.male;
  const y = 140.0;
  const lx = 128.0;
  const rx = 172.0;
  final eh = m ? 7.0 : 9.0; // half height of the eye opening
  final brow = shadeHex(l.hair, -0.4);
  final browW = m ? 4.0 : 2.6;

  void eye(double x, String grad, {double open = 1, double iris = 1, bool outerLeft = true}) {
    final h = eh * open;
    final ir = (m ? 6.5 : 7.5) * iris;
    final id = 'e${x.round()}';
    b
      ..write('<clipPath id="$id"><path d="M${x - 12} $y C${x - 8} ${y - h - 2} ${x + 8} ${y - h - 2} ${x + 12} $y '
          'C${x + 8} ${y + h} ${x - 8} ${y + h} ${x - 12} $y Z"/></clipPath>')
      ..write('<path d="M${x - 12} $y C${x - 8} ${y - h - 2} ${x + 8} ${y - h - 2} ${x + 12} $y '
          'C${x + 8} ${y + h} ${x - 8} ${y + h} ${x - 12} $y Z" fill="#FFFFFF"/>')
      ..write('<g clip-path="url(#$id)">'
          '<ellipse cx="$x" cy="${y + 1}" rx="$ir" ry="${ir * 1.2}" fill="url(#$grad)"/>'
          '<ellipse cx="$x" cy="${y + 2}" rx="${ir * 0.45}" ry="${ir * 0.62}" fill="${shadeHex(_ink, 0.05)}"/>'
          '<circle cx="${x - ir * 0.35}" cy="${y - ir * 0.45}" r="${ir * 0.34}" fill="#FFFFFF"/>'
          '<circle cx="${x + ir * 0.4}" cy="${y + ir * 0.5}" r="${ir * 0.16}" fill="#FFFFFF" opacity="0.85"/>'
          '<path d="M${x - 14} ${y - h} L${x + 14} ${y - h} L${x + 14} ${y - h + 4} L${x - 14} ${y - h + 4} Z" fill="#000000" opacity="0.12"/>'
          '</g>');
    // upper lash line with a flick at the outer corner
    final outer = outerLeft ? x - 13 : x + 13;
    final flick = outerLeft ? x - 17 : x + 17;
    b
      ..write('<path d="M${x - 13} ${y - 1} C${x - 8} ${y - h - 4} ${x + 8} ${y - h - 4} ${x + 13} ${y - 1}" '
          'fill="none" stroke="$_ink" stroke-width="${m ? 2.8 : 3.4}" stroke-linecap="round"/>')
      ..write(m ? '' : '<path d="M$outer ${y - 2} L$flick ${y - 6}" stroke="$_ink" stroke-width="2.4" stroke-linecap="round"/>')
      ..write('<path d="M${x - 8} ${y + h + 0.5} Q$x ${y + h + 2.5} ${x + 8} ${y + h + 0.5}" fill="none" '
          'stroke="$_ink" stroke-width="1.2" opacity="0.45"/>');
  }

  void closedEye(double x) => b.write('<path d="M${x - 12} ${y + 2} Q$x ${y - 9} ${x + 12} ${y + 2}" fill="none" '
      'stroke="$_ink" stroke-width="3.2" stroke-linecap="round"/>');

  void brows(double inner, double outer) => b.write('<path d="M${lx - 13} ${y - 20 + outer} Q$lx ${y - 25 + (inner + outer) / 2} ${lx + 11} ${y - 20 + inner} '
      'M${rx - 11} ${y - 20 + inner} Q$rx ${y - 25 + (inner + outer) / 2} ${rx + 13} ${y - 20 + outer}" '
      'fill="none" stroke="$brow" stroke-width="$browW" stroke-linecap="round"/>');

  void blush([double o = 0.38]) => b.write('<g fill="#F49AAE" opacity="$o">'
      '<ellipse cx="118" cy="162" rx="11" ry="4.5"/><ellipse cx="182" cy="162" rx="11" ry="4.5"/></g>');

  void mouth(String d, {bool fill = false}) => b.write(fill
      ? '<path d="$d" fill="#B83A50" stroke="$_ink" stroke-width="1.6" stroke-linejoin="round"/>'
      : '<path d="$d" fill="none" stroke="$_ink" stroke-width="2.2" stroke-linecap="round"/>');

  // nose
  b.write('<path d="M151 156 L148 163 L152 163" fill="none" stroke="$_skinShade" stroke-width="2" stroke-linecap="round"/>');

  switch (expr) {
    case 'happy':
      brows(-2, 0);
      closedEye(lx);
      closedEye(rx);
      blush(0.55);
      mouth('M139 172 Q150 188 161 172 Z', fill: true);
      b.write('<path d="M144 179 Q150 184 156 179 Q150 176 144 179 Z" fill="#F29BAA"/>');
    case 'proud':
      brows(-3, 1);
      eye(lx, 'irisL', open: 0.62, outerLeft: true);
      eye(rx, 'irisR', open: 0.62, outerLeft: false);
      if (!m) blush(0.3);
      mouth('M141 175 Q153 180 161 169');
      b.write('<path d="M222 110 l3 8 l8 3 l-8 3 l-3 8 l-3 -8 l-8 -3 l8 -3 z" fill="${c.accent}"/>');
    case 'worried':
      brows(-7, 2);
      eye(lx, 'irisL', outerLeft: true);
      eye(rx, 'irisR', outerLeft: false);
      if (!m) blush(0.3);
      mouth('M142 177 Q146 173 150 177 Q154 181 158 177');
      b.write('<path d="M206 108 C198 120 200 130 207 130 C214 130 216 120 206 108 Z" fill="#93C5FD" stroke="#3B82F6" stroke-width="1"/>');
    case 'angry':
      brows(6, -3);
      eye(lx, 'irisL', open: 0.7, outerLeft: true);
      eye(rx, 'irisR', open: 0.7, outerLeft: false);
      mouth('M141 179 Q150 172 159 179');
      b.write('<path d="M212 88 q6 -2 6 -8 M222 84 q-2 6 4 8 M216 100 q-6 0 -8 6 M226 96 q0 6 6 8" fill="none" '
          'stroke="#E11D48" stroke-width="3.5" stroke-linecap="round"/>');
    case 'shocked':
      brows(-9, -6);
      eye(lx, 'irisL', open: 1.25, iris: 0.72, outerLeft: true);
      eye(rx, 'irisR', open: 1.25, iris: 0.72, outerLeft: false);
      b.write('<ellipse cx="150" cy="178" rx="6" ry="8" fill="#8E2A3A" stroke="$_ink" stroke-width="1.6"/>');
      b.write('<g stroke="${shadeHex(c.theme, -0.3)}" stroke-width="3" stroke-linecap="round">'
          '<path d="M76 78 L88 90"/><path d="M68 100 L84 104"/><path d="M224 78 L212 90"/><path d="M232 100 L216 104"/></g>');
    default: // neutral
      brows(0, 0);
      eye(lx, 'irisL', outerLeft: true);
      eye(rx, 'irisR', outerLeft: false);
      if (!m) blush(0.25);
      mouth('M143 175 Q150 179 157 175');
  }
}

void _accessories(StringBuffer b, Char c) {
  final o = c.look.outfit;
  for (final a in o.accessories) {
    switch (a) {
      case 'halo':
        final h = o.haloColor ?? c.accent;
        b
          ..write('<ellipse cx="150" cy="38" rx="46" ry="11" fill="none" stroke="$h" stroke-width="8" opacity="0.25"/>')
          ..write('<ellipse cx="150" cy="38" rx="46" ry="11" fill="none" stroke="$h" stroke-width="3.5"/>')
          ..write('<g fill="$h"><circle cx="104" cy="38" r="3"/><circle cx="196" cy="38" r="3"/><circle cx="150" cy="27" r="3"/></g>');
      case 'headphones':
        b
          ..write('<path d="M112 226 Q150 254 188 226" fill="none" stroke="#1F2937" stroke-width="7" stroke-linecap="round"/>')
          ..write('<circle cx="112" cy="222" r="13" fill="#1F2937" stroke="${o.trim}" stroke-width="3"/>')
          ..write('<circle cx="188" cy="222" r="13" fill="#1F2937" stroke="${o.trim}" stroke-width="3"/>');
      case 'earrings':
        b
          ..write('<circle cx="108" cy="166" r="3.5" fill="${o.trim}"/><path d="M108 170 L104 182 L112 182 Z" fill="${o.trim}"/>')
          ..write('<circle cx="192" cy="166" r="3.5" fill="${o.trim}"/><path d="M192 170 L188 182 L196 182 Z" fill="${o.trim}"/>');
      case 'choker':
        b
          ..write('<path d="M136 204 Q150 212 164 204 L164 210 Q150 218 136 210 Z" fill="#111827"/>')
          ..write('<circle cx="150" cy="216" r="3.5" fill="${o.trim}"/>');
      case 'fur':
        b.write('<g fill="#F3E8D2" stroke="#D6C6A5" stroke-width="1.5">');
        for (var i = 0; i < 9; i++) {
          final t = i / 8;
          final x = 98 + t * 104;
          final yy = 236 + (t - 0.5).abs() * 40;
          b.write('<circle cx="${x.toStringAsFixed(1)}" cy="${yy.toStringAsFixed(1)}" r="11"/>');
        }
        b.write('</g>');
      case 'hairclip':
        b.write('<path d="M184 92 l4 -8 l4 8 l8 4 l-8 4 l-4 8 l-4 -8 l-8 -4 z" fill="${o.trim}" stroke="$_ink" stroke-width="1.2"/>');
      case 'fox_ears':
        final hair = c.look.hair;
        final edge = shadeHex(hair, -0.45);
        b
          ..write('<path d="M106 82 L104 26 L144 62 Z M194 82 L196 26 L156 62 Z" fill="$hair" stroke="$edge" stroke-width="2" stroke-linejoin="round"/>')
          ..write('<path d="M112 72 L110 40 L134 62 Z M188 72 L190 40 L166 62 Z" fill="${shadeHex(c.accent, 0.2)}" opacity="0.85"/>')
          ..write('<path d="M104 26 L108 40 L114 36 Z M196 26 L192 40 L186 36 Z" fill="#FFFFFF" opacity="0.7"/>');
      case 'glasses':
        b
          // Lens tint and frames as separate elements: flutter_svg applies a
          // group's fill-opacity to its strokes too, washing the frames out.
          ..write('<rect x="110" y="128" width="36" height="24" rx="5" fill="#FFFFFF" opacity="0.08"/>'
              '<rect x="154" y="128" width="36" height="24" rx="5" fill="#FFFFFF" opacity="0.08"/>')
          ..write('<rect x="110" y="128" width="36" height="24" rx="5" fill="none" stroke="#2A2A33" stroke-width="2.4"/>'
              '<rect x="154" y="128" width="36" height="24" rx="5" fill="none" stroke="#2A2A33" stroke-width="2.4"/>')
          ..write('<path d="M146 136 Q150 132 154 136 M110 134 L102 132 M190 134 L198 132" fill="none" stroke="#2A2A33" stroke-width="2.2"/>')
          ..write('<path d="M116 132 L124 132 M160 132 L168 132" stroke="#FFFFFF" stroke-width="1.6" opacity="0.6"/>');
      case 'id_badge':
        b
          ..write('<path d="M187 282 L187 292" stroke="#64748B" stroke-width="2"/>')
          ..write('<rect x="175" y="290" width="24" height="32" rx="3" fill="#F8FAFC" stroke="${o.trim}" stroke-width="2"/>')
          ..write('<rect x="175" y="290" width="24" height="7" rx="2" fill="${o.trim}"/>')
          ..write('<rect x="179" y="301" width="9" height="11" rx="1.5" fill="#CBD5E1"/>')
          ..write('<path d="M191 303 L196 303 M191 308 L196 308 M179 316 L195 316" stroke="#94A3B8" stroke-width="1.5"/>');
      case 'tiara':
        b
          ..write('<path d="M116 70 L126 52 L136 64 L150 40 L164 64 L174 52 L184 70 Q150 62 116 70 Z" '
              'fill="${o.trim}" stroke="${shadeHex(o.trim, -0.4)}" stroke-width="1.5" stroke-linejoin="round"/>')
          ..write('<circle cx="150" cy="54" r="5" fill="${c.theme}" stroke="#FFFFFF" stroke-width="1.2"/>')
          ..write('<g fill="${c.accent}"><circle cx="126" cy="60" r="2.5"/><circle cx="174" cy="60" r="2.5"/></g>');
    }
  }
}
