import 'dart:async';

import 'package:bookia_mobile/app/router.dart';
import 'package:bookia_mobile/features/staff/domain/entities/staff_profile.dart';
import 'package:bookia_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:bookia_mobile/features/staff/presentation/pages/edit_offer_page.dart';
import 'package:bookia_mobile/features/staff/presentation/pages/staff_panel_page.dart';
import 'package:bookia_mobile/features/staff/presentation/providers.dart';
import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:bookia_mobile/features/stores/domain/repositories/store_repository.dart';
import 'package:bookia_mobile/features/stores/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

class _MockStoreRepository extends Mock implements StoreRepository {}

const _owner = StaffProfile(
  name: 'Karol',
  role: 'store_owner',
  storeId: 's1',
  mustChangePassword: false,
);

StoreOffer offer(String id, {int stock = 6, double price = 75}) => StoreOffer(
  id: id,
  bookId: 'b-$id',
  title: 'Libro $id',
  author: 'Autor $id',
  price: price,
  stock: stock,
  isAvailable: stock > 0,
);

void main() {
  late _MockStaffRepository staff;
  late _MockStoreRepository stores;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    staff = _MockStaffRepository();
    stores = _MockStoreRepository();
    when(() => staff.getProfile()).thenAnswer((_) async => _owner);
    when(() => staff.listReservations()).thenAnswer((_) async => const []);
    when(() => stores.getStore('s1')).thenAnswer(
      (_) async => StoreDetail(
        store: const Store(id: 's1', name: 'Librería Azalea', address: 'Calle'),
        offers: [offer('a'), offer('b', stock: 2), offer('c', stock: 0)],
      ),
    );
  });

  /// Shows the panel; with [open] it then pushes the editor of that offer,
  /// the way the catalog does.
  Future<void> pump(WidgetTester tester, {String? open}) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const StaffPanelPage()),
        GoRoute(
          path: AppRoutes.staffOfferPattern,
          builder: (_, state) =>
              EditOfferPage(offerId: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffRepositoryProvider.overrideWithValue(staff),
          storeRepositoryProvider.overrideWithValue(stores),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    if (open != null) {
      unawaited(router.push<void>(AppRoutes.staffOffer(open)));
      await tester.pumpAndSettle();
    }
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextFormField>(field(label)).controller!.text;

  group('catalog of the panel', () {
    testWidgets('lists the offers with price and stock', (tester) async {
      await pump(tester);

      await tester.scrollUntilVisible(find.text('Catálogo (3)'), 200);

      expect(find.text('Catálogo (3)'), findsOneWidget);
      expect(find.text('Libro a'), findsOneWidget);
      expect(find.text('Autor a · \$75.00'), findsOneWidget);
      expect(find.text('Últimos 2'), findsOneWidget);
      expect(find.text('Agotado'), findsOneWidget);
    });

    testWidgets('an admin without store has no catalog', (tester) async {
      when(() => staff.getProfile()).thenAnswer(
        (_) async => const StaffProfile(
          name: 'Admin',
          role: 'admin',
          mustChangePassword: false,
        ),
      );

      await pump(tester);

      expect(find.textContaining('Catálogo'), findsNothing);
    });

    testWidgets('an empty catalog says so', (tester) async {
      when(() => stores.getStore('s1')).thenAnswer(
        (_) async => const StoreDetail(
          store: Store(id: 's1', name: 'Librería Azalea', address: 'Calle'),
          offers: [],
        ),
      );

      await pump(tester);
      await tester.scrollUntilVisible(find.text('Catálogo (0)'), 200);

      expect(find.text('Catálogo (0)'), findsOneWidget);
      expect(find.textContaining('aún no tiene libros'), findsOneWidget);
    });

    testWidgets('tapping an offer opens its editor with its values', (
      tester,
    ) async {
      await pump(tester);
      await tester.scrollUntilVisible(find.text('Libro a'), 200);
      await tester.ensureVisible(find.text('Libro a'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Libro a'));
      await tester.pumpAndSettle();

      expect(find.text('Editar oferta'), findsOneWidget);
      expect(find.text('Autor a'), findsOneWidget);
      expect(textOf(tester, 'Precio (MXN)'), '75.00');
      expect(textOf(tester, 'Existencias'), '6');
    });
  });
}
