import 'package:bookia_mobile/core/alerts/alerts_repository.dart';
import 'package:bookia_mobile/core/alerts/stock_alert.dart';
import 'package:bookia_mobile/core/di/providers.dart';
import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/features/profile/presentation/pages/alerts_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAlerts extends Mock implements AlertsRepository {}

const reader = SignedInSession(name: 'Ana', role: 'reader');

const waiting = StockAlert(bookId: 'b1', title: 'Aura', author: 'C. Fuentes');

void main() {
  group('Perfil → Alertas', () {
    late _MockAlerts alerts;
    setUp(() => alerts = _MockAlerts());

    Future<void> pump(WidgetTester tester, SessionStatus session) async {
      final c = ProviderContainer(
        overrides: [alertsRepositoryProvider.overrideWithValue(alerts)],
      );
      addTearDown(c.dispose);
      c.read(currentSessionProvider.notifier).set(session);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(home: AlertsPage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lists the books waited for and removes one', (tester) async {
      when(alerts.list).thenAnswer((_) async => const [waiting]);
      when(() => alerts.remove('b1')).thenAnswer((_) async {});
      await pump(tester, reader);

      expect(find.text('Aura'), findsOneWidget);
      expect(find.text('C. Fuentes'), findsOneWidget);
      await tester.tap(find.byTooltip('Quitar aviso'));
      await tester.pumpAndSettle();

      verify(() => alerts.remove('b1')).called(1);
      expect(find.text('Quitamos el aviso de Aura.'), findsOneWidget);
      expect(find.textContaining('No esperas ningún libro'), findsOneWidget);
    });

    testWidgets('an error offers a retry', (tester) async {
      when(alerts.list).thenAnswer((_) => Future.error(const NetworkFailure()));
      await pump(tester, reader);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      when(alerts.list).thenAnswer((_) async => const []);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No esperas ningún libro'), findsOneWidget);
    });

    testWidgets('a visitor is asked to sign in', (tester) async {
      await pump(tester, const GuestSession());

      expect(find.text('Inicia sesión para ver tus alertas.'), findsOneWidget);
      verifyZeroInteractions(alerts);
    });
  });
}
