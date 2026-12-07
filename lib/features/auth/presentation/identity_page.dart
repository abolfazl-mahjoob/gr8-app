import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design_system/components/status_view.dart';
import '../../../design_system/tokens/brand_metrics.dart';
import '../domain/identity.dart';
import 'identity_bloc.dart';
import 'identity_layout.dart';

String identityErrorMessage(IdentityError error) => switch (error) {
  IdentityError.denied => 'درخواست تأیید نشد. اطلاعات یا کد را بررسی کنید.',
  IdentityError.invalidInput => 'اطلاعات واردشده را بررسی کنید.',
  IdentityError.rateLimited => 'تعداد درخواست‌ها زیاد است. کمی بعد دوباره تلاش کنید.',
  IdentityError.unavailable => 'ارتباط با سرویس ورود برقرار نشد.',
  IdentityError.invalidResponse => 'پاسخ سرویس ورود معتبر نبود.',
  IdentityError.storage => 'ذخیره‌سازی امن در دسترس نیست. دسترسی موقتاً بسته شد.',
  IdentityError.expired => 'اعتبار کد یا نشست به پایان رسیده است.',
};

class IdentityPage extends StatefulWidget {
  const IdentityPage({super.key});

  @override
  State<IdentityPage> createState() => _IdentityPageState();
}

class _IdentityPageState extends State<IdentityPage> {
  final _address = TextEditingController();
  final _code = TextEditingController();
  Timer? _clock;
  ContactChannel _channel = ContactChannel.email;
  AuthPurpose _purpose = AuthPurpose.login;

  @override
  void dispose() {
    _clock?.cancel();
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
    if (bloc.state.busy ||
        !_hasTime(bloc.state.challengeExpiresAt) ||
        !RegExp(r'^[0-9]{6}
    final code = _code.text;
    _code.clear();
    FocusScope.of(context).unfocus();
    bloc.add(CodeSubmitted(code));
  }

  bool _hasTime(DateTime? expires) =>
      expires != null && expires.isAfter(DateTime.now());

  void _updateClock(IdentityState state) {
    if (state.stage == IdentityStage.challenge) {
      _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else {
      _clock?.cancel();
      _clock = null;
    }
  }

  String _remaining(DateTime expires) {
    final milliseconds = expires.difference(DateTime.now()).inMilliseconds;
    final seconds = (milliseconds / 1000).ceil();
    if (seconds <= 0) return 'اعتبار کد تمام شده است.';
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return 'زمان باقی‌مانده: $minutes:$remainder';
  }

  String get _purposeTitle => switch (_purpose) {
    AuthPurpose.login => 'خوش برگشتید',
    AuthPurpose.register => 'حساب خود را بسازید',
    AuthPurpose.recover => 'بازیابی حساب',
  };

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<IdentityBloc, IdentityState>(
    listener: (context, state) {
      _updateClock(state);
      if (state.stage != IdentityStage.challenge) _code.clear();
      if (state.stage == IdentityStage.signedIn) _address.clear();
    },
    builder: (context, state) {
      final bloc = context.read<IdentityBloc>();
      final theme = Theme.of(context);
      if (state.stage == IdentityStage.loading) {
        return const Scaffold(
          body: SafeArea(
            child: StatusView(message: 'در حال بررسی نشست', loading: true),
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
                          ? 'امنیت حساب'
                          : challenge
                          ? 'مرحله ۲ از ۲'
                          : 'مرحله ۱ از ۲',
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BrandMetrics.spaceMedium),
              Text(
                locked
                    ? 'دسترسی موقتاً بسته است'
                    : challenge
                    ? 'کد تأیید را وارد کنید'
                    : _purposeTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: BrandMetrics.spaceSmall),
              Text(
                locked
                    ? 'نشست خود را بررسی کنید یا دسترسی این دستگاه را پاک کنید.'
                    : challenge
                    ? 'در صورت امکان، کد شش‌رقمی برای شما ارسال می‌شود.'
                    : 'با کد یک‌بارمصرف وارد شوید؛ بدون نیاز به رمز عبور.',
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
                  message: 'از این دستگاه خارج شدید. پایان نشست در سرور '
                      'تأیید نشده است.',
                ),
              ],
              const SizedBox(height: BrandMetrics.spaceLarge),
              if (locked) ...[
                FilledButton(
                  onPressed: () => bloc.add(const IdentityStarted()),
                  child: const Text('تلاش دوباره'),
                ),
                TextButton(
                  onPressed: () => bloc.add(const LogoutRequested()),
                  child: const Text('پاک کردن نشست این دستگاه'),
                ),
              ] else if (challenge) ...[
                TextField(
                  key: const Key('identity-code'),
                  controller: _code,
                  enabled: !state.busy,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    TextInputFormatter.withFunction(
                      (oldValue, newValue) => newValue.copyWith(
                        text: normalizeIdentityDigits(newValue.text),
                      ),
                    ),
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  maxLength: 6,
                  autocorrect: false,
                  enableSuggestions: false,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    letterSpacing: 8,
                  ),
                  decoration: const InputDecoration(labelText: 'کد شش‌رقمی'),
                  onSubmitted: (_) => _verify(),
                ),
                if (state.challengeExpiresAt case final expires?) ...[
                  Text(
                    _remaining(expires),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: BrandMetrics.spaceMedium),
                ],
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _code,
                  builder: (context, value, child) => FilledButton(
                    key: const Key('identity-verify'),
                    onPressed: state.busy ||
                            !_hasTime(state.challengeExpiresAt) ||
                            value.text.length != 6
                        ? null
                        : _verify,
                    child: const Text('تأیید کد'),
                  ),
                ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeResent()),
                  child: const Text('دریافت کد جدید'),
                ),
                OutlinedButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeCancelled()),
                  child: const Text('ویرایش اطلاعات ورود'),
                ),
              ] else ...[
                SegmentedButton<ContactChannel>(
                  segments: const [
                    ButtonSegment(
                      value: ContactChannel.email,
                      label: Text('ایمیل'),
                    ),
                    ButtonSegment(
                      value: ContactChannel.sms,
                      label: Text('موبایل'),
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
                        ? 'ایمیل'
                        : 'موبایل با کد کشور',
                    counterText: '',
                    hintText: _channel == ContactChannel.email
                        ? 'name@example.com'
                        : '+98…',
                    prefixIcon: Icon(
                      _channel == ContactChannel.email
                          ? Icons.mail_outline
                          : Icons.phone_outlined,
                    ),
                  ),
                  maxLength: 254,
                  onSubmitted: (_) => _request(),
                ),
                const SizedBox(height: BrandMetrics.spaceMedium),
                FilledButton(
                  key: const Key('identity-request'),
                  onPressed: state.busy ? null : _request,
                  child: const Text('دریافت کد'),
                ),
                const SizedBox(height: BrandMetrics.spaceSmall),
                const Divider(),
                if (_purpose != AuthPurpose.login)
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(() => _purpose = AuthPurpose.login),
                    child: const Text('بازگشت به ورود'),
                  )
                else ...[
                  OutlinedButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(
                            () => _purpose = AuthPurpose.register,
                          ),
                    child: const Text('ثبت‌نام'),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(
                            () => _purpose = AuthPurpose.recover,
                          ),
                    child: const Text('بازیابی حساب'),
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
).hasMatch(_code.text)) {
      return;
    }
    final code = _code.text;
    _code.clear();
    FocusScope.of(context).unfocus();
    bloc.add(CodeSubmitted(code));
  }

  String get _purposeTitle => switch (_purpose) {
    AuthPurpose.login => 'خوش برگشتید',
    AuthPurpose.register => 'حساب خود را بسازید',
    AuthPurpose.recover => 'بازیابی حساب',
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
            child: StatusView(message: 'در حال بررسی نشست', loading: true),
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
                          ? 'امنیت حساب'
                          : challenge
                          ? 'مرحله ۲ از ۲'
                          : 'مرحله ۱ از ۲',
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BrandMetrics.spaceMedium),
              Text(
                locked
                    ? 'دسترسی موقتاً بسته است'
                    : challenge
                    ? 'کد تأیید را وارد کنید'
                    : _purposeTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: BrandMetrics.spaceSmall),
              Text(
                locked
                    ? 'نشست خود را بررسی کنید یا دسترسی این دستگاه را پاک کنید.'
                    : challenge
                    ? 'در صورت امکان، کد شش‌رقمی برای شما ارسال می‌شود.'
                    : 'با کد یک‌بارمصرف وارد شوید؛ بدون نیاز به رمز عبور.',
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
                  message: 'از این دستگاه خارج شدید. پایان نشست در سرور '
                      'تأیید نشده است.',
                ),
              ],
              const SizedBox(height: BrandMetrics.spaceLarge),
              if (locked) ...[
                FilledButton(
                  onPressed: () => bloc.add(const IdentityStarted()),
                  child: const Text('تلاش دوباره'),
                ),
                TextButton(
                  onPressed: () => bloc.add(const LogoutRequested()),
                  child: const Text('پاک کردن نشست این دستگاه'),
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
                  decoration: const InputDecoration(labelText: 'کد شش‌رقمی'),
                  onSubmitted: (_) => _verify(),
                ),
                if (state.challengeExpiresAt case final expires?) ...[
                  Text(
                    'اعتبار کد تا ساعت ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(expires.toLocal()))}.',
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
                    child: const Text('تأیید کد'),
                  ),
                ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeResent()),
                  child: const Text('دریافت کد جدید'),
                ),
                OutlinedButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeCancelled()),
                  child: const Text('ویرایش اطلاعات ورود'),
                ),
              ] else ...[
                SegmentedButton<ContactChannel>(
                  segments: const [
                    ButtonSegment(
                      value: ContactChannel.email,
                      icon: Icon(Icons.mail_outline),
                      label: Text('ایمیل'),
                    ),
                    ButtonSegment(
                      value: ContactChannel.sms,
                      icon: Icon(Icons.phone_outlined),
                      label: Text('موبایل'),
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
                        ? 'ایمیل'
                        : 'شماره موبایل با کد کشور',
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
                  child: const Text('دریافت کد'),
                ),
                const SizedBox(height: BrandMetrics.spaceSmall),
                const Divider(),
                if (_purpose != AuthPurpose.login)
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(() => _purpose = AuthPurpose.login),
                    child: const Text('بازگشت به ورود'),
                  )
                else ...[
                  OutlinedButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(
                            () => _purpose = AuthPurpose.register,
                          ),
                    child: const Text('ثبت‌نام'),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(
                            () => _purpose = AuthPurpose.recover,
                          ),
                    child: const Text('بازیابی حساب'),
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
