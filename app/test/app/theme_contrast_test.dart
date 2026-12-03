import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_typography.dart';
import 'package:bookia_mobile/core/utils/copies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG 2.x contrast ratio between two opaque colors.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('WCAG AA contrast of the palette', () {
    // Surfaces text sits on; `border` is only ever a line.
    const lightSurfaces = {
      'background': AppColors.background,
      'surface': AppColors.surface,
      'surfaceTint': AppColors.surfaceTint,
      'sand': AppColors.sand,
    };
    const textColors = {
      'textPrimary': AppColors.textPrimary,
      'textSecondary': AppColors.textSecondary,
      'textMuted': AppColors.textMuted,
      'primary': AppColors.primary,
      'success': AppColors.success,
      'error': AppColors.error,
    };

    for (final text in textColors.entries) {
      for (final surface in lightSurfaces.entries) {
        test('${text.key} on ${surface.key} reaches 4.5:1', () {
          expect(
            contrast(text.value, surface.value),
            greaterThanOrEqualTo(4.5),
          );
        });
      }
    }

    test('availability badges read on their own background', () {
      final badges = {
        'success': (AppColors.success, AppColors.successContainer),
        'warning': (AppColors.warning, AppColors.warningContainer),
        'sold out': (AppColors.textSecondary, AppColors.sand),
        'error': (AppColors.error, AppColors.errorContainer),
      };
      for (final MapEntry(key: name, value: (fg, bg)) in badges.entries) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
      }
    });

    test('the carousel text reads on espresso', () {
      for (final fg in [Colors.white, AppColors.gold, AppColors.sand]) {
        expect(contrast(fg, AppColors.espresso), greaterThanOrEqualTo(4.5));
      }
      expect(
        contrast(AppColors.primaryDark, AppColors.background),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('the old greys failed, which is why they changed', () {
      const oldSecondary = Color(0xFF78716C);
      const oldMuted = Color(0xFFA8A29E);
      expect(contrast(oldSecondary, AppColors.sand), lessThan(4.5));
      expect(contrast(oldMuted, AppColors.surface), lessThan(4.5));
    });
  });

  test('body text is never smaller than 13 px', () {
    final theme = AppTypography.textTheme();
    for (final style in [theme.bodyLarge, theme.bodyMedium, theme.bodySmall]) {
      expect(style!.fontSize, greaterThanOrEqualTo(13));
    }
    expect(theme.labelSmall!.fontSize, greaterThanOrEqualTo(12));
  });

  group('stock wording, as format.js of the web', () {
    test('copies, stores and the last copies', () {
      expect(formatCopies(1), '1 ejemplar');
      expect(formatCopies(3), '3 ejemplares');
      expect(formatStores(1), '1 librería');
      expect(formatStores(2), '2 librerías');
      expect(lastCopiesLabel(1), 'Último ejemplar');
      expect(lastCopiesLabel(2), 'Últimos 2');
    });
  });
}
