import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/presentation/formatters.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/reservation_people.dart';
import 'package:flutter/material.dart';

/// A confirmed reservation waiting at the counter, with Entregar and
/// Cancelar (same actions as the web desk). Both are off while one runs.
class ReadyReservationTile extends StatefulWidget {
  const ReadyReservationTile({
    required this.reservation,
    required this.onDeliver,
    required this.onCancel,
    this.showStore = false,
    super.key,
  });

  final Reservation reservation;
  final Future<void> Function() onDeliver;
  final Future<void> Function() onCancel;

  /// The admin sees every store, so each card says which one it is.
  final bool showStore;

  @override
  State<ReadyReservationTile> createState() => _ReadyReservationTileState();
}

class _ReadyReservationTileState extends State<ReadyReservationTile> {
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
                    onPressed: _busy ? null : () => _run(widget.onCancel),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : () => _run(widget.onDeliver),
                    icon: const Icon(Icons.check),
                    label: const Text('Entregar'),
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
