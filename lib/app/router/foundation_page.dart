import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../design_system/components/status_view.dart';
import '../bootstrap/app_bloc.dart';

/// Deliberately unavailable without an explicit HTTPS configuration.
class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select((AppBloc bloc) => bloc.state);
    final ready = status == AppStatus.ready;
    return Scaffold(
      body: SafeArea(
        child: StatusView(
          message: ready ? 'GR8 — API not configured' : 'Starting GR8',
          loading: !ready,
          showBrand: true,
        ),
      ),
    );
  }
}
