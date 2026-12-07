import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/app/bootstrap/app_bloc.dart';

void main() {
  test('startup transitions from initial to ready', () async {
    final bloc = AppBloc();
    addTearDown(bloc.close);
    expect(bloc.state, AppStatus.initial);
    final states = expectLater(bloc.stream, emits(AppStatus.ready));
    bloc.add(const AppStarted());
    await states;
    expect(bloc.state, AppStatus.ready);
  });
}
