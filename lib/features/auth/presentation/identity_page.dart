import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design_system/components/status_view.dart';
import '../../../design_system/tokens/brand_metrics.dart';
import '../domain/identity.dart';
import 'identity_bloc.dart';
import 'identity_layout.dart';

String identityErrorMessage(IdentityError error) => switch (error) {
  IdentityError.denied => 'The request was not authorized. Check your code.',
  IdentityError.invalidInput => 'Check the details and try again.',
  IdentityError.rateLimited => 'Too many requests. Please try again later.',
  IdentityError.unavailable => 'Unable to reach the identity service.',
  IdentityError.invalidResponse => 'The identity service response was invalid.',
  IdentityError.storage => 'Secure storage is unavailable. Access is locked.',
  IdentityError.expired => 'The code or session has expired.',
};

class IdentityPage extends StatefulWidget {
  const IdentityPage({super.key});

  @override
  State<IdentityPage> createState() => _IdentityPageState();
}

class _IdentityPageState extends State<IdentityPage> {
  final _address = TextEditingController();
  final _code = TextEditingController();
  ContactChannel _channel = ContactChannel.email;
  AuthPurpose _purpose = AuthPurpose.login;

  @override
  void dispose() {
    _address.dispose();
    _code.dispose();
    super.dispose();
  }

  void _request() {
    final bloc = context.read<IdentityBloc>();
    if (bloc.state.busy) return;
    FocusScope.of(context).unfocus();
    bloc.add(ChallengeRequested(_channel, _address.text, _purpose));
  }

  void _verify() {
    final bloc = context.read<IdentityBloc>();
    if (bloc.state.busy || !RegExp(r'^[0-9]{6}$').hasMatch(_code.text)) return;
    final code = _code.text;
    _code.clear();
    FocusScope.of(context).unfocus();
    bloc.add(CodeSubmitted(code));
  }

  String get _purposeTitle => switch (_purpose) {
    AuthPurpose.login => 'Welcome back',
    AuthPurpose.register => 'Create your account',
    AuthPurpose.recover => 'Recover your account',
  };

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<IdentityBloc, IdentityState>(
    listener: (context, state) {
      if (state.stage != IdentityStage.challenge) _code.clear();
      if (state.stage == IdentityStage.signedIn) _address.clear();
    },
    builder: (context, state) {
      final bloc = context.read<IdentityBloc>();
      final theme = Theme.of(context);
      if (state.stage == IdentityStage.loading) {
        return const Scaffold(
          body: SafeArea(
            child: StatusView(message: 'Checking session', loading: true),
          ),
        );
      }
      final challenge = state.stage == IdentityStage.challenge;
      final locked = state.stage == IdentityStage.locked;
      return IdentityLayout(
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    locked
                        ? Icons.lock_outline
                        : challenge
                        ? Icons.verified_user_outlined
                        : Icons.person_outline,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: BrandMetrics.spaceSmall),
                  Expanded(
                    child: Text(
                      locked
                          ? 'ACCOUNT SECURITY'
                          : challenge
                          ? 'STEP 2 OF 2'
                          : 'STEP 1 OF 2',
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BrandMetrics.spaceMedium),
              Text(
                locked
                    ? 'Session locked'
                    : challenge
                    ? 'Enter verification code'
                    : _purposeTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: BrandMetrics.spaceSmall),
              Text(
                locked
                    ? 'Verify your session or clear local access.'
                    : challenge
                    ? 'If eligible, you will receive a six-digit code.'
                    : 'Continue with a one-time code. No password needed.',
                style: theme.textTheme.bodyMedium,
              ),
              if (state.error case final error?) ...[
                const SizedBox(height: BrandMetrics.spaceMedium),
                IdentityNotice(
                  message: identityErrorMessage(error),
                  isError: true,
                ),
              ],
              if (state.remoteLogoutUnconfirmed) ...[
                const SizedBox(height: BrandMetrics.spaceMedium),
                const IdentityNotice(
                  message: 'Signed out on this device. Remote revocation was '
                      'not confirmed.',
                ),
              ],
              const SizedBox(height: BrandMetrics.spaceLarge),
              if (locked) ...[
                FilledButton(
                  onPressed: () => bloc.add(const IdentityStarted()),
                  child: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () => bloc.add(const LogoutRequested()),
                  child: const Text('Clear this session'),
                ),
              ] else if (challenge) ...[
                TextField(
                  key: const Key('identity-code'),
                  controller: _code,
                  enabled: !state.busy,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 6,
                  autocorrect: false,
                  enableSuggestions: false,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    letterSpacing: 8,
                  ),
                  decoration: const InputDecoration(labelText: 'Code'),
                  onSubmitted: (_) => _verify(),
                ),
                if (state.challengeExpiresAt case final expires?) ...[
                  Text(
                    'Code valid until ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(expires.toLocal()))}.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: BrandMetrics.spaceMedium),
                ],
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _code,
                  builder: (context, value, child) => FilledButton(
                    key: const Key('identity-verify'),
                    onPressed: state.busy || value.text.length != 6
                        ? null
                        : _verify,
                    child: const Text('Verify'),
                  ),
                ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeResent()),
                  child: const Text('Request a new code'),
                ),
                OutlinedButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeCancelled()),
                  child: const Text('Change contact or purpose'),
                ),
              ] else ...[
                SegmentedButton<ContactChannel>(
                  segments: const [
                    ButtonSegment(
                      value: ContactChannel.email,
                      icon: Icon(Icons.mail_outline),
                      label: Text('Email'),
                    ),
                    ButtonSegment(
                      value: ContactChannel.sms,
                      icon: Icon(Icons.phone_outlined),
                      label: Text('Phone'),
                    ),
                  ],
                  selected: {_channel},
                  onSelectionChanged: state.busy
                      ? null
                      : (selection) => setState(() {
                          _channel = selection.single;
                          _address.clear();
                        }),
                ),
                const SizedBox(height: BrandMetrics.spaceMedium),
                TextField(
                  key: const Key('identity-address'),
                  controller: _address,
                  enabled: !state.busy,
                  keyboardType: _channel == ContactChannel.email
                      ? TextInputType.emailAddress
                      : TextInputType.phone,
                  autofillHints: [
                    _channel == ContactChannel.email
                        ? AutofillHints.email
                        : AutofillHints.telephoneNumber,
                  ],
                  autocorrect: false,
                  enableSuggestions: false,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: _channel == ContactChannel.email
                        ? 'Email'
                        : 'Phone with country code',
                    prefixIcon: Icon(
                      _channel == ContactChannel.email
                          ? Icons.mail_outline
                          : Icons.phone_outlined,
                    ),
                  ),
                  onSubmitted: (_) => _request(),
                ),
                const SizedBox(height: BrandMetrics.spaceMedium),
                FilledButton(
                  key: const Key('identity-request'),
                  onPressed: state.busy ? null : _request,
                  child: const Text('Request code'),
                ),
                const SizedBox(height: BrandMetrics.spaceSmall),
                const Divider(),
                if (_purpose != AuthPurpose.login)
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(() => _purpose = AuthPurpose.login),
                    child: const Text('Back to sign in'),
                  )
                else ...[
                  OutlinedButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(
                            () => _purpose = AuthPurpose.register,
                          ),
                    child: const Text('Create account'),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(
                            () => _purpose = AuthPurpose.recover,
                          ),
                    child: const Text('Recover account'),
                  ),
                ],
              ],
              if (state.busy) ...[
                const SizedBox(height: BrandMetrics.spaceMedium),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      );
    },
  );
}
