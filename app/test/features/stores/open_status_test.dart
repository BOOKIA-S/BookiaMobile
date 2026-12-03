import 'package:bookia_mobile/features/stores/domain/entities/store.dart';
import 'package:bookia_mobile/features/stores/domain/usecases/open_status.dart';
import 'package:bookia_mobile/features/stores/presentation/widgets/open_status_line.dart';
import 'package:bookia_mobile/features/stores/presentation/widgets/store_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// 2 Dec 2026 is a Wednesday; 6 Dec 2026 is a Sunday. Times are Huauchinango
// (UTC-6). Same cases as schedule.test.js of the web.
DateTime at(String iso) => DateTime.parse(iso);

void main() {
  const azalea = 'Lun-Sáb 9:00-20:00, Dom 10:00-14:00';

  group('parseSchedule', () {
    test('reads day ranges, single days and accents', () {
      final blocks = parseSchedule(azalea);

      expect(blocks, hasLength(2));
      expect(blocks[0].days, [1, 2, 3, 4, 5, 6]);
      expect(blocks[1].days, [0]);
      final saturday = parseSchedule('Sab 9-15').single;
      expect((saturday.open, saturday.close), (540, 900));
    });

    test('a range can wrap past Sunday and use an en dash', () {
      final block = parseSchedule('Vie–Lun 10:00–18:00').single;

      expect(block.days, [5, 6, 0, 1]);
    });
  });

  group('openStatus', () {
    test('says whether the store is open now', () {
      expect(
        openStatus(azalea, at('2026-12-02T12:00:00-06:00')),
        const OpenStatus(open: true, label: 'Abierto hasta las 20:00'),
      );
      expect(
        openStatus(azalea, at('2026-12-02T07:30:00-06:00')),
        const OpenStatus(open: false, label: 'Cerrado · abre a las 9:00'),
      );
      expect(
        openStatus(azalea, at('2026-12-02T21:00:00-06:00')),
        const OpenStatus(open: false, label: 'Cerrado ahora'),
      );
      expect(
        openStatus(azalea, at('2026-12-06T11:00:00-06:00')),
        const OpenStatus(open: true, label: 'Abierto hasta las 14:00'),
      );
      expect(
        openStatus('Lun-Vie 8:00-19:00', at('2026-12-06T11:00:00-06:00')),
        const OpenStatus(open: false, label: 'Cerrado ahora'),
      );
    });

    test('closing time itself is already closed', () {
      expect(
        openStatus(azalea, at('2026-12-02T20:00:00-06:00'))?.open,
        isFalse,
      );
    });

    test('hours without minutes are written with them', () {
      expect(
        openStatus('Sab 9-15', at('2026-12-05T08:00:00-06:00'))?.label,
        'Cerrado · abre a las 9:00',
      );
    });

    test('uses Huauchinango time even if the phone is elsewhere', () {
      // 13:00 in Madrid is 6:00 in Huauchinango: still closed.
      expect(openStatus(azalea, at('2026-12-02T13:00:00+01:00'))?.open, false);
    });

    test('returns null for text it cannot read', () {
      final now = at('2026-12-02T12:00:00-06:00');
      expect(openStatus('Llamar para horario', now), isNull);
      expect(openStatus('', now), isNull);
      expect(openStatus(null, now), isNull);
      expect(openStatus('Xyz 9:00-10:00', now), isNull);
    });
  });

  group('OpenStatusLine', () {
    Future<void> pump(WidgetTester tester, Widget child) =>
        tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

    testWidgets('shows the status of readable hours', (tester) async {
      await pump(
        tester,
        OpenStatusLine(
          schedule: azalea,
          now: () => at('2026-12-02T12:00:00-06:00'),
        ),
      );

      expect(find.text('Abierto hasta las 20:00'), findsOneWidget);
    });

    testWidgets('draws nothing when the hours cannot be read', (tester) async {
      await pump(tester, const OpenStatusLine(schedule: 'Llamar'));

      expect(find.byType(Text), findsNothing);
    });

    testWidgets('the store list shows it under the address', (tester) async {
      await pump(
        tester,
        StoreTile(
          store: const Store(
            id: 's1',
            name: 'Librería Azalea',
            address: 'Av. Benito Juárez 112',
            schedule: 'Lun-Dom 0:00-24:00',
          ),
          onTap: () {},
        ),
      );

      expect(find.text('Av. Benito Juárez 112'), findsOneWidget);
      expect(find.text('Abierto hasta las 24:00'), findsOneWidget);
    });
  });
}
