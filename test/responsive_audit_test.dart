import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/app/app.dart';
import 'package:budget_tracker/core/database/database_connection.dart';
import 'package:budget_tracker/core/security/session_storage.dart';
import 'package:budget_tracker/features/auth/models/auth_controller.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  const viewports = <String, Size>{
    'compact_mobile_360x780': Size(360, 780),
    'standard_mobile_375x812': Size(375, 812),
    'modern_mobile_390x844': Size(390, 844),
    'large_mobile_430x932': Size(430, 932),
    'small_tablet_600x960': Size(600, 960),
    'tablet_768x1024': Size(768, 1024),
    'landscape_tablet_1024x768': Size(1024, 768),
    'desktop_1366x768': Size(1366, 768),
  };

  testWidgets('All 6 main screens render cleanly across 8 viewports in light & dark themes',
      (WidgetTester tester) async {
    for (final entry in viewports.entries) {
      final size = entry.value;
      final themeMode =
          entry.key.contains('dark') || size.width >= 768
              ? ThemeMode.dark
              : ThemeMode.light;

      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      final testDb =
          DatabaseConnection.openWithExecutor(NativeDatabase.memory());
      addTearDown(testDb.close);

      await tester.pumpWidget(
        BudgetTrackerApp(
          key: ValueKey(entry.key),
          initialThemeMode: themeMode,
          initialAuthState: AuthFlowState.authenticated,
          database: testDb,
          sessionStorage: InMemorySessionStorage(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify adaptive navigation: NavigationRail >= 720, bottom bar < 720
      if (size.width >= 720) {
        expect(find.byType(NavigationRail), findsOneWidget);
      } else {
        expect(find.byType(NavigationRail), findsNothing);
      }

      // Verify dev-only state strip is hidden by default
      expect(find.text('Default'), findsNothing);

      // Cycle through all 6 main destinations at this viewport
      if (size.width >= 720) {
        for (final tab in [
          'Transactions',
          'Budget',
          'Debt',
          'Reports',
          'Settings',
          'Home',
        ]) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      } else {
        for (final tab in ['Transactions', 'Budget', 'Debt']) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        // Reports via + popover
        await tester.tap(find.byTooltip('Add actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reports').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Settings via top-bar gear icon
        await tester.tap(find.byTooltip('Open settings').first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Back to Home
        await tester.tap(find.text('Home').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('Capture representative rendered screenshots for visual audit',
      (WidgetTester tester) async {
    final scratchDir = Directory(
      r'C:\Users\ASUS\.gemini\antigravity\brain\62ab1bc6-186e-4e4e-9beb-177e495c2bc8\scratch',
    );
    if (!scratchDir.existsSync()) {
      scratchDir.createSync(recursive: true);
    }

    final samples = [
      ('mobile_360_light.png', const Size(360, 780), ThemeMode.light),
      ('mobile_430_dark.png', const Size(430, 932), ThemeMode.dark),
      ('tablet_768_light.png', const Size(768, 1024), ThemeMode.light),
      ('desktop_1366_dark.png', const Size(1366, 768), ThemeMode.dark),
    ];

    final boundaryKey = GlobalKey();

    for (final sample in samples) {
      tester.view.physicalSize = sample.$2;
      tester.view.devicePixelRatio = 1.0;

      final testDb =
          DatabaseConnection.openWithExecutor(NativeDatabase.memory());
      addTearDown(testDb.close);

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: BudgetTrackerApp(
            key: ValueKey(sample.$1),
            initialThemeMode: sample.$3,
            initialAuthState: AuthFlowState.authenticated,
            database: testDb,
            sessionStorage: InMemorySessionStorage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          File('${scratchDir.path}\\${sample.$1}')
              .writeAsBytesSync(byteData.buffer.asUint8List());
        }
      });
    }

    addTearDown(tester.view.resetPhysicalSize);
  });
}
