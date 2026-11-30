import 'package:bookia_mobile/features/staff/presentation/offer_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Stock field with a button to take one copy away and one to add it.
class StockStepper extends StatelessWidget {
  const StockStepper({required this.controller, super.key});

  final TextEditingController controller;

  void _add(int delta) {
    final next = (parseStock(controller.text) ?? 0) + delta;
    controller.text = '${next < 0 ? 0 : next}';
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.outlined(
        tooltip: 'Una menos',
        icon: const Icon(Icons.remove),
        onPressed: () => _add(-1),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            decoration: const InputDecoration(labelText: 'Existencias'),
            validator: (value) => parseStock(value ?? '') == null
                ? 'Escribe las existencias (0 o más).'
                : null,
          ),
        ),
      ),
      IconButton.outlined(
        tooltip: 'Una más',
        icon: const Icon(Icons.add),
        onPressed: () => _add(1),
      ),
    ],
  );
}
