import 'package:flutter_bloc/flutter_bloc.dart';

sealed class AppEvent {
  const AppEvent();
}

final class AppStarted extends AppEvent {
  const AppStarted();
}

enum AppStatus { initial, ready }

final class AppBloc extends Bloc<AppEvent, AppStatus> {
  AppBloc() : super(AppStatus.initial) {
    on<AppStarted>((event, emit) => emit(AppStatus.ready));
  }
}
