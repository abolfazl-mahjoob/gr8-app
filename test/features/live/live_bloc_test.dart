import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/live/domain/live.dart';
import 'package:gr8_app/features/live/presentation/live_bloc.dart';

import 'live_fixture.dart';

void main() {
  test('denied lesson never opens a room', () async {
    final room = FixtureRoom();
    final bloc = LiveBloc(LiveLibrary(denied: true), room, liveLesson);
    await bloc.start();
    expect(bloc.state.stage, LiveStage.blocked);
    expect(room.authorizations, 0);
    await bloc.close();
    await room.close();
  });

  test('muted admission, capability gating and revocation', () async {
    final room = FixtureRoom();
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    expect(bloc.session, isNull);
    await bloc.join();
    expect(room.joins, 1);
    expect(bloc.state.snapshot?.microphone, isFalse);
    expect(bloc.session, same(room));
    await bloc.perform((
      kind: LiveCommandKind.camera,
      enabled: true,
      value: '',
    ));
    expect(room.commands, isEmpty);
    await bloc.perform((kind: LiveCommandKind.hand, enabled: true, value: ''));
    expect(room.commands, hasLength(1));
    room.revoked.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.stage, LiveStage.blocked);
    expect(bloc.session, isNull);
    await bloc.close();
    expect(room.closes, 1);
  });

  test('normal release completes and late commands are rejected', () async {
    final room = FixtureRoom()..closeGate = Completer<void>();
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    await bloc.join();
    final release = bloc.block();
    expect(bloc.state.stage, LiveStage.blocked);
    expect(bloc.session, isNull);
    expect(room.closes, 1);
    expect(room.closeFinished, isFalse);
    await bloc.perform((kind: LiveCommandKind.hand, enabled: true, value: ''));
    expect(room.commands, isEmpty);
    room.closeGate!.complete();
    await release;
    expect(room.closeFinished, isTrue);
    await bloc.close();
    expect(room.closes, 1);
  });

  test('unsafe admission is terminal', () async {
    final room = FixtureRoom()..unsafe = true;
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    await bloc.join();
    expect(bloc.state.stage, LiveStage.blocked);
    expect(bloc.session, isNull);
    await bloc.close();
    expect(room.closes, 1);
  });

  test('waiting does not join and reconnect hides media', () async {
    final room = FixtureRoom()..waiting = true;
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    await bloc.join();
    expect(room.joins, 0);
    room.waiting = false;
    await bloc.refresh();
    await bloc.join();
    room.events.add(room.snapshot(LivePhase.reconnecting));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.session, isNull);
    await bloc.perform((kind: LiveCommandKind.hand, enabled: true, value: ''));
    expect(room.commands, isEmpty);
    room.events.add(room.snapshot(LivePhase.connected));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.session, same(room));
    room.events.add(room.snapshot(LivePhase.ended));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.stage, LiveStage.ended);
    await bloc.close();
    expect(room.closes, 1);
  });

  test('mismatched room clears admitted media', () async {
    final room = FixtureRoom();
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    await bloc.join();
    room.events.add(room.snapshot(LivePhase.connected, roomId: 'wrong'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.stage, LiveStage.blocked);
    expect(bloc.session, isNull);
    await bloc.close();
  });
}
