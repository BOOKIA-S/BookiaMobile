import 'package:bookia_mobile/app/app.dart';
import 'package:bookia_mobile/core/widgets/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('BookiaApp opens on the Inicio tab', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(overrides: offlineOverrides(), child: const BookiaApp()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    // The home bar carries the BOOKIA wordmark, like the web header.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(BookiaWordmark),
      ),
      findsOneWidget,
    );
  });
}
