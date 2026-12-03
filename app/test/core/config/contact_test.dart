import 'package:bookia_mobile/core/config/contact.dart';
import 'package:bookia_mobile/core/utils/external_launcher.dart';
import 'package:bookia_mobile/core/widgets/contact_tile.dart';
import 'package:bookia_mobile/features/profile/presentation/widgets/profile_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Launcher implements ExternalLauncher {
  _Launcher({required this.handled});

  final bool handled;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return handled;
  }
}

Future<void> _pump(WidgetTester tester, _Launcher launcher, Widget child) =>
    tester.pumpWidget(
      ProviderScope(
        overrides: [externalLauncherProvider.overrideWithValue(launcher)],
        child: MaterialApp(home: child),
      ),
    );

void main() {
  test('the contact address lives in one constant', () {
    expect(BookiaContact.email, 'contacto.bookia@gmail.com');
    expect(
      BookiaContact.mailto().toString(),
      'mailto:contacto.bookia@gmail.com',
    );
    final withSubject = BookiaContact.mailto(subject: 'Hola BOOKIA');
    expect(withSubject.scheme, 'mailto');
    expect(withSubject.path, BookiaContact.email);
    expect(withSubject.query, 'subject=Hola%20BOOKIA');
  });

  testWidgets('Escríbenos opens the mail app with the address', (tester) async {
    final launcher = _Launcher(handled: true);
    await _pump(tester, launcher, const Scaffold(body: ContactTile()));
    expect(find.text('Escríbenos'), findsOneWidget);
    expect(find.text(BookiaContact.email), findsOneWidget);
    await tester.tap(find.text('Escríbenos'));
    await tester.pumpAndSettle();
    expect(launcher.opened.single.path, BookiaContact.email);
    expect(launcher.opened.single.query, contains('subject='));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('without a mail app the address is copied', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final launcher = _Launcher(handled: false);
    await _pump(tester, launcher, const Scaffold(body: ContactTile()));
    await tester.tap(find.text('Escríbenos'));
    await tester.pumpAndSettle();
    expect(copied, [BookiaContact.email]);
    expect(find.textContaining('Copiamos'), findsOneWidget);
  });

  testWidgets('guests can write to BOOKIA from Perfil', (tester) async {
    await _pump(
      tester,
      _Launcher(handled: true),
      ProfileGuest(onSignIn: () {}),
    );
    expect(find.byType(ContactTile), findsOneWidget);
  });
}
