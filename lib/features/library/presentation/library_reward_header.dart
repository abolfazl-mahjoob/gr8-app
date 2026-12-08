import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../auth/domain/identity.dart';
import '../../communication/domain/activity.dart';
import '../../communication/presentation/activity_bloc.dart';
import '../../gamification/presentation/game_components.dart';

/// Optional route-owned read of the existing activity projection. No cache,
/// local reward ledger, polling, or second wire contract.
class LibraryRewardHeader extends StatefulWidget {
  const LibraryRewardHeader({
    this.access,
    this.currentIdentity,
    this.identityChanges,
    super.key,
  });

  final ActivityAccess? access;
  final SessionIdentity? Function()? currentIdentity;
  final Stream<void>? identityChanges;

  @override
  State<LibraryRewardHeader> createState() => _LibraryRewardHeaderState();
}

class _LibraryRewardHeaderState extends State<LibraryRewardHeader>
    with WidgetsBindingObserver {
  ActivityBloc? _bloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final access = widget.access;
    final identity = widget.currentIdentity;
    if (access != null && identity != null) {
      final bloc = ActivityBloc(
        access,
        identity,
        identityChanges: widget.identityChanges,
      );
      _bloc = bloc;
      unawaited(bloc.start());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _bloc?.block(ActivityProblem.unavailable);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final bloc = _bloc;
    if (bloc != null) unawaited(bloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = _bloc;
    if (bloc == null) return const RewardHud();
    return BlocBuilder<ActivityBloc, ActivityState>(
      bloc: bloc,
      builder: (context, state) => RewardHud(
        rewards: state.snapshot?.rewards,
        onChallenges: () => context.go('/activity?section=challenges'),
        onShop: () => context.go('/activity?section=shop'),
      ),
    );
  }
}
