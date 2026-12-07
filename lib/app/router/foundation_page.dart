import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../design_system/components/status_view.dart';
import '../bootstrap/app_bloc.dart';

/// Development entry point; not a product screen.
class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select((AppBloc bloc) => bloc.state);
    final ready = status == AppStatus.ready;
    return Scaffold(
      body: SafeArea(
        child: StatusView(
          message: ready ? 'GR8' : 'Starting GR8',
          loading: !ready,
        ),
      ),
    );
  }
}
