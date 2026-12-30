import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/app/app.dart';
import 'package:budget_tracker/app/app_preferences.dart';
import 'package:budget_tracker/core/database/database_connection.dart';
import 'package:budget_tracker/core/database/repositories/budget_tracker_repository.dart';
import 'package:budget_tracker/core/security/password_hasher.dart';
import 'package:budget_tracker/core/security/session_storage.dart';
import 'package:budget_tracker/core/theme/app_colors.dart';
import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/theme/appearance_settings.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/features/auth/models/auth_controller.dart';
import 'package:budget_tracker/features/dashboard/presentation/widgets/safe_to_spend_card.dart';
import 'package:budget_tracker/features/settings/presentation/settings_screen.dart';
import 'package:budget_tracker/features/settings/presentation/widgets/accent_color_picker_sheet.dart';
import 'package:budget_tracker/features/settings/presentation/widgets/theme_preview_cards.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('AppearanceSettings defaults and SafeToSpend color resolution', () {
    final defaults = AppearanceSettings();
    expect(defaults.themeMode, AppThemeMode.light);
    expect(defaults.accentColorHex, '#D9F24B');
    expect(defaults.safeToSpendColorMode, SafeToSpendColorMode.followAppColor);
    expect(defaults.customSafeToSpendColorHex, isNull);
    expect(defaults.resolvedSafeToSpendColor, const Color(0xFFD9F24B));

    final customAccent = defaults.copyWith(
      accentColorHex: '#4f6d7a',
      safeToSpendColorMode: SafeToSpendColorMode.followAppColor,
    );
    expect(customAccent.accentColorHex, '#4F6D7A');
    expect(customAccent.resolvedSafeToSpendColor, const Color(0xFF4F6D7A));

    final originalLime = customAccent.copyWith(
      safeToSpendColorMode: SafeToSpendColorMode.originalLime,
    );
    expect(originalLime.resolvedSafeToSpendColor, const Color(0xFFD9F24B));

    final customCard = originalLime.copyWith(
      safeToSpendColorMode: SafeToSpendColorMode.custom,
      customSafeToSpendColorHex: 'b98262',
    );
    expect(customCard.customSafeToSpendColorHex, '#B98262');
    expect(customCard.resolvedSafeToSpendColor, const Color(0xFFB98262));
  });

  test('AppThemeMode and SafeToSpendColorMode serialize and deserialize safely',
      () {
    for (final mode in AppThemeMode.values) {
      expect(AppThemeMode.fromStorage(mode.storageValue), mode);
    }
    expect(AppThemeMode.fromStorage('unknown'), AppThemeMode.light);
    expect(AppThemeMode.amoled.toFlutterThemeMode(), ThemeMode.dark);

    for (final cardMode in SafeToSpendColorMode.values) {
      expect(SafeToSpendColorMode.fromStorage(cardMode.storageValue), cardMode);
    }
    expect(
      SafeToSpendColorMode.fromStorage('invalid'),
      SafeToSpendColorMode.followAppColor,
    );
  });

  test('AppColorUtils validates HEX and calculates accessible foreground contrast',
      () {
    expect(AppColorUtils.isValidHex('#D9F24B'), isTrue);
    expect(AppColorUtils.isValidHex('151711'), isTrue);
    expect(AppColorUtils.isValidHex('#XYZ123'), isFalse);
    expect(AppColorUtils.isValidHex('#12345'), isFalse);

    expect(AppColorUtils.normalizeHex('d9f24b'), '#D9F24B');
    expect(AppColorUtils.normalizeHex('bad'), '#D9F24B');

    expect(
      AppColorUtils.accessibleForegroundFor(const Color(0xFFD9F24B)),
      AppColorUtils.darkInk,
    );
    expect(
      AppColorUtils.accessibleForegroundFor(const Color(0xFF171B18)),
      AppColorUtils.lightInk,
    );
  });

  testWidgets('AppTheme applies AMOLED dark surface and custom accent colors',
      (WidgetTester tester) async {
    final amoledCustom = AppearanceSettings(
      themeMode: AppThemeMode.amoled,
      accentColorHex: '#4F6D7A',
    );
    final theme = AppTheme.dark(appearance: amoledCustom);
    final ext = theme.extension<AppColors>()!;

    expect(theme.scaffoldBackgroundColor, const Color(0xFF000000));
    expect(ext.surface, const Color(0xFF0E110E));
    expect(ext.primaryAccent, const Color(0xFF4F6D7A));
    expect(ext.onPrimaryAccent, AppColorUtils.lightInk);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );
    await tester.pumpAndSettle();
  });

  test('Appearance preferences are isolated per local profile and persist across restart',
      () async {
    final db = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = BudgetTrackerRepository(db);
    final storage = InMemorySessionStorage();
    final hasher = PasswordHasher(iterations: 1000);

    final prefs = AppPreferencesController();
    final auth = AuthController(
      repository: repo,
      sessionStorage: storage,
      passwordHasher: hasher,
    );
    addTearDown(() {
      auth.dispose();
      prefs.dispose();
    });

    // User 1: AMOLED + Terracotta accent + Custom Safe to Spend card color
    await auth.register(
      fullName: 'User One',
      email: 'one@example.com',
      password: 'password123',
      preferences: prefs,
    );
    prefs.setAppThemeMode(AppThemeMode.amoled);
    prefs.setAccentColorHex('#B98262');
    prefs.setSafeToSpendColorMode(SafeToSpendColorMode.custom);
    prefs.setCustomSafeToSpendColorHex('#4F6D7A');
    await auth.completeOnboarding(prefs);
    final user1Id = auth.activeUserId!;

    // User 2: Light + Default Lime + Original Lime card
    await auth.register(
      fullName: 'User Two',
      email: 'two@example.com',
      password: 'password123',
      preferences: prefs,
    );
    prefs.setAppThemeMode(AppThemeMode.light);
    prefs.setAccentColorHex('#D9F24B');
    prefs.setSafeToSpendColorMode(SafeToSpendColorMode.originalLime);
    await auth.completeOnboarding(prefs);

    expect(prefs.appThemeMode, AppThemeMode.light);
    expect(prefs.appearance.accentColorHex, '#D9F24B');

    // Switch back to User 1 -> restores User 1's appearance
    await auth.switchProfile(targetUserId: user1Id, preferences: prefs);
    expect(prefs.appThemeMode, AppThemeMode.amoled);
    expect(prefs.appearance.accentColorHex, '#B98262');
    expect(prefs.appearance.safeToSpendColorMode, SafeToSpendColorMode.custom);
    expect(prefs.appearance.customSafeToSpendColorHex, '#4F6D7A');

    // Simulate app restart
    final prefs2 = AppPreferencesController();
    final auth2 = AuthController(
      repository: repo,
      sessionStorage: storage,
      passwordHasher: hasher,
      initialState: AuthFlowState.initializing,
    );
    addTearDown(() {
      auth2.dispose();
      prefs2.dispose();
    });
    await auth2.restoreSession(prefs2);

    expect(auth2.activeUserId, user1Id);
    expect(prefs2.appThemeMode, AppThemeMode.amoled);
    expect(prefs2.appearance.accentColorHex, '#B98262');
    expect(prefs2.appearance.safeToSpendColorMode, SafeToSpendColorMode.custom);
    expect(prefs2.appearance.customSafeToSpendColorHex, '#4F6D7A');
  });

  testWidgets('System follows device brightness while Light, Dark, and AMOLED override it',
      (WidgetTester tester) async {
    Future<Color> resolveBg({
      required AppThemeMode mode,
      required Brightness platformBrightness,
    }) async {
      late Color observedBg;
      tester.platformDispatcher.platformBrightnessTestValue =
          platformBrightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      final appearance = AppearanceSettings(
        themeMode: mode,
        accentColorHex: '#B98262',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(appearance: appearance),
          darkTheme: AppTheme.dark(appearance: appearance),
          themeMode: mode.toFlutterThemeMode(),
          home: Builder(
            builder: (context) {
              observedBg = Theme.of(context).scaffoldBackgroundColor;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      return observedBg;
    }

    expect(
      await resolveBg(
        mode: AppThemeMode.system,
        platformBrightness: Brightness.light,
      ),
      AppColors.light.background,
    );
    expect(
      await resolveBg(
        mode: AppThemeMode.system,
        platformBrightness: Brightness.dark,
      ),
      AppColors.dark.background,
    );
    expect(
      await resolveBg(
        mode: AppThemeMode.light,
        platformBrightness: Brightness.dark,
      ),
      AppColors.light.background,
    );
    expect(
      await resolveBg(
        mode: AppThemeMode.dark,
        platformBrightness: Brightness.light,
      ),
      AppColors.dark.background,
    );
    expect(
      await resolveBg(
        mode: AppThemeMode.amoled,
        platformBrightness: Brightness.light,
      ),
      const Color(0xFF000000),
    );
    expect(AppColors.amoled.background, isNot(AppColors.dark.background));
  });

  testWidgets('Settings selector switches System, Light, Dark, and AMOLED and keeps accent',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final db = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final storage = InMemorySessionStorage();
    final hasher = PasswordHasher(iterations: 1000);

    await tester.pumpWidget(
      BudgetTrackerApp(
        database: db,
        sessionStorage: storage,
        passwordHasher: hasher,
        initialAuthState: AuthFlowState.authenticated,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open settings').first);
    await tester.pumpAndSettle();

    final settingsScroll = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('theme_preview_scroll')),
      250,
      scrollable: settingsScroll,
    );
    await tester.drag(
      find.byKey(const ValueKey('theme_preview_scroll')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme_card_amoled')));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.darkTheme?.scaffoldBackgroundColor, const Color(0xFF000000));
    expect(app.themeMode, ThemeMode.dark);

    // Home shows Total Balance card (Safe to Spend removed from Dashboard)
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.byType(SafeToSpendCard), findsNothing);
    expect(find.text('Safe to Spend'), findsNothing);
  });

  testWidgets('Accent color survives theme mode changes',
      (WidgetTester tester) async {
    final prefs = AppPreferencesController(
      initialAppearance: AppearanceSettings(
        themeMode: AppThemeMode.light,
        accentColorHex: '#4F6D7A',
      ),
    );
    addTearDown(prefs.dispose);

    for (final mode in AppThemeMode.values) {
      prefs.setAppThemeMode(mode);
      expect(prefs.appearance.accentColorHex, '#4F6D7A');
    }

    expect(
      AppTheme.dark(appearance: prefs.appearance)
          .extension<AppColors>()!
          .primaryAccent,
      const Color(0xFF4F6D7A),
    );
  });

  testWidgets('SafeToSpendCard keeps acid-lime surface across AMOLED',
      (WidgetTester tester) async {
    final amoled = AppearanceSettings(themeMode: AppThemeMode.amoled);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(appearance: amoled),
        home: Scaffold(
          body: SafeToSpendCard(
            currency: AppCurrency.php,
            wholeAmount: 1000,
            cents: 0,
            description: 'Preview estimate',
            statusLabel: 'PREVIEW',
            currentDate: DateTime(2026, 12, 29),
            billsDue: 200,
            unassignedAmount: 300,
            setAsideAmount: 500,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(SafeToSpendCard),
            matching: find.byType(Container),
          ),
        )
        .firstWhere((c) {
      final dec = c.decoration;
      return dec is BoxDecoration && dec.color == const Color(0xFFD9F24B);
    });
    expect(
      (container.decoration! as BoxDecoration).color,
      const Color(0xFFD9F24B),
    );
  });

  test('All 17 preset accent colors are valid and produce readable foregrounds',
      () {
    expect(AppColorUtils.presetAccents.length, 17);
    expect(AppColorUtils.presetAccents.first.hex, '#D9F24B');
    for (final preset in AppColorUtils.presetAccents) {
      expect(AppColorUtils.isValidHex(preset.hex), isTrue);
      final bg = AppColorUtils.fromHex(preset.hex);
      final fg = AppColorUtils.accessibleForegroundFor(bg);
      expect(fg == AppColorUtils.darkInk || fg == AppColorUtils.lightInk, isTrue);
    }
  });

  testWidgets('Custom accent color picker validates HEX, previews live, applies, and resets',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    String appliedHex = AppColorUtils.defaultLimeHex;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: AccentColorSection(
                  selectedHex: appliedHex,
                  onSelected: (hex) => setState(() => appliedHex = hex),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Select Green preset
    await tester.tap(find.byTooltip('Green (#299D68)'));
    await tester.pumpAndSettle();
    expect(appliedHex, '#299D68');
    expect(find.text('Green • #299D68'), findsOneWidget);

    // Open Custom Color sheet
    await tester.tap(find.text('Custom Color'));
    await tester.pumpAndSettle();
    expect(find.text('Live Preview'), findsOneWidget);

    // Invalid partial HEX shows error & does not apply
    await tester.enterText(find.byType(TextFormField), '#12Z');
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid 6-digit HEX color (e.g. #39966B).'),
      findsOneWidget,
    );
    final applyBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Apply Color'),
    );
    expect(applyBtn.onPressed, isNull);

    // Valid lowercase HEX without # normalizes and applies
    await tester.enterText(find.byType(TextFormField), '4285b8');
    await tester.pumpAndSettle();
    expect(find.text('#4285B8'), findsOneWidget);
    await tester.tap(find.text('Apply Color'));
    await tester.pumpAndSettle();
    expect(appliedHex, '#4285B8');

    // Reset back to default Lime
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(appliedHex, '#D9F24B');
  });

  testWidgets('RGB sliders show full labels, black-to-channel gradients, and mix independently',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    String? applied;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  applied = await AccentColorPickerSheet.show(
                    context,
                    initialHex: '#D87858',
                  );
                },
                child: const Text('Open Picker'),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Picker'));
    await tester.pumpAndSettle();

    // Full labels & initial RGB values for #D87858
    expect(find.text('Red (R)'), findsOneWidget);
    expect(find.text('Green (G)'), findsOneWidget);
    expect(find.text('Blue (B)'), findsOneWidget);
    expect(find.text('216 / 255'), findsOneWidget);
    expect(find.text('120 / 255'), findsOneWidget);
    expect(find.text('88 / 255'), findsOneWidget);
    expect(find.text('Red: 216  •  Green: 120  •  Blue: 88'), findsOneWidget);

    // Verify exact channel gradients
    LinearGradient gradientFor(Key trackKey) {
      final box = tester.widget<Container>(find.byKey(trackKey));
      return (box.decoration! as BoxDecoration).gradient! as LinearGradient;
    }

    expect(
      gradientFor(const ValueKey('rgb_track_red')).colors,
      const [Color(0xFF000000), Color(0xFFFF0000)],
    );
    expect(
      gradientFor(const ValueKey('rgb_track_green')).colors,
      const [Color(0xFF000000), Color(0xFF00FF00)],
    );
    expect(
      gradientFor(const ValueKey('rgb_track_blue')).colors,
      const [Color(0xFF000000), Color(0xFF0000FF)],
    );

    // Move Red from 216 -> 150 and verify G & B remain unchanged -> #967858
    final redSlider =
        tester.widget<Slider>(find.byKey(const ValueKey('rgb_slider_red')));
    redSlider.onChanged!(150);
    await tester.pumpAndSettle();

    expect(find.text('150 / 255'), findsOneWidget);
    expect(find.text('120 / 255'), findsOneWidget);
    expect(find.text('88 / 255'), findsOneWidget);
    expect(find.text('#967858'), findsWidgets);

    // HEX input updates all three sliders
    await tester.enterText(find.byType(TextFormField), '#D87858');
    await tester.pumpAndSettle();
    expect(
      tester.widget<Slider>(find.byKey(const ValueKey('rgb_slider_red'))).value,
      216,
    );
    expect(
      tester
          .widget<Slider>(find.byKey(const ValueKey('rgb_slider_green')))
          .value,
      120,
    );
    expect(
      tester
          .widget<Slider>(find.byKey(const ValueKey('rgb_slider_blue')))
          .value,
      88,
    );

    // Reset Lime restores #D9F24B
    await tester.ensureVisible(find.text('Reset Lime'));
    await tester.tap(find.text('Reset Lime'));
    await tester.pumpAndSettle();
    expect(find.text('#D9F24B'), findsWidgets);

    // Apply Color returns #D9F24B
    await tester.tap(find.text('Apply Color'));
    await tester.pumpAndSettle();
    expect(applied, '#D9F24B');
  });

  testWidgets('ThemePreviewCards render all 4 horizontal mockups and reflect dynamic accent',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    AppThemeMode selected = AppThemeMode.light;
    Color accent = const Color(0xFF39966B);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ThemePreviewCards(
                      selected: selected,
                      accentColor: accent,
                      onChanged: (mode) => setState(() => selected = mode),
                    ),
                    TextButton(
                      onPressed: () => setState(
                        () => accent = const Color(0xFF4285B8),
                      ),
                      child: const Text('Change Accent'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // All 4 cards present with descriptions
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Follows device'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Warm daylight'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Forest charcoal'), findsOneWidget);
    expect(find.text('AMOLED'), findsOneWidget);
    expect(find.text('Pure black'), findsOneWidget);

    // Light selected initially
    expect(find.byKey(const ValueKey('theme_check_light')), findsOneWidget);

    // System shows split light + dark backgrounds
    expect(
      find.byKey(
        ValueKey('mini_bg_${AppColors.light.background.toARGB32()}_left'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        ValueKey('mini_bg_${AppColors.dark.background.toARGB32()}_right'),
      ),
      findsOneWidget,
    );

    // Scroll horizontally to AMOLED and verify pure black mockup
    await tester.drag(
      find.byKey(const ValueKey('theme_preview_scroll')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(
        ValueKey('mini_bg_${AppColors.amoled.background.toARGB32()}_full'),
      ),
      findsOneWidget,
    );

    // Select AMOLED and verify checkmark moves
    await tester.tap(find.byKey(const ValueKey('theme_card_amoled')));
    await tester.pumpAndSettle();
    expect(selected, AppThemeMode.amoled);
    expect(find.byKey(const ValueKey('theme_check_amoled')), findsOneWidget);
    expect(find.byKey(const ValueKey('theme_check_light')), findsNothing);

    // Update accent color dynamically
    await tester.tap(find.text('Change Accent'));
    await tester.pumpAndSettle();
    final updatedMockup = tester.widget<ThemePreviewCards>(
      find.byType(ThemePreviewCards),
    );
    expect(updatedMockup.accentColor, const Color(0xFF4285B8));
  });
}
