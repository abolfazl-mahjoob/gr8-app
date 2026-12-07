import 'package:get_it/get_it.dart';

import '../router/app_router.dart';

final services = GetIt.instance;

void configureDependencies() {
  services.registerLazySingleton(createRouter);
}
