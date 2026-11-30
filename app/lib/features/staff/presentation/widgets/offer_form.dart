import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/staff/presentation/controllers/store_panel_controller.dart';
import 'package:bookia_mobile/features/staff/presentation/offer_input.dart';
import 'package:bookia_mobile/features/staff/presentation/widgets/stock_stepper.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Screen 17 form: price and stock of [offer]. [reserved] is the number of
/// copies held by reservations that are still pending or confirmed.
class OfferForm extends ConsumerStatefulWidget {
  const OfferForm({required this.offer, required this.reserved, super.key});

  final StoreOffer offer;
  final int reserved;

  @override
  ConsumerState<OfferForm> createState() => _OfferFormState();
}

class _OfferFormState extends ConsumerState<OfferForm> {
  final _formKey = GlobalKey<FormState>();
  late final _price = TextEditingController(
    text: widget.offer.price.toStringAsFixed(2),
  );
  late final _stock = TextEditingController(text: '${widget.offer.stock}');
  bool _saving = false;

  @override
  void dispose() {
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(storePanelProvider.notifier)
          .updateOffer(
            widget.offer,
            price: parsePrice(_price.text)!,
            stock: parseStock(_stock.text)!,
          );
      messenger.showSnackBar(
        const SnackBar(content: Text('Oferta actualizada.')),
      );
      if (mounted) context.pop();
    } on Failure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reserved = widget.reserved;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(widget.offer.title, style: text.headlineSmall),
          Text(widget.offer.author),
          const SizedBox(height: AppSpacing.xl),
          TextFormField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Precio (MXN)',
              prefixText: r'$ ',
            ),
            validator: (value) => parsePrice(value ?? '') == null
                ? 'Escribe un precio de 0 o más.'
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          StockStepper(controller: _stock),
          if (reserved > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              reserved == 1
                  ? '1 apartada en reservas'
                  : '$reserved apartadas en reservas',
              style: text.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}
