import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design_system/components/status_view.dart';
import '../../../design_system/tokens/brand_metrics.dart';
import '../domain/identity.dart';
import 'identity_bloc.dart';

String identityErrorMessage(IdentityError error) => switch (error) {
  IdentityError.denied => 'The request was not authorized. Check your code.',
  IdentityError.invalidInput => 'Check the details and try again.',
  IdentityError.rateLimited => 'Too many requests. Please try again later.',
  IdentityError.unavailable => 'Unable to reach the identity service.',
  IdentityError.invalidResponse => 'The identity service response was invalid.',
  IdentityError.storage => 'Secure storage is unavailable. Access is locked.',
  IdentityError.expired => 'The code or session has expired.',
};

/// Functional candidate using the shared theme. Visual reference acceptance
/// and localized production copy remain separate evidence.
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
    context.read<IdentityBloc>().add(
      ChallengeRequested(_channel, _address.text, _purpose),
    );
  }

  void _verify() {
    final code = _code.text;
    _code.clear();
    context.read<IdentityBloc>().add(CodeSubmitted(code));
  }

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
      if (state.stage == IdentityStage.loading) {
        return const Scaffold(
          body: SafeArea(
            child: StatusView(message: 'Checking session', loading: true),
          ),
        );
      }
      final challenge = state.stage == IdentityStage.challenge;
      final locked = state.stage == IdentityStage.locked;
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(BrandMetrics.spaceLarge),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AutofillGroup(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'GR8',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: BrandMetrics.spaceLarge),
                      Text(
                        locked
                            ? 'Session locked'
                            : challenge
                            ? 'Enter verification code'
                            : 'Welcome to GR8',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (state.error case final error?) ...[
                        const SizedBox(height: BrandMetrics.spaceMedium),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            identityErrorMessage(error),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                      if (state.remoteLogoutUnconfirmed)
                        const Text(
                          'Signed out on this device. Remote revocation was '
                          'not confirmed.',
                        ),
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
                        const Text(
                          'If eligible, you will receive a six-digit code.',
                        ),
                        const SizedBox(height: BrandMetrics.spaceMedium),
                        TextField(
                          key: const Key('identity-code'),
                          controller: _code,
                          enabled: !state.busy,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 6,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: const InputDecoration(labelText: 'Code'),
                          onSubmitted: (_) => _verify(),
                        ),
                        FilledButton(
                          key: const Key('identity-verify'),
                          onPressed: state.busy ? null : _verify,
                          child: const Text('Verify'),
                        ),
                        TextButton(
                          onPressed: state.busy
                              ? null
                              : () => bloc.add(const ChallengeResent()),
                          child: const Text('Request a new code'),
                        ),
                        TextButton(
                          onPressed: state.busy
                              ? null
                              : () => bloc.add(const ChallengeCancelled()),
                          child: const Text('Change contact or purpose'),
                        ),
                      ] else ...[
                        DropdownButton<AuthPurpose>(
                          value: _purpose,
                          isExpanded: true,
                          onChanged: state.busy
                              ? null
                              : (value) => setState(() => _purpose = value!),
                          items: const [
                            DropdownMenuItem(
                              value: AuthPurpose.login,
                              child: Text('Sign in'),
                            ),
                            DropdownMenuItem(
                              value: AuthPurpose.register,
                              child: Text('Create account'),
                            ),
                            DropdownMenuItem(
                              value: AuthPurpose.recover,
                              child: Text('Recover account'),
                            ),
                          ],
                        ),
                        const SizedBox(height: BrandMetrics.spaceMedium),
                        SegmentedButton<ContactChannel>(
                          segments: const [
                            ButtonSegment(
                              value: ContactChannel.email,
                              label: Text('Email'),
                            ),
                            ButtonSegment(
                              value: ContactChannel.sms,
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
                          decoration: InputDecoration(
                            labelText: _channel == ContactChannel.email
                                ? 'Email'
                                : 'Phone with country code',
                          ),
                          onSubmitted: (_) => _request(),
                        ),
                        const SizedBox(height: BrandMetrics.spaceMedium),
                        FilledButton(
                          key: const Key('identity-request'),
                          onPressed: state.busy ? null : _request,
                          child: const Text('Request code'),
                        ),
                      ],
                      if (state.busy) ...[
                        const SizedBox(height: BrandMetrics.spaceMedium),
                        const LinearProgressIndicator(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
