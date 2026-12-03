import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/widgets/brand.dart';
import 'package:flutter/material.dart';

/// Empty or blank screen with the BOOKIA book: a kraft disc with the open
/// book of the logo and a small badge that tells what is missing.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.message,
    this.icon,
    this.action,
    super.key,
  });

  final String title;
  final String message;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BookIllustration(icon: icon),
              const SizedBox(height: AppSpacing.lg),
              Text(title, style: text.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: text.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The illustration of [EmptyState], also usable alone.
class BookIllustration extends StatelessWidget {
  const BookIllustration({this.icon, this.size = 120, super.key});

  final IconData? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final badge = size * 0.32;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceTint,
                border: Border.all(color: AppColors.rule, width: 2),
              ),
              child: const CustomPaint(
                painter: BookGlyphPainter(color: AppColors.gold),
              ),
            ),
            if (icon != null)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: badge,
                  height: badge,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 3),
                  ),
                  child: Icon(
                    icon,
                    size: badge * 0.5,
                    color: AppColors.background,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
