import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/discovery/domain/discovery.dart';
import 'package:gr8_app/features/discovery/presentation/discovery_bloc.dart';

class ControlledSource implements DiscoverySource {
  @override
  Future<DiscoveryCourseDetail> readCourse(String reference) async =>
      throw const DiscoveryFailure(DiscoveryError.unavailable);

  final requests =
      <
        ({
          DiscoveryQuery query,
          String? cursor,
          Completer<DiscoveryPageData> result,
        })
      >[];

  @override
  Future<DiscoveryPageData> read(DiscoveryQuery query, {String? cursor}) {
    final result = Completer<DiscoveryPageData>();
    requests.add((query: query, cursor: cursor, result: result));
    return result.future;
  }
}

DiscoveryEntry entry(String id, {DiscoveryKind kind = DiscoveryKind.course}) =>
    DiscoveryEntry(id: id, kind: kind, title: 'Title $id', summary: 'Summary');

const first = DiscoveryQuery(mode: DiscoveryMode.search, term: 'first');
const second = DiscoveryQuery(mode: DiscoveryMode.search, term: 'second');

void main() {
  test('latest request wins over slow older success or failure', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    addTearDown(bloc.close);
    final old = bloc.load(first);
    final current = bloc.load(second);
    source.requests[1].result.complete(
      DiscoveryPageData(entries: [entry('new')]),
    );
    await current;
    source.requests[0].result.completeError(
      const DiscoveryFailure(DiscoveryError.denied),
    );
    await old;
    expect(bloc.state.query, second);
    expect(bloc.state.entries.single.id, 'new');
    expect(bloc.state.stage, DiscoveryStage.ready);
  });

  test('paging deduplicates entries and preserves rows on failure', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    addTearDown(bloc.close);
    final initial = bloc.load(first);
    source.requests.single.result.complete(
      DiscoveryPageData(entries: [entry('a')], nextCursor: 'page-2'),
    );
    await initial;
    final paging = bloc.next();
    await bloc.next();
    expect(source.requests.length, 2);
    expect(source.requests[1].cursor, 'page-2');
    source.requests[1].result.completeError(
      const DiscoveryFailure(DiscoveryError.unavailable),
    );
    await paging;
    expect(bloc.state.entries.single.id, 'a');
    expect(bloc.state.pageError, DiscoveryError.unavailable);
    final retry = bloc.next();
    source.requests[2].result.complete(
      DiscoveryPageData(entries: [entry('a'), entry('b')]),
    );
    await retry;
    expect(bloc.state.entries.map((item) => item.id), ['a', 'b']);
    expect(bloc.state.nextCursor, isNull);
  });

  test('retained discovery rows never exceed 500 after a full page', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    addTearDown(bloc.close);
    DiscoveryPageData page(int start, int count) => DiscoveryPageData(
      entries: [
        for (var i = start; i < start + count; i++) entry('entry-$i'),
      ],
      nextCursor: 'cursor-${start + count}',
    );
    final initial = bloc.load(first);
    source.requests.last.result.complete(page(0, 40));
    await initial;
    for (var start = 40; start < 500; start += 50) {
      final next = bloc.next();
      source.requests.last.result.complete(page(start, 50));
      await next;
    }
    expect(bloc.state.entries, hasLength(500));
    expect(bloc.state.entries.last.id, 'entry-499');
    expect(bloc.state.nextCursor, isNull);
  });

  test('page denial clears previously retained discovery results', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    addTearDown(bloc.close);
    final initial = bloc.load(first);
    source.requests.last.result.complete(
      DiscoveryPageData(entries: [entry('a')], nextCursor: 'page-2'),
    );
    await initial;
    final next = bloc.next();
    source.requests.last.result.completeError(
      const DiscoveryFailure(DiscoveryError.denied),
    );
    await next;
    expect(bloc.state.stage, DiscoveryStage.failed);
    expect(bloc.state.error, DiscoveryError.denied);
    expect(bloc.state.entries, isEmpty);
    expect(bloc.state.nextCursor, isNull);
  });

  test('new search invalidates pagination and stale rows', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    addTearDown(bloc.close);
    final initial = bloc.load(first);
    source.requests.single.result.complete(
      DiscoveryPageData(entries: [entry('a')], nextCursor: 'page-2'),
    );
    await initial;
    final paging = bloc.next();
    final current = bloc.load(second);
    source.requests[2].result.complete(DiscoveryPageData(entries: []));
    await current;
    source.requests[1].result.complete(
      DiscoveryPageData(entries: [entry('stale')]),
    );
    await paging;
    expect(bloc.state.entries, isEmpty);
    expect(bloc.state.query, second);
  });

  test('malformed kind and cursor fail closed', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    addTearDown(bloc.close);
    final initial = bloc.load(first);
    source.requests.single.result.complete(
      DiscoveryPageData(entries: [entry('x', kind: DiscoveryKind.path)]),
    );
    await initial;
    expect(bloc.state.error, DiscoveryError.invalidResponse);
    final retry = bloc.load(first);
    source.requests[1].result.complete(
      DiscoveryPageData(entries: [], nextCursor: 'invalid'),
    );
    await retry;
    expect(bloc.state.error, DiscoveryError.invalidResponse);
  });

  test('repeated pagination cursor cannot create an infinite loop', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    addTearDown(bloc.close);
    final initial = bloc.load(first);
    source.requests.single.result.complete(
      DiscoveryPageData(entries: [entry('a')], nextCursor: 'page-2'),
    );
    await initial;
    final paging = bloc.next();
    source.requests[1].result.complete(
      DiscoveryPageData(entries: [entry('b')], nextCursor: 'page-2'),
    );
    await paging;
    expect(bloc.state.pageError, DiscoveryError.invalidResponse);
    expect(bloc.state.entries.single.id, 'a');
  });

  test('required topic prompts without a network request', () async {
    final source = ControlledSource();
    const query = DiscoveryQuery(
      mode: DiscoveryMode.paths,
      kind: DiscoveryKind.path,
    );
    final bloc = DiscoveryBloc(source, query);
    addTearDown(bloc.close);
    await bloc.load(query);
    expect(source.requests, isEmpty);
    expect(bloc.state.stage, DiscoveryStage.prompt);
  });

  test('invalid ordered path metadata fails closed', () async {
    final source = ControlledSource();
    const query = DiscoveryQuery(
      mode: DiscoveryMode.paths,
      kind: DiscoveryKind.path,
      term: 'design',
    );
    final bloc = DiscoveryBloc(source, query);
    addTearDown(bloc.close);
    final pending = bloc.load(query);
    source.requests.single.result.complete(
      DiscoveryPageData(
        entries: [
          DiscoveryEntry(
            id: 'path',
            kind: DiscoveryKind.path,
            title: 'Path',
            summary: '',
            path: DiscoveryPathOutline(
              stages: const [],
              nextStageId: 'nonexistent',
            ),
          ),
        ],
      ),
    );
    await pending;
    expect(bloc.state.stage, DiscoveryStage.failed);
    expect(bloc.state.error, DiscoveryError.invalidResponse);
  });

  test('disposed route ignores in-flight results', () async {
    final source = ControlledSource();
    final bloc = DiscoveryBloc(source, first);
    final future = bloc.load(first);
    await bloc.close();
    source.requests.single.result.complete(
      DiscoveryPageData(entries: [entry('late')]),
    );
    await future;
    expect(bloc.isClosed, isTrue);
  });

  test('production boundary does not provide synthetic catalog data', () async {
    final bloc = DiscoveryBloc(const UnavailableDiscoverySource(), first);
    addTearDown(bloc.close);
    await bloc.load(first);
    expect(bloc.state.stage, DiscoveryStage.failed);
    expect(bloc.state.error, DiscoveryError.unavailable);
    expect(bloc.state.entries, isEmpty);
  });
}
