import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/staff/presentation/controllers/store_panel_controller.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/offer_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Screen 17 Editar oferta: price and stock of one offer of the store.
/// The offer comes from the panel already loaded on screen 16.
class EditOfferPage extends ConsumerWidget {
  const EditOfferPage({required this.offerId, super.key});

  final String offerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(storePanelProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Editar oferta')),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            _Message(e is Failure ? e.message : 'No pudimos cargar la oferta.'),
        data: (panel) {
          final offer = panel.offerById(offerId);
          return offer == null
              ? const _Message('Esta oferta ya no está disponible.')
              : OfferForm(
                  offer: offer,
                  reserved: panel.reservedCopies(offerId),
                );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
