import 'package:bookia_mobile/app/font_licenses.dart';
import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:bookia_mobile/app/theme/app_spacing.dart';
import 'package:bookia_mobile/app/theme/app_theme.dart';
import 'package:bookia_mobile/core/widgets/brand.dart';
import 'package:bookia_mobile/core/widgets/empty_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

Color? _colorOf(WidgetTester tester, String part) {
  final rich = tester.widget<Text>(find.byType(Text).first).textSpan!;
  Color? found;
  rich.visitChildren((span) {
    if (span is TextSpan && span.text == part) found = span.style?.color;
    return true;
  });
  return found;
}

void main() {
  group('BookiaWordmark', () {
    testWidgets('reads BOOKIA and paints IA in leather 300 on dark bars', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const BookiaWordmark()));
      expect(find.text('BOOKIA'), findsOneWidget);
      expect(find.bySemanticsLabel('BOOKIA'), findsOneWidget);
      expect(_colorOf(tester, 'IA'), AppColors.gold);
    });

    testWidgets('paints IA in leather 600 on paper', (tester) async {
      await tester.pumpWidget(_wrap(const BookiaWordmark(onDark: false)));
      expect(_colorOf(tester, 'IA'), AppColors.primary);
      final style = tester.widget<Text>(find.byType(Text)).textSpan!.style!;
      expect(style.fontFamily, AppFonts.serif);
      expect(style.color, AppColors.textPrimary);
    });
  });

  group('BookiaLogo', () {
    testWidgets('draws the book on the leather gradient', (tester) async {
      await tester.pumpWidget(_wrap(const BookiaLogo(size: 80)));
      expect(tester.getSize(find.byType(BookiaLogo)), const Size(80, 80));
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(BookiaLogo),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(paint.painter, isA<BookGlyphPainter>());
      final box = tester.widget<Container>(find.byType(Container));
      final gradient = (box.decoration! as BoxDecoration).gradient!;
      expect(gradient.colors.first, AppColors.logoLight);
      expect(gradient.colors.last, AppColors.logoDark);
    });

    test('the glyph keeps the proportions of the logo file', () {
      final bounds = BookGlyphPainter.glyph(1).getBounds();
      expect(bounds.left, closeTo(0, 0.5));
      expect(bounds.top, closeTo(0, 0.5));
      expect(bounds.width, closeTo(480, 0.5));
      expect(bounds.height, closeTo(433, 0.5));
      expect(
        const BookGlyphPainter().shouldRepaint(
          const BookGlyphPainter(color: AppColors.gold),
        ),
        isTrue,
      );
    });
  });

  testWidgets('SectionTitle is a header with the double rule', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(const SectionTitle('Recomendados', trailing: Text('Ver todo'))),
    );
    expect(find.text('Ver todo'), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(2));
    expect(
      tester.getSemantics(find.text('Recomendados')),
      matchesSemantics(label: 'Recomendados', isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('EmptyState shows the book, the badge and the action', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        EmptyState(
          icon: Icons.favorite,
          title: 'Tu estante está vacío',
          message: 'Guarda un libro.',
          action: TextButton(
            onPressed: () => tapped = true,
            child: const Text('Buscar libros'),
          ),
        ),
      ),
    );
    expect(find.text('Tu estante está vacío'), findsOneWidget);
    expect(find.text('Guarda un libro.'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byType(BookIllustration), findsOneWidget);
    await tester.tap(find.text('Buscar libros'));
    expect(tapped, isTrue);
  });

  testWidgets('EmptyState without icon or action stays plain', (tester) async {
    await tester.pumpWidget(_wrap(const EmptyState(title: 'A', message: 'B')));
    expect(find.byType(Icon), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });

  group('theme', () {
    final theme = AppTheme.light();

    test('uses the web typefaces', () {
      expect(theme.textTheme.titleLarge!.fontFamily, AppFonts.serif);
      expect(theme.textTheme.headlineSmall!.fontWeight, FontWeight.w600);
      expect(theme.textTheme.bodyMedium!.fontFamily, AppFonts.sans);
      expect(theme.textTheme.labelLarge!.fontFamily, AppFonts.sans);
    });

    test('top bar is the espresso band of the web header', () {
      expect(theme.appBarTheme.backgroundColor, AppColors.espresso);
      expect(theme.appBarTheme.foregroundColor, AppColors.background);
      expect(theme.appBarTheme.titleTextStyle!.fontFamily, AppFonts.serif);
    });

    test('tabs and tonal buttons stay readable on the brand colors', () {
      expect(theme.tabBarTheme.labelColor, AppColors.gold);
      expect(theme.tabBarTheme.unselectedLabelColor, AppColors.sand);
      expect(theme.colorScheme.secondaryContainer, AppColors.kraft);
      expect(theme.colorScheme.onSecondaryContainer, AppColors.brown);
    });

    test('keeps the small printed radii and hairline rules', () {
      expect(AppRadius.md, 6);
      expect(theme.dividerTheme.color, AppColors.rule);
      final card = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(card.side.color, AppColors.rule);
    });

    test('navigation highlights the current tab in leather', () {
      final nav = theme.navigationBarTheme;
      final selected = nav.labelTextStyle!.resolve({WidgetState.selected})!;
      final idle = nav.labelTextStyle!.resolve(<WidgetState>{})!;
      expect(selected.color, AppColors.primaryDark);
      expect(idle.color, AppColors.textSecondary);
      expect(
        nav.iconTheme!.resolve({WidgetState.selected})!.color,
        AppColors.primaryDark,
      );
    });
  });

  testWidgets('bundled font licenses reach the licenses page', (tester) async {
    registerFontLicenses();
    final entries = await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );
    final packages = entries!.expand((e) => e.packages).toSet();
    expect(packages, containsAll(['Literata', 'Source Sans 3']));
  });
}
