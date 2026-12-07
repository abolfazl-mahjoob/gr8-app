import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/bootstrap/dependencies.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      const ['Lucide'],
      await rootBundle.loadString('licenses/lucide.txt'),
    );
  });
  configureDependencies();
  runApp(const Gr8App());
}
