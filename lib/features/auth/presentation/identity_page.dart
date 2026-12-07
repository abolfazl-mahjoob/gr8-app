import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_assets.dart';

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
  bool _homeUnavailable = false;

  Future<void> _openHome() async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.https('gr8.academy', '/'),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      // A missing external handler is a recoverable UI error.
    }
    if (mounted) setState(() => _homeUnavailable = !opened);
  }

  void _switchPurpose(AuthPurpose purpose) {
    setState(() {
      _purpose = purpose;
      _homeUnavailable = false;
    });
  }

  String get _normalizedAddress {
    final input = _address.text;
    if (_channel == ContactChannel.email) return input;
    final digits = normalizeIdentityDigits(input.trim()).replaceAll(
      RegExp(r'[\s()-]'),
      '',
    );
    // The reference accepts Iranian domestic numbers; the API requires E.164.
    return RegExp(r'^09[0-9]{9}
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
    bloc.add(ChallengeRequested(_channel, _normalizedAddress, _purpose));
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
    AuthPurpose.login => 'ورود به GR8 Academy',
    AuthPurpose.register => 'ثبت‌نام در GR8 Academy',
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
      final colors = theme.colorScheme;
      final contactGlyph = _channel == ContactChannel.sms
          ? Gr8Glyph.smartphone
          : Gr8Glyph.mail;
      final heading = theme.textTheme.headlineSmall?.copyWith(
        fontSize: 24,
        height: 1.55,
        fontWeight: FontWeight.w700,
      );
      final muted = theme.textTheme.bodySmall?.copyWith(
        fontSize: 13,
        color: colors.onSurfaceVariant,
      );
      return IdentityLayout(
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('identity-home'),
                  onPressed: state.busy ? null : _openHome,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Gr8Icon(Gr8Glyph.arrowRight, size: 17),
                      const SizedBox(width: 8),
                      Text('بازگشت به خانه', style: theme.textTheme.labelLarge),
                    ],
                  ),
                ),
              ),
              if (_homeUnavailable)
                const IdentityNotice(
                  message: 'باز کردن سایت ممکن نبود. دوباره تلاش کنید.',
                  isError: true,
                ),
              const SizedBox(height: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(BrandMetrics.radiusMedium),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  child: Row(
                    children: [
                      Gr8Icon(Gr8Glyph.shieldCheck, size: 18, color: colors.primary),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'ورود امن با کد یک‌بارمصرف؛ بدون نیاز به رمز عبور',
                          style: muted?.copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              IdentityProgress(step: challenge ? 2 : 1),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IdentityFormIcon(
                  glyph: challenge || locked ? Gr8Glyph.lock : contactGlyph,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                locked
                    ? 'دسترسی موقتاً بسته است'
                    : challenge
                    ? 'کد تأیید'
                    : _purposeTitle,
                style: heading,
              ),
              const SizedBox(height: 8),
              Text(
                locked
                    ? 'نشست خود را بررسی کنید یا دسترسی این دستگاه را پاک کنید.'
                    : challenge
                    ? 'کد شش‌رقمی ارسال‌شده را وارد کنید.'
                    : _purpose == AuthPurpose.register
                    ? 'برای ثبت‌نام، شماره موبایل یا ایمیل خود را وارد کن.'
                    : _purpose == AuthPurpose.recover
                    ? 'برای بازیابی حساب، اطلاعات ورود خود را وارد کن.'
                    : 'با شماره موبایل یا ایمیل وارد شو.',
                style: muted,
              ),
              if (state.error case final error?) ...[
                const SizedBox(height: 12),
                IdentityNotice(
                  message: identityErrorMessage(error),
                  isError: true,
                ),
              ],
              if (state.remoteLogoutUnconfirmed) ...[
                const SizedBox(height: 12),
                const IdentityNotice(
                  message: 'از این دستگاه خارج شدید. پایان نشست در سرور تأیید نشده است.',
                ),
              ],
              const SizedBox(height: 16),
              if (locked) ...[
                FilledButton(
                  onPressed: state.busy ? null : () => bloc.add(const IdentityStarted()),
                  child: const Text('تلاش دوباره'),
                ),
                TextButton(
                  onPressed: state.busy ? null : () => bloc.add(const LogoutRequested()),
                  child: const Text('پاک کردن نشست این دستگاه'),
                ),
              ] else if (challenge) ...[
                IdentityField(
                  label: 'کد ۶ رقمی',
                  child: _IdentityOtpField(
                    controller: _code,
                    enabled: !state.busy,
                    onSubmitted: _verify,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (state.challengeExpiresAt case final expires?)
                      Text(_remaining(expires), style: muted),
                    TextButton(
                      key: const Key('identity-resend'),
                      onPressed: state.busy || resendWaiting
                          ? null
                          : () => bloc.add(const ChallengeResent()),
                      child: Text(
                        resendWaiting
                            ? '${(resendAt.difference(DateTime.now()).inMilliseconds / 1000).ceil()} ثانیه تا ارسال مجدد'
                            : 'دریافت دوباره کد',
                      ),
                    ),
                  ],
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _code,
                  builder: (context, value, child) => FilledButton(
                    key: const Key('identity-verify'),
                    onPressed: state.busy ||
                            !_hasTime(state.challengeExpiresAt) ||
                            value.text.length != 6
                        ? null
                        : _verify,
                    child: const _ActionLabel('تأیید و ادامه'),
                  ),
                ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => bloc.add(const ChallengeCancelled()),
                  child: const Text('ویرایش اطلاعات'),
                ),
              ] else ...[
                IdentityField(
                  label: _channel == ContactChannel.email
                      ? 'نشانی ایمیل'
                      : 'شماره موبایل',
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
                    style: theme.textTheme.labelLarge?.copyWith(fontSize: 16),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: _channel == ContactChannel.email
                          ? 'name@example.com'
                          : '09xxxxxxxxx',
                      suffixIcon: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Gr8Icon(contactGlyph, color: colors.onSurfaceVariant),
                      ),
                      constraints: const BoxConstraints(minHeight: 55),
                    ),
                    maxLength: 254,
                    onSubmitted: (_) => _request(),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _channel == ContactChannel.sms
                      ? 'شماره موبایل را با ۰۹ یا کد کشور وارد کن.'
                      : 'کد تأیید به نشانی ایمیل واردشده ارسال می‌شود.',
                  style: muted,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('identity-request'),
                  onPressed: state.busy ? null : _request,
                  child: const _ActionLabel('دریافت کد'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _purpose == AuthPurpose.login
                          ? 'اولین باره اینجایی؟'
                          : 'قبلاً حساب داری؟',
                      style: muted,
                    ),
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () => _switchPurpose(
                              _purpose == AuthPurpose.login
                                  ? AuthPurpose.register
                                  : AuthPurpose.login,
                            ),
                      child: Text(
                        _purpose == AuthPurpose.login ? 'ثبت‌نام' : 'ورود',
                        style: const TextStyle(decoration: TextDecoration.underline),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () => setState(() {
                              _channel = _channel == ContactChannel.sms
                                  ? ContactChannel.email
                                  : ContactChannel.sms;
                              _address.clear();
                            }),
                      child: Text(
                        _channel == ContactChannel.sms ? 'ورود با ایمیل' : 'ورود با موبایل',
                      ),
                    ),
                    if (_purpose == AuthPurpose.login)
                      TextButton(
                        onPressed: state.busy ? null : () => _switchPurpose(AuthPurpose.recover),
                        child: const Text('بازیابی حساب'),
                      ),
                  ],
                ),
              ],
              if (state.busy) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      );
    },
  );
}
).hasMatch(digits)
        ? '+98${digits.substring(1)}'
        : digits;
  }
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


class _ActionLabel extends StatelessWidget {
  const _ActionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(child: Text(label, textAlign: TextAlign.center)),
      const SizedBox(width: 8),
      const Gr8Icon(Gr8Glyph.arrowLeft, size: 18),
    ],
  );
}

/// One accessible native input, six visual cells. The real field owns
/// keyboard input, autofill, selection, normalization and paste.
class _IdentityOtpField extends StatefulWidget {
  const _IdentityOtpField({
    required this.controller,
    required this.enabled,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmitted;

  @override
  State<_IdentityOtpField> createState() => _IdentityOtpFieldState();
}

class _IdentityOtpFieldState extends State<_IdentityOtpField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Stack(
      children: [
        ExcludeSemantics(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.controller,
            builder: (context, value, child) => Row(
              children: [
                for (var index = 0; index < 6; index++) ...[
                  if (index > 0) const SizedBox(width: 5),
                  Expanded(
                    child: Container(
                      key: ValueKey('identity-otp-cell-$index'),
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                        border: Border.all(
                          color: _focus.hasFocus && index == value.text.length
                              ? colors.primary
                              : colors.outlineVariant,
                          width: _focus.hasFocus && index == value.text.length ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        index < value.text.length ? value.text[index] : '·',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          fontFamily: BrandAssets.enabled ? BrandAssets.numberFamily : null,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: TextField(
            key: const Key('identity-code'),
            controller: widget.controller,
            focusNode: _focus,
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              TextInputFormatter.withFunction(
                (oldValue, newValue) => newValue.copyWith(
                  text: normalizeIdentityDigits(newValue.text),
                ),
              ),
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            autocorrect: false,
            enableSuggestions: false,
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: Colors.transparent),
            cursorColor: Colors.transparent,
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            onSubmitted: (_) => widget.onSubmitted(),
          ),
        ),
      ],
    );
  }
}
