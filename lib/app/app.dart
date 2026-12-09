import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/security/learner_lifecycle.dart';
import '../core/security/native_security_gate.dart';
import '../design_system/theme/app_theme.dart';
import '../design_system/theme/brand_theme_control.dart';
import '../features/auth/presentation/identity_bloc.dart';
import '../features/settings/data/theme_preferences.dart';
import 'bootstrap/app_bloc.dart';
import 'bootstrap/dependencies.dart';
import 'router/learner_destinations.dart';

class Gr8App extends StatelessWidget {
  const Gr8App({super.key});

  @override
  Widget build(BuildContext context) =>
      const NativeSecurityGate(child: _Gr8Content());
}

class _Gr8Content extends StatefulWidget {
  const _Gr8Content();

  @override
  State<_Gr8Content> createState() => _Gr8AppState();
}

class _Gr8AppState extends State<_Gr8Content> with WidgetsBindingObserver {
  late final IdentityBloc _identity;
  final _foreground = ForegroundReturn();
  ThemeMode _themeMode = ThemeMode.system;
  int _themeRevision = 0;
  bool _themeSaved = true;

  void _toggleTheme(Brightness current) =>
      _setTheme(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);

  void _setTheme(ThemeMode mode) {
    final revision = ++_themeRevision;
    setState(() {
      _themeMode = mode;
      _themeSaved = false;
    });
    unawaited(_saveTheme(mode, revision));
  }

  Future<void> _saveTheme(ThemeMode mode, int revision) async {
    var saved = false;
    try {
      saved = await services<ThemePreferences>().save(mode);
    } catch (_) {
      // Appearance still works for the current process.
    }
    if (mounted && revision == _themeRevision) {
      setState(() => _themeSaved = saved);
    }
  }

  Future<void> _restoreTheme() async {
    final revision = _themeRevision;
    final ThemeMode? mode;
    try {
      mode = await services<ThemePreferences>().load();
    } catch (_) {
      return;
    }
    if (!mounted || revision != _themeRevision) return;
    if (mode case final ThemeMode restored) {
      setState(() => _themeMode = restored);
    }
  }

  @override
  void initState() {
    super.initState();
    _identity = services<IdentityBloc>();
    unawaited(_restoreTheme());
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_foreground.observe(state) && !_identity.isClosed) {
      _identity.add(const IdentityResumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _identity,
    child: BlocProvider(
      create: (_) => AppBloc()..add(const AppStarted()),
      child: MaterialApp.router(
        title: 'GR8 Academy · Demo',
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        themeMode: _themeMode,
        builder: (context, child) => RepositoryProvider.value(
          value: services<LearnerFeatures>(),
          child: BrandThemeControl(
            onToggle: _toggleTheme,
            mode: _themeMode,
            onSelect: _setTheme,
            saved: _themeSaved,
            child: Banner(
              message: 'OFFLINE DEMO',
              location: BannerLocation.topEnd,
              child: child!,
            ),
          ),
        ),
        theme: buildAppTheme(),
        darkTheme: buildAppTheme(Brightness.dark),
        routerConfig: services<GoRouter>(),
      ),
    ),
  );
}
