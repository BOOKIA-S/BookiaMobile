import 'package:bookia_mobile/core/config/contact.dart';
import 'package:bookia_mobile/core/utils/external_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Escríbenos" row: opens the mail app with the BOOKIA address, and if
/// the phone has none, copies the address and says so.
class ContactTile extends ConsumerWidget {
  const ContactTile({super.key});

  Future<void> _write(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await ref
        .read(externalLauncherProvider)
        .open(BookiaContact.mailto(subject: 'Contacto desde la app BOOKIA'));
    if (opened) return;
    await Clipboard.setData(const ClipboardData(text: BookiaContact.email));
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'No encontramos una app de correo. Copiamos '
          '${BookiaContact.email}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.mail_outline),
    title: const Text('Escríbenos'),
    subtitle: const Text(BookiaContact.email),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => _write(context, ref),
  );
}
