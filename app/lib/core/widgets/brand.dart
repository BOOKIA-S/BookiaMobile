import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// "BOOK" + "IA" in Literata, the same wordmark as the web header: the
/// second half in leather 300 on dark bars and in leather 600 on paper.
class BookiaWordmark extends StatelessWidget {
  const BookiaWordmark({this.onDark = true, this.size = 26, super.key});

  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: AppFonts.serif,
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: 1,
      color: onDark ? AppColors.background : AppColors.textPrimary,
    );
    return Semantics(
      label: 'BOOKIA',
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            text: 'BOOK',
            style: base,
            children: [
              TextSpan(
                text: 'IA',
                style: TextStyle(
                  color: onDark ? AppColors.gold : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The app icon: the open book of the BOOKIA logo on its leather gradient.
class BookiaLogo extends StatelessWidget {
  const BookiaLogo({this.size = 64, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.logoLight, AppColors.logoMid, AppColors.logoDark],
        ),
      ),
      child: const CustomPaint(painter: BookGlyphPainter()),
    );
  }
}

/// Draws the open book of the logo, centred and scaled to the canvas.
/// Shared by the logo tile and the empty-state illustrations.
class BookGlyphPainter extends CustomPainter {
  const BookGlyphPainter({this.color = AppColors.background});

  final Color color;

  /// The book outline on the 1024 grid of the logo file, shifted so the
  /// book (x 272-752, y 307-740) starts at the origin.
  static Path glyph(double unit) {
    Offset p(double x, double y) => Offset((x - 272) * unit, (y - 307) * unit);
    final path = Path();
    for (final side in [-1.0, 1.0]) {
      double x(double dx) => 512 + side * dx;
      final spine = p(512, 400);
      final top = p(x(92), 307);
      final control = p(x(8), 307);
      final corner = p(x(240), 307);
      final bottom = p(x(240), 667);
      final foot = p(x(72), 667);
      final footControl = p(x(4), 667);
      final tail = p(512, 740);
      path
        ..moveTo(spine.dx, spine.dy)
        ..quadraticBezierTo(control.dx, control.dy, top.dx, top.dy)
        ..lineTo(corner.dx, corner.dy)
        ..lineTo(bottom.dx, bottom.dy)
        ..lineTo(foot.dx, foot.dy)
        ..quadraticBezierTo(footControl.dx, footControl.dy, tail.dx, tail.dy);
    }
    final spine = p(512, 400);
    final tail = p(512, 740);
    return path
      ..moveTo(spine.dx, spine.dy)
      ..lineTo(tail.dx, tail.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // In the logo the book is 480 x 433 units of a 1024 tile.
    final unit = size.shortestSide / 1024;
    final offset = Offset(
      (size.width - 480 * unit) / 2,
      (size.height - 433 * unit) / 2,
    );
    canvas.drawPath(
      glyph(unit).shift(offset),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 46 * unit
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(BookGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Editorial section heading with the web's double rule underneath.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {this.trailing, super.key});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    const rule = Divider(height: 1, thickness: 1, color: AppColors.rule);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 8),
          rule,
          const SizedBox(height: 2),
          rule,
        ],
      ),
    );
  }
}
