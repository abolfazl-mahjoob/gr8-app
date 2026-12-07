import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/bootstrap/dependencies.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  runApp(const Gr8App());
}
