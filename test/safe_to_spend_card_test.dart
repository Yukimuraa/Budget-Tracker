import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/theme/appearance_settings.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/features/dashboard/presentation/widgets/safe_to_spend_card.dart';

void main() {
  const widths = [360.0, 375.0, 390.0, 430.0, 600.0, 768.0, 1024.0, 1366.0];

  testWidgets('SafeToSpendCard renders across all 8 widths in light & dark themes',
      (WidgetTester tester) async {
    for (final width in widths) {
      for (final isDark in [false, true]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: SafeToSpendCard(
                      currency: AppCurrency.php,
                      wholeAmount: 18420,
                      cents: 50,
                      description:
                          'Preview estimate after upcoming bills & set-aside goals',
                      statusLabel: 'PREVIEW',
                      currentDate: DateTime(2026, 12, 28),
                      billsDue: 8500,
                      unassignedAmount: 12300,
                      setAsideAmount: 15000,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Safe to Spend'), findsOneWidget);
        expect(find.text('Day 28 of 31'), findsOneWidget);
        expect(find.text('3d remaining'), findsOneWidget);
        expect(find.text('Bills Due'), findsOneWidget);
        expect(find.text('Unassigned'), findsOneWidget);
        expect(find.text('Set Aside'), findsOneWidget);
      }
    }
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('SafeToSpendCard calculates actual days for Feb (28/29), Apr (30), Dec (31)',
      (WidgetTester tester) async {
    for (final entry in [
      (DateTime(2026, 2, 14), 'Day 14 of 28', '14d remaining'),
      (DateTime(2024, 2, 14), 'Day 14 of 29', '15d remaining'),
      (DateTime(2026, 4, 10), 'Day 10 of 30', '20d remaining'),
      (DateTime(2026, 12, 28), 'Day 28 of 31', '3d remaining'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SafeToSpendCard(
              currency: AppCurrency.usd,
              wholeAmount: 640,
              cents: 25,
              description: 'Preview estimate',
              statusLabel: 'PREVIEW',
              currentDate: entry.$1,
              billsDue: 150,
              unassignedAmount: 280,
              setAsideAmount: 350,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(entry.$2), findsOneWidget);
      expect(find.text(entry.$3), findsOneWidget);
    }
  });

  testWidgets('SafeToSpendCard respects reduced motion and privacy masking',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SafeToSpendCard(
              currency: AppCurrency.php,
              wholeAmount: 18420,
              cents: 50,
              description: 'Preview estimate',
              statusLabel: 'PREVIEW',
              currentDate: DateTime(2026, 12, 28),
              billsDue: 8500,
              unassignedAmount: 12300,
              setAsideAmount: 15000,
              hideAmounts: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('₱ ••••••'), findsNWidgets(4));
  });

  testWidgets('SafeToSpendCard applies dynamic surfaceColor and accessible contrast',
      (WidgetTester tester) async {
    const darkNavy = Color(0xFF1E3A5F);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SafeToSpendCard(
            currency: AppCurrency.php,
            wholeAmount: 2500,
            cents: 0,
            description: 'Preview estimate',
            statusLabel: 'PREVIEW',
            currentDate: DateTime(2026, 12, 29),
            billsDue: 500,
            unassignedAmount: 1000,
            setAsideAmount: 1000,
            surfaceColor: darkNavy,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cardContainer = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(SafeToSpendCard),
            matching: find.byType(Container),
          ),
        )
        .firstWhere((c) {
      final dec = c.decoration;
      return dec is BoxDecoration && dec.color == darkNavy;
    });
    expect((cardContainer.decoration! as BoxDecoration).color, darkNavy);

    final heading = tester.widget<Text>(find.text('Safe to Spend'));
    expect(heading.style?.color, AppColorUtils.lightInk);
  });

  test('SafeToSpendColorMode rules keep Original Lime and Custom independent from global accent',
      () {
    // Follow App Color updates when accent changes
    final follow = AppearanceSettings(
      accentColorHex: '#39966B',
      safeToSpendColorMode: SafeToSpendColorMode.followAppColor,
    );
    expect(follow.resolvedSafeToSpendColor, const Color(0xFF39966B));

    // Original Lime stays #D9F24B even when accent changes
    final originalLime = follow.copyWith(
      safeToSpendColorMode: SafeToSpendColorMode.originalLime,
      accentColorHex: '#4285B8',
    );
    expect(originalLime.resolvedSafeToSpendColor, const Color(0xFFD9F24B));

    // Custom card color stays independent from global accent
    final custom = originalLime.copyWith(
      safeToSpendColorMode: SafeToSpendColorMode.custom,
      customSafeToSpendColorHex: '#1E3A5F',
      accentColorHex: '#C96F85',
    );
    expect(custom.accentColorHex, '#C96F85');
    expect(custom.resolvedSafeToSpendColor, const Color(0xFF1E3A5F));

    // Invalid/missing custom falls back to default Lime
    final fallback = AppearanceSettings(
      accentColorHex: '#C96F85',
      safeToSpendColorMode: SafeToSpendColorMode.custom,
      customSafeToSpendColorHex: 'INVALID',
    );
    expect(fallback.resolvedSafeToSpendColor, const Color(0xFFD9F24B));
  });
}
