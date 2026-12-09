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
    this.resendAvailableAt,
    this.devices,
    this.remoteLogoutUnconfirmed = false,
  });

  final IdentityStage stage;
  final bool busy;
  final IdentityError? error;
  final DateTime? challengeExpiresAt;
  final DateTime? resendAvailableAt;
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
  const IdentityResumed({this.preserveRoute = false});

  final bool preserveRoute;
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
  IdentityBloc(
    IdentityRepository? repository, {
    Future<void> Function()? onLogout,
  }) : _repository = repository,
       _onLogout = onLogout,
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
  final Future<void> Function()? _onLogout;
  ChallengeTicket? _ticket;
  DateTime? _resendAt;

  // The current public contract documents a 60-second retry interval.
  // The server remains the authority for actual rate limiting.
  void _startResendCooldown() {
    _resendAt = DateTime.now().add(const Duration(seconds: 60));
  }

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
          // Windows already excludes the window from capture. A successful
          // recheck must not tear down the current route or its grant.
          if (!event.preserveRoute) {
            emit(const IdentityState(IdentityStage.loading));
          }
          try {
            await repository.validate();
          } on IdentityFailure {
            rethrow;
          } catch (_) {
            emit(
              const IdentityState(
                IdentityStage.locked,
                error: IdentityError.unavailable,
              ),
            );
            return;
          }
          if (!event.preserveRoute) {
            emit(const IdentityState(IdentityStage.signedIn));
          }
        case ChallengeRequested():
          if (state.stage != IdentityStage.signedOut) return;
          emit(const IdentityState(IdentityStage.signedOut, busy: true));
          final intent = AuthIntent(
            channel: event.channel,
            address: event.address,
            purpose: event.purpose,
          );
          _ticket = await repository.requestChallenge(intent);
          _startResendCooldown();
          emit(
            IdentityState(
              IdentityStage.challenge,
              challengeExpiresAt: _ticket!.expiresAt,
              resendAvailableAt: _resendAt,
            ),
          );
        case ChallengeResent():
          final ticket = _ticket;
          if (state.stage != IdentityStage.challenge || ticket == null) return;
          if (_resendAt?.isAfter(DateTime.now()) == true) return;
          emit(
            IdentityState(
              IdentityStage.challenge,
              busy: true,
              challengeExpiresAt: ticket.expiresAt,
              resendAvailableAt: _resendAt,
            ),
          );
          _ticket = null;
          try {
            _ticket = await repository.requestChallenge(ticket.intent);
          } on IdentityFailure catch (failure) {
            if (failure.kind == IdentityError.rateLimited) {
              _ticket = ticket;
              _startResendCooldown();
            }
            rethrow;
          }
          _startResendCooldown();
          emit(
            IdentityState(
              IdentityStage.challenge,
              challengeExpiresAt: _ticket!.expiresAt,
              resendAvailableAt: _resendAt,
            ),
          );
        case ChallengeCancelled():
          if (state.stage != IdentityStage.challenge) return;
          await repository.cancelChallenge();
          _ticket = null;
          _resendAt = null;
          emit(const IdentityState(IdentityStage.signedOut));
        case CodeSubmitted():
          final ticket = _ticket;
          if (state.stage != IdentityStage.challenge || ticket == null) return;
          emit(
            IdentityState(
              IdentityStage.challenge,
              busy: true,
              challengeExpiresAt: ticket.expiresAt,
              resendAvailableAt: _resendAt,
            ),
          );
          await repository.verifyChallenge(ticket, event.code);
          _ticket = null;
          _resendAt = null;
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
          _resendAt = null;
          emit(const IdentityState(IdentityStage.loading));
          await _onLogout?.call();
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
              resendAvailableAt: _resendAt,
            ),
          );
        }
      } else if (repository.identity != null) {
        emit(
          IdentityState(
            stage == IdentityStage.signedIn && event is! IdentityResumed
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
