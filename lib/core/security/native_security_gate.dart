import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../design_system/components/gr8_brand_mark.dart';
import '../../design_system/theme/app_theme.dart';
import 'learner_lifecycle.dart';
import 'windows_capture_lease.dart';

/// Windows and Android require native window protection before learner UI
/// mounts. A failed native check returns to this same gate.
class NativeSecurityGate extends StatefulWidget {
  const NativeSecurityGate({
    required this.child,
    this.windows,
    this.android,
    this.check,
    super.key,
  });

  final Widget child;
  final bool? windows;
  final bool? android;
  final Future<bool> Function()? check;

  @override
  State<NativeSecurityGate> createState() => _NativeSecurityGateState();
}

class _NativeSecurityGateState extends State<NativeSecurityGate>
    with WidgetsBindingObserver {
  late final bool _windows;
  late final bool _android;
  bool get _required => _windows || _android;
  final _foreground = ForegroundReturn();
  bool _admitted = false;
  bool _checking = true;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _windows = widget.windows ?? Platform.isWindows;
    _android = widget.android ?? Platform.isAndroid;
    if (!_required) return;
    WidgetsBinding.instance.addObserver(this);
    if (_windows) WindowsCaptureLease.securityFailures.addListener(_block);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_check());
    });
  }

  void _block() {
    if (!mounted) return;
    _revision++;
    setState(() {
      _admitted = false;
      _checking = false;
    });
  }

  Future<bool> _nativeCheck() async {
    if (widget.check case final check?) return check();
    if (_windows) return WindowsCaptureLease.preflight(windows: true);
    // The Android activity sets FLAG_SECURE before Flutter attaches and
    // returns success only after verifying the native window flag.
    const channel = MethodChannel('gr8/content_protection');
    await channel.invokeMethod<void>('enable');
    return true;
  }

  Future<void> _check() async {
    final revision = ++_revision;
    setState(() => _checking = true);
    var admitted = false;
    try {
      admitted = await _nativeCheck();
    } catch (_) {
      // Unexpected native failure must not admit the learner router.
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _admitted = admitted;
      _checking = false;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_foreground.observe(state) && _admitted) {
      unawaited(_revalidate());
    }
  }

  Future<void> _revalidate() async {
    final revision = _revision;
    var valid = false;
    try {
      valid = await _nativeCheck();
    } catch (_) {
      // A failure closes the learner gate.
    }
    if (mounted && revision == _revision && !valid) _block();
  }

  @override
  void dispose() {
    if (_required) WidgetsBinding.instance.removeObserver(this);
    if (_windows) WindowsCaptureLease.securityFailures.removeListener(_block);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_required || _admitted) return widget.child;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      darkTheme: buildAppTheme(Brightness.dark),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Gr8BrandMark(symbol: true, width: 72),
                    const SizedBox(height: 24),
                    if (_checking)
                      const CircularProgressIndicator()
                    else
                      const Icon(Icons.shield_outlined, size: 44),
                    const SizedBox(height: 16),
                    Text(
                      _checking
                          ? 'در حال بررسی امنیت دستگاه'
                          : 'امکان تأیید امنیت دستگاه وجود ندارد',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (!_checking) ...[
                      const SizedBox(height: 12),
                      Text(
                        _windows
                            ? 'برای حفاظت از محتوای آموزشی، ورود تا تأیید امنیت دستگاه ممکن نیست. ویندوز ۱۰ نسخه ۲۰۰۴ یا جدیدتر لازم است. سیستم‌عامل را به‌روزرسانی کنید یا دوباره تلاش کنید.'
                            : 'برای حفاظت از محتوای آموزشی، ورود تا تأیید امنیت دستگاه ممکن نیست. دوباره تلاش کنید.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () => unawaited(_check()),
                        child: const Text('تلاش مجدد'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
