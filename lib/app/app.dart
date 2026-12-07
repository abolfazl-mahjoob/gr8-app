import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../design_system/theme/app_theme.dart';
import '../features/auth/presentation/identity_bloc.dart';
import 'bootstrap/app_bloc.dart';
import 'bootstrap/dependencies.dart';

class Gr8App extends StatefulWidget {
  const Gr8App({super.key});

  @override
  State<Gr8App> createState() => _Gr8AppState();
}

class _Gr8AppState extends State<Gr8App> with WidgetsBindingObserver {
  late final IdentityBloc _identity;

  @override
  void initState() {
    super.initState();
    _identity = services<IdentityBloc>();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_identity.isClosed) {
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
        title: 'GR8',
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        darkTheme: buildAppTheme(Brightness.dark),
        routerConfig: services<GoRouter>(),
      ),
    ),
  );
}
