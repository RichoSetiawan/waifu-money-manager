import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../bootstrap/providers.dart';
import '../domain/character_models.dart';

/// Character art for an expression. Shows the half-body sprite (3:4) or the
/// square chibi portrait depending on [style] (default: the user's
/// setting), falling back to whichever the pack provides, then to an
/// initials avatar. Supports SVG and raster (PNG/WebP/JPG) art, so user
/// packs can replace the bundled drawings with their own images.
class CharacterPortrait extends ConsumerWidget {
  const CharacterPortrait({
    super.key,
    required this.character,
    this.expression = Expressions.neutral,
    this.size = 96,
    this.radius = 20,
    this.style,
    this.backdrop = true,
    this.width,
    this.contain = false,
  });

  final LoadedCharacter character;
  final String expression;

  /// Height of the art. Sprites are 3:4, so their width is `size * 0.75`.
  final double size;
  final double radius;
  final ArtStyle? style;

  /// Draw the themed backdrop behind a sprite. Bundled sprites are
  /// transparent cut-outs; the full-screen scene draws its own backdrop.
  final bool backdrop;

  /// Overrides the width (default: 3:4 for sprites, square for chibi).
  final double? width;

  /// Show the whole image (letterboxed, anchored at the bottom) instead of
  /// filling the box. Used where user art of any aspect ratio must be seen
  /// in full: the full-screen scene and the gallery.
  final bool contain;

  /// Whether this character's art for [style] is a user-supplied raster
  /// image or animation (any aspect ratio), not a bundled 3:4 drawing.
  static bool isRaster(LoadedCharacter c, ArtStyle style, String expression) {
    final files = effectiveStyle(c, style) == ArtStyle.sprite ? c.spriteFiles : c.expressionFiles;
    final rel = files[expression] ?? files[Expressions.neutral];
    return rel != null && !rel.toLowerCase().endsWith('.svg');
  }

  /// Resolves the effective style for [character] (sprite only if the pack
  /// has sprites).
  static ArtStyle effectiveStyle(LoadedCharacter c, ArtStyle wanted) =>
      wanted == ArtStyle.sprite && c.spriteFiles.isNotEmpty
          ? ArtStyle.sprite
          : (c.expressionFiles.isNotEmpty || c.spriteFiles.isEmpty ? ArtStyle.chibi : ArtStyle.sprite);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wanted = style ?? (ref.watch(characterSettingsProvider).asData?.value.artStyle ?? ArtStyle.sprite);
    final effective = effectiveStyle(character, wanted);
    final files = effective == ArtStyle.sprite ? character.spriteFiles : character.expressionFiles;
    final width = this.width ?? (effective == ArtStyle.sprite ? size * 0.75 : size);
    final reader = ref.watch(packReadersProvider)[character.profile.packId];
    final rel = files[expression] ?? files[Expressions.neutral];

    Widget child = _Initials(character.profile, width);
    if (reader != null && rel != null) {
      try {
        final file = File(reader.resolve(rel));
        child = rel.toLowerCase().endsWith('.svg')
            ? SvgPicture.file(file, width: width, height: size, fit: BoxFit.cover, placeholderBuilder: (_) => child)
            : Image.file(file,
                width: width,
                height: size,
                // User art comes in any shape: show it whole where asked,
                // otherwise fill the box but keep the head in view.
                fit: contain ? BoxFit.contain : BoxFit.cover,
                alignment: contain ? Alignment.bottomCenter : Alignment.topCenter,
                gaplessPlayback: true,
                cacheHeight: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => _Initials(character.profile, width));
      } catch (_) {
        // invalid path → initials
      }
    }
    if (effective == ArtStyle.sprite && backdrop) {
      child = Stack(fit: StackFit.expand, children: [SpriteBackdrop(profile: character.profile), child]);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: size, child: child),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials(this.p, this.size);
  final CharacterProfile p;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initials = p.displayName.split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join();
    return Container(
      color: Color(p.themeColor),
      alignment: Alignment.center,
      child: Text(initials,
          style: TextStyle(color: Color(p.accentColor), fontSize: size * 0.36, fontWeight: FontWeight.w700)),
    );
  }
}

/// Themed backdrop behind a character: a vertical gradient of the theme
/// colour with a soft light and faint diagonal stripes.
class SpriteBackdrop extends StatelessWidget {
  const SpriteBackdrop({super.key, required this.profile, this.opacity = 1});
  final CharacterProfile profile;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final theme = Color(profile.themeColor);
    return CustomPaint(painter: _BackdropPainter(theme, Color(profile.accentColor), opacity));
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.theme, this.accent, this.opacity);
  final Color theme;
  final Color accent;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    Color a(Color c) => c.withValues(alpha: c.a * opacity);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.65, 1],
          colors: [
            a(Color.lerp(theme, Colors.white, 0.55)!),
            a(Color.lerp(theme, Colors.white, 0.15)!),
            a(Color.lerp(theme, Colors.black, 0.2)!),
          ],
        ).createShader(rect),
    );
    final light = Offset(size.width / 2, size.height * 0.375);
    final r = size.shortestSide * 0.45;
    canvas.drawCircle(
      light,
      r,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.white.withValues(alpha: 0.3 * opacity),
          Colors.white.withValues(alpha: 0.12 * opacity),
          Colors.white.withValues(alpha: 0),
        ], stops: const [0, 0.8, 1]).createShader(Rect.fromCircle(center: light, radius: r)),
    );
    final stripe = Paint()
      ..color = Colors.white.withValues(alpha: 0.06 * opacity)
      ..strokeWidth = size.shortestSide * 0.045;
    final h = size.height;
    for (final t in [0.3, 0.55]) {
      canvas.drawLine(Offset(-0.1 * h, t * h), Offset(t * h, -0.1 * h), stripe);
    }
    for (final t in [0.2, 0.45]) {
      canvas.drawLine(Offset(size.width - t * h, h * 1.1), Offset(size.width + 0.1 * h, h * (1 - t) ), stripe);
    }
    final sparkle = Paint()..color = accent.withValues(alpha: 0.6 * opacity);
    for (final (x, y, s) in [(0.14, 0.15, 1.0), (0.85, 0.24, 0.7), (0.9, 0.11, 0.4)]) {
      final c = Offset(size.width * x, size.height * y);
      final k = size.shortestSide * 0.03 * s;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - k)
          ..lineTo(c.dx + k * 0.3, c.dy - k * 0.3)
          ..lineTo(c.dx + k, c.dy)
          ..lineTo(c.dx + k * 0.3, c.dy + k * 0.3)
          ..lineTo(c.dx, c.dy + k)
          ..lineTo(c.dx - k * 0.3, c.dy + k * 0.3)
          ..lineTo(c.dx - k, c.dy)
          ..lineTo(c.dx - k * 0.3, c.dy - k * 0.3)
          ..close(),
        sparkle,
      );
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.theme != theme || old.accent != accent || old.opacity != opacity;
}
