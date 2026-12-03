import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/widgets/brand.dart';
import 'package:flutter/material.dart';

/// Logo and promise above the sign-in card.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        const BookiaLogo(size: 72),
        const SizedBox(height: AppSpacing.md),
        const BookiaWordmark(onDark: false, size: 30),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Encuentra qué librería de Huauchinango tiene tu libro.',
          style: text.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// "Iniciar sesión | Crear cuenta" tabs at the top of the card, as on the
/// web's login page.
class AuthModeTabs extends StatelessWidget {
  const AuthModeTabs({
    required this.register,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final bool register;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool value) {
      final selected = register == value;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: InkWell(
            onTap: enabled && !selected ? () => onChanged(value) : null,
            child: Container(
              height: AppSpacing.minTouchTarget,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: selected ? AppColors.primary : AppColors.rule,
                    width: selected ? 2 : 1,
                  ),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [tab('Iniciar sesión', false), tab('Crear cuenta', true)],
    );
  }
}
