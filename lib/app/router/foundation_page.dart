import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bootstrap/app_bloc.dart';

/// Development entry point; not a product screen.
class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select((AppBloc bloc) => bloc.state);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: status == AppStatus.ready
              ? Text('GR8', style: Theme.of(context).textTheme.displayMedium)
              : const CircularProgressIndicator(),
        ),
      ),
    );
  }
}
