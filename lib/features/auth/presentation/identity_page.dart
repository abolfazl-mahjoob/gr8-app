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
  IdentityError.rateLimited =>
    'تعداد درخواست‌ها زیاد است. کمی بعد دوباره تلاش کنید.',
  IdentityError.unavailable => 'ارتباط با سرویس ورود برقرار نشد.',
  IdentityError.invalidResponse => 'پاسخ سرویس ورود معتبر نبود.',
  IdentityError.storage =>
    'ذخیره‌سازی امن در دسترس نیست. دسترسی موقتاً بسته شد.',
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
  ContactChannel _channel = ContactChannel.sms;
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
        !RegExp(r'^[0-9]{6}$').hasMatch(_code.text)) {
      return;
    }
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
    AuthPurpose.login => 'به GR8 Academy خوش آمدید',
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
      final resendAt = state.resendAvailableAt;
      final resendWaiting =
          resendAt != null && resendAt.isAfter(DateTime.now());
      return IdentityLayout(
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                locked
                    ? 'دسترسی موقتاً بسته است'
                    : challenge
                    ? 'کد تأیید را وارد کنید'
                    : _purposeTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 24,
                  height: 1.7,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                locked
                    ? 'نشست خود را بررسی کنید یا دسترسی این دستگاه را پاک کنید.'
                    : challenge
                    ? 'در صورت امکان، کد شش‌رقمی برای شما ارسال می‌شود.'
                    : 'با کد یک‌بارمصرف وارد شوید؛ بدون نیاز به رمز عبور.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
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
                  message:
                      'از این دستگاه خارج شدید. پایان نشست در سرور '
                      'تأیید نشده است.',
                ),
              ],
              const SizedBox(height: 9),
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
                IdentityField(
                  label: 'کد شش‌رقمی',
                  child: TextField(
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
                    textAlign: TextAlign.start,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.labelLarge,
                    decoration: const InputDecoration(counterText: ''),
                    onSubmitted: (_) => _verify(),
                  ),
                ),
                const SizedBox(height: 9),
                if (state.challengeExpiresAt case final expires?) ...[
                  Text(
                    _remaining(expires),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 9),
                ],
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _code,
                  builder: (context, value, child) => FilledButton(
                    key: const Key('identity-verify'),
                    onPressed:
                        state.busy ||
                            !_hasTime(state.challengeExpiresAt) ||
                            value.text.length != 6
                        ? null
                        : _verify,
                    child: const Text('تأیید و ادامه'),
                  ),
                ),
                const SizedBox(height: 9),
                OutlinedButton(
                  key: const Key('identity-resend'),
                  onPressed: state.busy || resendWaiting
                      ? null
                      : () => bloc.add(const ChallengeResent()),
                  child: Text(
                    resendWaiting
                        ? 'ارسال مجدد تا ${(resendAt.difference(DateTime.now()).inMilliseconds / 1000).ceil()} ثانیه دیگر'
                        : 'دریافت کد جدید',
                  ),
                ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeCancelled()),
                  child: const Text('ویرایش اطلاعات ورود'),
                ),
              ] else ...[
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: BrandMetrics.spaceSmall,
                  runSpacing: BrandMetrics.spaceSmall,
                  children: [
                    for (final channel in ContactChannel.values)
                      ChoiceChip(
                        label: Text(
                          channel == ContactChannel.sms ? 'موبایل' : 'ایمیل',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: _channel == channel
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        selected: _channel == channel,
                        showCheckmark: false,
                        onSelected: state.busy
                            ? null
                            : (selected) {
                                if (!selected || _channel == channel) return;
                                setState(() {
                                  _channel = channel;
                                  _address.clear();
                                });
                              },
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                IdentityField(
                  label: _channel == ContactChannel.email
                      ? 'نشانی ایمیل'
                      : 'شماره موبایل با کد کشور',
                  child: TextField(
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
                    textAlign: TextAlign.start,
                    style: theme.textTheme.labelLarge,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: _channel == ContactChannel.email
                          ? 'name@example.com'
                          : '+98…',
                    ),
                    maxLength: 254,
                    onSubmitted: (_) => _request(),
                  ),
                ),
                const SizedBox(height: 9),
                FilledButton(
                  key: const Key('identity-request'),
                  onPressed: state.busy ? null : _request,
                  child: const Text('دریافت کد'),
                ),
                const SizedBox(height: 9),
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
                        : () => setState(() => _purpose = AuthPurpose.register),
                    child: const Text('ثبت‌نام'),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => setState(() => _purpose = AuthPurpose.recover),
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
