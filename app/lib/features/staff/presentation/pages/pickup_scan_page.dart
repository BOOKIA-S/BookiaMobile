import 'dart:async';

import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation_status.dart';
import 'package:bookia_mobile/features/staff/domain/entities/pickup_lookup.dart';
import 'package:bookia_mobile/features/staff/presentation/controllers/store_panel_controller.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/pickup_summary_dialog.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/qr_camera_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Scanner of the pickup QR: reads the reservation of the reader, shows what
/// is being handed over and marks it as `entregada` once the staff confirms.
class PickupScanPage extends ConsumerStatefulWidget {
  const PickupScanPage({super.key});

  @override
  ConsumerState<PickupScanPage> createState() => _PickupScanPageState();
}

class _PickupScanPageState extends ConsumerState<PickupScanPage> {
  static const _hint = 'Apunta al código QR de la reserva';

  bool _busy = false;
  String _message = _hint;

  void _show(String message) {
    if (mounted) setState(() => _message = message);
  }

  String _unavailable(ReservationStatus status) => switch (status) {
    Delivered() => 'Esta reserva ya fue entregada.',
    Cancelled() => 'Esta reserva está cancelada.',
    Expired() => 'Esta reserva ya venció.',
    _ => 'Esta reserva no se puede entregar.',
  };

  Future<void> _onCode(String code) async {
    final panel = ref.read(storePanelProvider).value;
    if (_busy || panel == null) return;
    _busy = true;
    try {
      switch (panel.lookupPickup(code)) {
        case PickupNotFound():
          _show('Este código no es de una reserva de tu tienda.');
        case PickupUnavailable(:final reservation):
          _show(_unavailable(reservation.status));
        case PickupReady(:final reservation):
          if (await askPickup(context, reservation) ?? false) {
            await _deliver(reservation);
          } else {
            _show(_hint);
          }
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _deliver(Reservation reservation) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(storePanelProvider.notifier).deliver(reservation.id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Reserva entregada.')),
      );
      if (mounted) context.pop();
    } on Failure catch (failure) {
      _show(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPanel = ref.watch(storePanelProvider).hasValue;
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear QR de entrega')),
      body: hasPanel
          ? Column(
              children: [
                Expanded(
                  child: ref.watch(qrCameraViewProvider)(
                    (code) => unawaited(_onCode(code)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(_message, textAlign: TextAlign.center),
                ),
              ],
            )
          : const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  'Abre primero el panel de tienda para escanear.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
    );
  }
}
