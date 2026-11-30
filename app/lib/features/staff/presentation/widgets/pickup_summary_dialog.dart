import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/features/reservations/domain/entities/reservation.dart';
import 'package:bookia_mobile/features/reservations/presentation/formatters.dart';
import 'package:flutter/material.dart';

/// Shows the reservation read from the QR and asks to hand it over.
/// Resolves to true only when the staff confirms.
Future<bool?> askPickup(BuildContext context, Reservation reservation) =>
    showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Entregar reserva'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              reservation.book?.title ?? 'Libro',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(reservation.shortCode),
            Text(
              '${reservation.quantity} × ${mxn.format(reservation.price)} '
              '= ${mxn.format(reservation.total)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Marcar entregada'),
          ),
        ],
      ),
    );
