import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/presentation/formatters.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/reservation_people.dart';
import 'package:flutter/material.dart';

/// A reservation waiting for the staff, with Confirmar and Rechazar. Both
/// buttons are off while one of the actions is running.
class PendingReservationTile extends StatefulWidget {
  const PendingReservationTile({
    required this.reservation,
    required this.onConfirm,
    required this.onReject,
    this.showStore = false,
    super.key,
  });

  final Reservation reservation;
  final Future<void> Function() onConfirm;
  final Future<void> Function() onReject;

  /// The admin sees every store, so each card says which one it is.
  final bool showStore;

  @override
  State<PendingReservationTile> createState() => _PendingReservationTileState();
}

class _PendingReservationTileState extends State<PendingReservationTile> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reservation;
    final text = Theme.of(context).textTheme;
    final people = reservationPeople(r, showStore: widget.showStore);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.book?.title ?? 'Libro', style: text.titleMedium),
            if (people.isNotEmpty) Text(people, style: text.bodyMedium),
            const SizedBox(height: AppSpacing.xs),
            Text('${r.shortCode} · vence ${formatDateTime(r.expiresAt)}'),
            Text(
              '${r.quantity} × ${mxn.format(r.price)} = ${mxn.format(r.total)}',
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _run(widget.onReject),
                    child: const Text('Rechazar'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : () => _run(widget.onConfirm),
                    child: const Text('Confirmar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
