import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/features/stores/domain/usecases/open_status.dart';
import 'package:flutter/material.dart';

/// "Abierto hasta las 20:00" in green or "Cerrado · abre a las 9:00" in
/// grey, from the store hours. Draws nothing when the hours cannot be read.
class OpenStatusLine extends StatelessWidget {
  const OpenStatusLine({required this.schedule, this.now, super.key});

  final String? schedule;

  /// The clock, for tests; the real time when null.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final status = openStatus(schedule, (now ?? DateTime.now)());
    if (status == null) return const SizedBox.shrink();
    final color = status.open ? AppColors.success : AppColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            status.label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
