import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_language.dart';
import 'data/ledger_store.dart';
import 'screens/export_screen.dart';
import 'screens/home_screen.dart';
import 'screens/language_gate_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/loan_form_screen.dart';
import 'screens/quick_calculator_screen.dart';
import 'screens/settings_screen.dart';
import 'ui/theme.dart';

class SapatiKhataApp extends StatefulWidget {
  const SapatiKhataApp({super.key, required this.store});

  final LedgerStore store;

  @override
  State<SapatiKhataApp> createState() => _SapatiKhataAppState();
}

class _SapatiKhataAppState extends State<SapatiKhataApp> {
  Brightness _platformBrightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.platformDispatcher.onPlatformBrightnessChanged =
        _onBrightnessChanged;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.platformDispatcher.onPlatformBrightnessChanged =
        null;
    super.dispose();
  }

  void _onBrightnessChanged() {
    if (!mounted) return;
    setState(() {
      _platformBrightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    // Rebuilding on every store change keeps the MaterialApp locale, the
    // navigation labels and the translated screens in sync when the user
    // switches language or appearance.
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        setActiveLanguage(store.settings.language);
        final themeMode = store.settings.themeMode;
        final effectiveBrightness = switch (themeMode) {
          AppThemeMode.light => Brightness.light,
          AppThemeMode.dark => Brightness.dark,
          AppThemeMode.system => _platformBrightness,
        };
        final lightTheme = AppTheme.build(Brightness.light);
        final darkTheme = AppTheme.build(Brightness.dark);
        // AppColors is a global palette; make sure it matches what
        // MaterialApp will actually paint with.
        setActiveAppearance(
          effectiveBrightness == Brightness.dark
              ? AppAppearance.dark
              : AppAppearance.light,
        );
        final dark = effectiveBrightness == Brightness.dark;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: AppColors.paper,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
        );
        return LedgerScope(
          store: store,
          child: MaterialApp(
            // Changing home at runtime does not replace an existing
            // Navigator's first route, so the key forces a fresh one when the
            // first-run language choice is completed.
            key: ValueKey(store.languageOnboarded),
            title: AppStrings.tr(
              'सापटी खाता',
              'Sapati Khata',
              'सापटी खाता',
            ),
            debugShowCheckedModeBanner: false,
            scrollBehavior: const _AppScrollBehavior(),
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: themeMode.material,
            locale: Locale(store.settings.language.code),
            supportedLocales: const [
              Locale('ne'),
              Locale('en'),
              Locale('hi'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: store.languageOnboarded
                ? const RootShell()
                : const LanguageGateScreen(),
          ),
        );
      },
    );
  }
}

/// Android's default overscroll effect uses the `stretch_effect` shader.
/// Returning the child directly keeps scrolling smooth without loading a
/// shader asset, which keeps the app working on builds where the shader
/// compiler could not run.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // Subscribe to the store so the navigation labels follow a language change.
    LedgerScope.of(context);
    final pages = <Widget>[
      LandingScreen(
        onAddLoan: () => _openNewLoan(context),
        onShowLedger: () => setState(() => _index = 1),
        onCalculator: () => _openCalculator(context),
        onExport: () => setState(() => _index = 2),
      ),
      const HomeScreen(),
      const ExportScreen(),
      const SettingsScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.paper,
          border: Border(top: BorderSide(color: AppColors.line, width: 0.5)),
        ),
        child: SafeArea(
          top: false,
          child: CupertinoTabBar(
            currentIndex: _index,
            onTap: (value) => setState(() => _index = value),
            backgroundColor: Colors.transparent,
            activeColor: AppColors.maroon,
            inactiveColor: AppColors.muted,
            border: null,
            height: 52,
            items: [
              BottomNavigationBarItem(
                icon: const Icon(CupertinoIcons.house, size: 24),
                activeIcon: const Icon(CupertinoIcons.house_fill, size: 24),
                label: AppStrings.translate('गृह'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(CupertinoIcons.rectangle_stack, size: 24),
                activeIcon: const Icon(
                  CupertinoIcons.rectangle_stack_fill,
                  size: 24,
                ),
                label: AppStrings.translate('सापटी'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(CupertinoIcons.square_arrow_up, size: 24),
                activeIcon: const Icon(
                  CupertinoIcons.square_arrow_up_fill,
                  size: 24,
                ),
                label: AppStrings.translate('निकासी'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(CupertinoIcons.settings, size: 24),
                activeIcon: const Icon(CupertinoIcons.settings_solid, size: 24),
                label: AppStrings.translate('सेटिङ'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openNewLoan(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(builder: (_) => const LoanFormScreen()),
    );
  }

  Future<void> _openCalculator(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const QuickCalculatorScreen()),
    );
  }
}
