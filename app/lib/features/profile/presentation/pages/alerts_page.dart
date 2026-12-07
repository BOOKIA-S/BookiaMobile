import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/alerts/stock_alert.dart';
import 'package:bookia_mobile/core/alerts/stock_alerts_controller.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/core/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Screen 15 → Alertas: the sold-out books the reader is waiting for. Each
/// one goes away by itself when a store has copies again.
class AlertsPage extends ConsumerWidget {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      body: switch (session) {
        GuestSession() => _Message(
          text: 'Inicia sesión para ver tus alertas.',
          action: TextButton(
            onPressed: () => context.go(AppRoutes.signIn()),
            child: const Text('Iniciar sesión'),
          ),
        ),
        SignedInSession(role: final role) when role != 'reader' =>
          const _Message(text: 'Solo las cuentas de lector reciben avisos.'),
        _ => const _AlertsList(),
      },
    );
  }
}

class _AlertsList extends ConsumerWidget {
  const _AlertsList();

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    StockAlert alert,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(stockAlertsProvider.notifier).remove(alert.bookId);
      messenger.showSnackBar(
        SnackBar(content: Text('Quitamos el aviso de ${alert.title}.')),
      );
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(stockAlertsProvider);
    return state.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _Message(
        text: error is Failure
            ? error.message
            : 'No pudimos cargar tus alertas.',
        action: TextButton(
          onPressed: () => ref.invalidate(stockAlertsProvider),
          child: const Text('Reintentar'),
        ),
      ),
      data: (alerts) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(stockAlertsProvider);
          await ref.read(stockAlertsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Te mandamos una notificación cuando una librería vuelva a '
              'tener el libro, y el aviso se quita solo.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            if (alerts.isEmpty) ...[
              EmptyState(
                icon: Icons.notifications_none,
                title: 'Sin avisos pendientes',
                message:
                    'No esperas ningún libro. En la ficha de un libro agotado '
                    'toca "Avísame cuando llegue".',
                action: OutlinedButton(
                  onPressed: () => context.go(AppRoutes.search),
                  child: const Text('Buscar libros'),
                ),
              ),
            ],
            for (final alert in alerts)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: Text(
                    alert.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      alert.author,
                      ?alert.genre,
                    ].where((s) => s.isNotEmpty).join(' · '),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Quitar aviso',
                    onPressed: () => _remove(context, ref, alert),
                  ),
                  onTap: () => context.push<void>(AppRoutes.book(alert.bookId)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    ),
  );
}
