import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/features/home/domain/usecases/ready_notice.dart';
import 'package:bookia_mobile/features/reservations/presentation/controllers/my_reservations_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// One line about the reader's reservations at the top of Inicio: the next
/// one ready to pick up, or how many still wait for the store. Nothing for
/// guests, staff, readers without reservations or while it loads.
class ReadyNoticeBanner extends ConsumerWidget {
  const ReadyNoticeBanner({this.now, super.key});

  /// The clock, for tests; the real time when null.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    if (session is! SignedInSession || session.role != 'reader') {
      return const SizedBox.shrink();
    }
    final items = ref.watch(myReservationsProvider).value;
    final notice = items == null
        ? null
        : readyNotice(items, (now ?? DateTime.now)());
    if (notice == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Material(
        color: AppColors.successContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.go(AppRoutes.reservations),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(
                  notice.ready
                      ? Icons.check_circle_outline
                      : Icons.hourglass_top,
                  color: AppColors.success,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(notice.text)),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
