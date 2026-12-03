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
/// When the camera fails, the short code (`BK-1A2B`) can be typed instead.
class PickupScanPage extends ConsumerStatefulWidget {
  const PickupScanPage({super.key});

  @override
  ConsumerState<PickupScanPage> createState() => _PickupScanPageState();
}

class _PickupScanPageState extends ConsumerState<PickupScanPage> {
  static const _hint = 'Apunta al código QR de la reserva';

  final _code = TextEditingController();
  bool _busy = false;
  String _message = _hint;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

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
    var panel = ref.read(storePanelProvider).value;
    if (_busy || panel == null || code.trim().isEmpty) return;
    _busy = true;
    try {
      var found = panel.lookupPickup(code);
      // A reservation made after the panel was opened is not in the list
      // yet: reload once before saying the code is unknown.
      if (found is PickupNotFound) {
        _show('Buscando la reserva…');
        try {
          panel = await ref.refresh(storePanelProvider.future);
          found = panel.lookupPickup(code);
        } on Failure catch (failure) {
          _show(failure.message);
          return;
        }
      }
      if (!mounted) return;
      switch (found) {
        case PickupNotFound():
          _show('Este código no es de una reserva de tu tienda.');
        case PickupAmbiguous():
          _show('Hay más de una reserva con ese código. Escanea el QR.');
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
                  child: Column(
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(_message, textAlign: TextAlign.center),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: _code,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'O escribe el código (ej. BK-1A2B)',
                          suffixIcon: IconButton(
                            tooltip: 'Buscar código',
                            icon: const Icon(Icons.search),
                            onPressed: () => unawaited(_onCode(_code.text)),
                          ),
                        ),
                        onSubmitted: (code) => unawaited(_onCode(code)),
                      ),
                    ],
                  ),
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
