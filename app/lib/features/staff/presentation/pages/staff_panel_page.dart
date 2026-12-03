import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:bookia_mobile/features/staff/domain/entities/store_panel.dart';
import 'package:bookia_mobile/features/staff/presentation/controllers/store_panel_controller.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/catalog_section.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/panel_indicators.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/pending_reservation_tile.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/ready_reservation_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Screen 16 Panel de tienda: indicators, the reservations to confirm and
/// the confirmed ones waiting at the counter to be handed over.
class StaffPanelPage extends ConsumerWidget {
  const StaffPanelPage({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(storePanelProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de tienda'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => e is PasswordChangeRequiredFailure
            ? _Message(
                'Antes de usar el panel debes cambiar tu contraseña.',
                action: TextButton(
                  onPressed: () => context.go(AppRoutes.profile),
                  child: const Text('Ir a Perfil'),
                ),
              )
            : _Message(
                e is Failure ? e.message : 'No pudimos cargar el panel.',
                action: TextButton(
                  onPressed: () => ref.invalidate(storePanelProvider),
                  child: const Text('Reintentar'),
                ),
              ),
        data: (panel) => _PanelBody(panel: panel),
      ),
    );
  }
}

class _PanelBody extends ConsumerWidget {
  const _PanelBody({required this.panel});

  final StorePanel panel;

  /// Runs a confirm or reject and shows the reason when the API refuses.
  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on Failure catch (failure) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      }
    }
  }

  Future<bool> _ask(
    BuildContext context, {
    required String title,
    required String question,
    required String yes,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(
            'Los ejemplares volverán a estar disponibles. $question',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _cancel(
    BuildContext context,
    Future<void> Function() action, {
    required bool confirmed,
  }) async {
    final asked = await _ask(
      context,
      title: confirmed ? 'Cancelar reserva' : 'Rechazar reserva',
      question: confirmed
          ? '¿Quieres cancelar esta reserva?'
          : '¿Quieres rechazar esta reserva?',
      yes: confirmed ? 'Sí, cancelar' : 'Sí, rechazar',
    );
    if (asked && context.mounted) await _run(context, action);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final controller = ref.read(storePanelProvider.notifier);
    final pending = panel.pending;
    final ready = panel.readyToDeliver;
    final admin = panel.store == null;
    final name = panel.profile.displayName;
    return RefreshIndicator(
      onRefresh: () => ref.refresh(storePanelProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            panel.store?.name ??
                (panel.profile.isAdmin ? 'Administración' : 'Mi tienda'),
            style: text.headlineSmall,
          ),
          Text(name.isEmpty ? 'Hola' : 'Hola, $name'),
          if (admin)
            Text(
              'Ves las reservas de todas las librerías.',
              style: text.bodySmall,
            ),
          const SizedBox(height: AppSpacing.lg),
          PanelIndicators(panel: panel, now: DateTime.now()),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.staffPickup),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Escanear QR de entrega'),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Por confirmar (${pending.length})', style: text.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (pending.isEmpty)
            const Text('No hay reservas por confirmar.')
          else
            for (final r in pending)
              PendingReservationTile(
                key: ValueKey(r.id),
                reservation: r,
                showStore: admin,
                onConfirm: () => _run(context, () => controller.confirm(r.id)),
                onReject: () => _cancel(
                  context,
                  () => controller.reject(r.id),
                  confirmed: false,
                ),
              ),
          const SizedBox(height: AppSpacing.xl),
          Text('Por entregar (${ready.length})', style: text.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (ready.isEmpty)
            const Text('No hay apartados listos para entregar.')
          else
            for (final r in ready)
              ReadyReservationTile(
                key: ValueKey('ready-${r.id}'),
                reservation: r,
                showStore: admin,
                onDeliver: () => _run(context, () => controller.deliver(r.id)),
                onCancel: () => _cancel(
                  context,
                  () => controller.reject(r.id),
                  confirmed: true,
                ),
              ),
          if (panel.offers case final offers?) ...[
            const SizedBox(height: AppSpacing.xl),
            CatalogSection(offers: offers),
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.action});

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
