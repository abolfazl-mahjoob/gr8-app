import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../design_system/theme/app_theme.dart';
import 'bootstrap/app_bloc.dart';
import 'bootstrap/dependencies.dart';

class Gr8App extends StatelessWidget {
  const Gr8App({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AppBloc()..add(const AppStarted()),
      child: MaterialApp.router(
        title: 'GR8',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        darkTheme: buildAppTheme(Brightness.dark),
        routerConfig: services<GoRouter>(),
      ),
    );
  }
}
