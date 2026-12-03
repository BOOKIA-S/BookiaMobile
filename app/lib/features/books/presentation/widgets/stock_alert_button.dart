import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/core/alerts/stock_alert.dart';
import 'package:bookia_mobile/core/alerts/stock_alerts_controller.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/features/books/domain/entities/book.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// "Avísame cuando llegue" of a sold-out book on screen 07: the API sends
/// a push when any store has copies again. Visitors are invited to sign
/// in, staff are told that only readers get alerts.
class StockAlertButton extends ConsumerWidget {
  const StockAlertButton({required this.book, super.key});

  final Book book;

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final session = ref.read(currentSessionProvider);
    if (session is! SignedInSession) {
      context.go(AppRoutes.signIn(next: AppRoutes.book(book.id)));
      return;
    }
    if (session.role != 'reader') {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Solo las cuentas de lector reciben avisos.'),
        ),
      );
      return;
    }
    final alerts = ref.read(stockAlertsProvider.notifier);
    final waiting = alerts.has(book.id);
    try {
      if (waiting) {
        await alerts.remove(book.id);
      } else {
        await alerts.add(
          StockAlert(
            bookId: book.id,
            title: book.title,
            author: book.author,
            genre: book.genre,
            createdAt: DateTime.now(),
          ),
        );
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            waiting
                ? 'Quitamos el aviso de este libro.'
                : 'Listo: te avisaremos cuando llegue.',
          ),
        ),
      );
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting =
        ref.watch(stockAlertsProvider).value?.any((a) => a.bookId == book.id) ??
        false;
    void onPressed() => _toggle(context, ref);
    if (!waiting) {
      return FilledButton.icon(
        icon: const Icon(Icons.notifications_active_outlined),
        label: const Text('Avísame cuando llegue'),
        onPressed: onPressed,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.notifications_active),
            SizedBox(width: 8),
            Expanded(
              child: Text('Te avisaremos en cuanto una librería lo tenga.'),
            ),
          ],
        ),
        TextButton(onPressed: onPressed, child: const Text('Quitar aviso')),
      ],
    );
  }
}
