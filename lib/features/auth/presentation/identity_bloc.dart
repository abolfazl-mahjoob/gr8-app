import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/identity_repository.dart';
import '../domain/identity.dart';

enum IdentityStage {
  unconfigured,
  loading,
  signedOut,
  challenge,
  signedIn,
  locked,
}

final class IdentityState {
  const IdentityState(
    this.stage, {
    this.busy = false,
    this.error,
    this.challengeExpiresAt,
    this.devices,
    this.remoteLogoutUnconfirmed = false,
  });

  final IdentityStage stage;
  final bool busy;
  final IdentityError? error;
  final DateTime? challengeExpiresAt;
  final DeviceSessions? devices;
  final bool remoteLogoutUnconfirmed;
}

sealed class IdentityEvent {
  const IdentityEvent();
}

final class IdentityStarted extends IdentityEvent {
  const IdentityStarted();
}

final class IdentityResumed extends IdentityEvent {
  const IdentityResumed();
}

final class ChallengeRequested extends IdentityEvent {
  const ChallengeRequested(this.channel, this.address, this.purpose);

  final ContactChannel channel;
  final String address;
  final AuthPurpose purpose;
}

final class ChallengeResent extends IdentityEvent {
  const ChallengeResent();
}

final class ChallengeCancelled extends IdentityEvent {
  const ChallengeCancelled();
}

final class CodeSubmitted extends IdentityEvent {
  const CodeSubmitted(this.code);

  final String code;
}

final class DevicesRequested extends IdentityEvent {
  const DevicesRequested();
}

final class DeviceRevoked extends IdentityEvent {
  const DeviceRevoked(this.mode, this.target);

  final RevocationMode mode;
  final String target;
}

final class LogoutRequested extends IdentityEvent {
  const LogoutRequested({this.all = false});

  final bool all;
}

/// UI state never carries access/refresh tokens, OTP or contact addresses.
/// All event types share one sequential handler to avoid stale transitions.
final class IdentityBloc extends Bloc<IdentityEvent, IdentityState> {
  IdentityBloc(IdentityRepository? repository)
    : _repository = repository,
      super(
        IdentityState(
          repository == null
              ? IdentityStage.unconfigured
              : IdentityStage.loading,
        ),
      ) {
    on<IdentityEvent>(
      _handle,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
  }

  final IdentityRepository? _repository;
  ChallengeTicket? _ticket;

  Future<void> _handle(IdentityEvent event, Emitter<IdentityState> emit) async {
    final repository = _repository;
    if (repository == null) return;
    try {
      switch (event) {
        case IdentityStarted():
          if (state.stage != IdentityStage.loading &&
              state.stage != IdentityStage.locked) {
            return;
          }
          emit(const IdentityState(IdentityStage.loading));
          final identity = repository.identity == null
              ? await repository.restore()
              : await repository.validate();
          emit(
            IdentityState(
              identity == null
                  ? IdentityStage.signedOut
                  : IdentityStage.signedIn,
            ),
          );
        case IdentityResumed():
          if (state.stage != IdentityStage.signedIn) return;
          emit(const IdentityState(IdentityStage.loading));
          await repository.validate();
          emit(const IdentityState(IdentityStage.signedIn));
        case ChallengeRequested():
          if (state.stage != IdentityStage.signedOut) return;
          emit(const IdentityState(IdentityStage.signedOut, busy: true));
          final intent = AuthIntent(
            channel: event.channel,
            address: event.address,
            purpose: event.purpose,
          );
          _ticket = await repository.requestChallenge(intent);
          emit(
            IdentityState(
              IdentityStage.challenge,
              challengeExpiresAt: _ticket!.expiresAt,
            ),
          );
        case ChallengeResent():
          final ticket = _ticket;
          if (state.stage != IdentityStage.challenge || ticket == null) return;
          emit(
            IdentityState(
              IdentityStage.challenge,
              busy: true,
              challengeExpiresAt: ticket.expiresAt,
            ),
          );
          _ticket = null;
          _ticket = await repository.requestChallenge(ticket.intent);
          emit(
            IdentityState(
              IdentityStage.challenge,
              challengeExpiresAt: _ticket!.expiresAt,
            ),
          );
        case ChallengeCancelled():
          if (state.stage != IdentityStage.challenge) return;
          await repository.cancelChallenge();
          _ticket = null;
          emit(const IdentityState(IdentityStage.signedOut));
        case CodeSubmitted():
          final ticket = _ticket;
          if (state.stage != IdentityStage.challenge || ticket == null) return;
          emit(
            IdentityState(
              IdentityStage.challenge,
              busy: true,
              challengeExpiresAt: ticket.expiresAt,
            ),
          );
          await repository.verifyChallenge(ticket, event.code);
          _ticket = null;
          emit(const IdentityState(IdentityStage.signedIn));
        case DevicesRequested():
          if (state.stage != IdentityStage.signedIn) return;
          emit(
            IdentityState(
              IdentityStage.signedIn,
              busy: true,
              devices: state.devices,
            ),
          );
          final devices = await repository.listSessions();
          emit(IdentityState(IdentityStage.signedIn, devices: devices));
        case DeviceRevoked():
          if (state.stage != IdentityStage.signedIn) return;
          emit(
            IdentityState(
              IdentityStage.signedIn,
              busy: true,
              devices: state.devices,
            ),
          );
          await repository.revokeOther(event.mode, event.target);
          final devices = await repository.listSessions();
          emit(IdentityState(IdentityStage.signedIn, devices: devices));
        case LogoutRequested():
          _ticket = null;
          emit(const IdentityState(IdentityStage.loading));
          final confirmed = await repository.logout(all: event.all);
          emit(
            IdentityState(
              IdentityStage.signedOut,
              remoteLogoutUnconfirmed: !confirmed,
            ),
          );
      }
    } on IdentityFailure catch (failure) {
      final stage = state.stage;
      if (failure.kind == IdentityError.storage) {
        _ticket = null;
        emit(IdentityState(IdentityStage.locked, error: failure.kind));
      } else if (stage == IdentityStage.challenge && _ticket != null) {
        if (failure.kind == IdentityError.expired ||
            failure.kind == IdentityError.invalidResponse ||
            failure.kind == IdentityError.unavailable) {
          _ticket = null;
          emit(IdentityState(IdentityStage.signedOut, error: failure.kind));
        } else {
          emit(
            IdentityState(
              IdentityStage.challenge,
              error: failure.kind,
              challengeExpiresAt: _ticket!.expiresAt,
            ),
          );
        }
      } else if (repository.identity != null) {
        emit(
          IdentityState(
            stage == IdentityStage.signedIn
                ? IdentityStage.signedIn
                : IdentityStage.locked,
            error: failure.kind,
            devices: state.devices,
          ),
        );
      } else {
        _ticket = null;
        emit(IdentityState(IdentityStage.signedOut, error: failure.kind));
      }
    }
  }
}
