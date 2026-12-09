import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../design_system/components/gr8_brand_mark.dart';
import '../../design_system/theme/app_theme.dart';
import 'windows_capture_lease.dart';

/// The learner router and identity UI do not mount until Windows protection
/// has been proved. A runtime acquisition failure returns to the same gate.
class WindowsSecurityGate extends StatefulWidget {
  const WindowsSecurityGate({
    required this.child,
    this.windows,
    this.check = WindowsCaptureLease.preflight,
    super.key,
  });

  final Widget child;
  final bool? windows;
  final Future<bool> Function() check;

  @override
  State<WindowsSecurityGate> createState() => _WindowsSecurityGateState();
}

class _WindowsSecurityGateState extends State<WindowsSecurityGate>
    with WidgetsBindingObserver {
  late final bool _windows;
  bool _admitted = false;
  bool _checking = true;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _windows = widget.windows ?? Platform.isWindows;
    if (!_windows) return;
    WidgetsBinding.instance.addObserver(this);
    WindowsCaptureLease.securityFailures.addListener(_block);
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

  Future<void> _check() async {
    final revision = ++_revision;
    setState(() => _checking = true);
    var admitted = false;
    try {
      admitted = await widget.check();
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
    if (_admitted && state == AppLifecycleState.resumed) {
      unawaited(_revalidate());
    }
  }

  Future<void> _revalidate() async {
    final revision = _revision;
    var valid = false;
    try {
      valid = await widget.check();
    } catch (_) {
      // A failure closes the learner gate.
    }
    if (mounted && revision == _revision && !valid) _block();
  }

  @override
  void dispose() {
    if (_windows) {
      WidgetsBinding.instance.removeObserver(this);
      WindowsCaptureLease.securityFailures.removeListener(_block);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_windows || _admitted) return widget.child;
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
                      const Text(
                        'برای حفاظت از محتوای آموزشی، ورود تا تأیید امنیت دستگاه ممکن نیست. ویندوز ۱۰ نسخه ۲۰۰۴ یا جدیدتر لازم است. سیستم‌عامل را به‌روزرسانی کنید یا دوباره تلاش کنید.',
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
