import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/communication/domain/activity.dart';
import 'package:gr8_app/features/communication/presentation/activity_bloc.dart';
import 'package:gr8_app/features/settings/domain/learner_preferences.dart';

import 'activity_fixture.dart';

void main() {
  test('game projection, purchase authorization and exact retry', () async {
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity);
    final bloc = ActivityBloc(source, () => identity);
    await bloc.start();
    expect(
      await bloc.perform(
        ActivityAction.purchaseFrame,
        target: 'sprout',
        expectedCost: 1,
      ),
      isFalse,
    );
    expect(
      await bloc.perform(ActivityAction.equipFrame, target: 'sprout'),
      isFalse,
    );
    expect(
      await bloc.perform(ActivityAction.joinFriendGoal, target: 'unknown'),
      isFalse,
    );
    expect(
      await bloc.perform(
        ActivityAction.reminderSchedule,
        minuteOfDay: 1440,
        weekdayMask: 128,
      ),
      isFalse,
    );
    expect(source.commands, isEmpty);
    source.loseResponse = true;
    await bloc.perform(
      ActivityAction.purchaseFrame,
      target: 'sprout',
      expectedCost: 15,
    );
    expect(source.gems, 35);
    expect(bloc.state.pending, isTrue);
    expect(bloc.state.snapshot?.rewards?.gemBalance, 50);
    await bloc.retry();
    expect(source.commands.first, source.commands.last);
    expect(source.gems, 35);
    expect(bloc.state.snapshot?.rewards?.gemBalance, 35);
    expect(
      await bloc.perform(
        ActivityAction.purchaseFrame,
        target: 'sprout',
        expectedCost: 15,
      ),
      isFalse,
    );
    expect(
      await bloc.perform(
        ActivityAction.purchaseFrame,
        target: 'sun',
        expectedCost: 40,
      ),
      isFalse,
    );
    await bloc.perform(ActivityAction.equipFrame, target: 'sprout');
    expect(bloc.state.snapshot?.rewards?.game?.shop?.equippedId, 'sprout');
    await bloc.perform(ActivityAction.leagueParticipation, enabled: true);
    expect(bloc.state.snapshot?.rewards?.game?.league?.joined, isTrue);
    await bloc.perform(ActivityAction.leagueParticipation, enabled: false);
    expect(bloc.state.snapshot?.rewards?.game?.league?.entries, isEmpty);
    await bloc.perform(ActivityAction.joinFriendGoal, target: 'three-lessons');
    expect(
      await bloc.perform(ActivityAction.joinFriendGoal, target: 'two-days'),
      isFalse,
    );
    await bloc.perform(ActivityAction.leaveFriendGoal, target: 'three-lessons');
    expect(bloc.state.snapshot?.rewards?.game?.friends?.activeId, isNull);
    await bloc.perform(
      ActivityAction.reminderSchedule,
      minuteOfDay: 600,
      weekdayMask: 7,
    );
    expect(bloc.state.snapshot?.rewards?.game?.reminder?.minuteOfDay, 600);
    await bloc.perform(ActivityAction.dismissReminder);
    expect(await bloc.perform(ActivityAction.dismissReminder), isFalse);
    expect(bloc.state.snapshot?.rewards?.xp, 240);
    await bloc.close();
  });

  test('missing or malformed game projection never enables commands', () async {
    final identity = fixtureIdentity();
    final absent = FixtureActivity(identity)..gameAvailable = false;
    final bloc = ActivityBloc(absent, () => identity);
    await bloc.start();
    expect(
      await bloc.perform(ActivityAction.leagueParticipation, enabled: true),
      isFalse,
    );
    expect(
      await bloc.perform(
        ActivityAction.purchaseFrame,
        target: 'sprout',
        expectedCost: 15,
      ),
      isFalse,
    );
    expect(absent.commands, isEmpty);
    await bloc.close();
    final malformed = FixtureActivity(identity)..malformedGame = true;
    final rejected = ActivityBloc(malformed, () => identity);
    await rejected.start();
    expect(rejected.state.stage, ActivityStage.blocked);
    expect(rejected.state.snapshot, isNull);
    await rejected.close();
  });

  test('no identity means no authorization or account data', () async {
    final source = FixtureActivity(fixtureIdentity());
    final bloc = ActivityBloc(source, () => null);
    await bloc.start();
    expect(bloc.state.stage, ActivityStage.blocked);
    expect(source.authorizations, 0);
    expect(bloc.state.snapshot, isNull);
    await bloc.close();
    await source.close();
  });

  test('ambiguous send retries the exact immutable command', () async {
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity)..loseResponse = true;
    final bloc = ActivityBloc(source, () => identity);
    await bloc.start();
    expect(bloc.state.snapshot?.rewards?.xp, 240);
    await bloc.perform(
      ActivityAction.send,
      target: 'thread',
      text: 'پیام آزمایشی',
    );
    expect(bloc.state.pending, isTrue);
    expect(source.messages, hasLength(2));
    expect(bloc.state.snapshot?.conversations?.first.recent, hasLength(1));
    expect(
      await bloc.perform(ActivityAction.send, target: 'thread', text: 'دیگر'),
      isFalse,
    );
    await bloc.retry();
    expect(source.commands, hasLength(2));
    expect(source.commands.first, source.commands.last);
    expect(source.messages, hasLength(2));
    expect(bloc.state.pending, isFalse);
    expect(bloc.state.snapshot?.conversations?.first.recent, hasLength(2));
    expect(bloc.state.snapshot?.rewards?.xp, 240);
    await bloc.close();
  });

  test('scope, server preferences and bounded history', () async {
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity);
    final bloc = ActivityBloc(source, () => identity);
    await bloc.start();
    expect(
      await bloc.perform(ActivityAction.send, target: 'readonly', text: 'x'),
      isFalse,
    );
    expect(
      await bloc.perform(ActivityAction.readNotice, target: 'unknown'),
      isFalse,
    );
    expect(
      await bloc.perform(
        ActivityAction.preference,
        preference: LearnerPreference.learning,
        enabled: false,
      ),
      isFalse,
    );
    expect(source.commands, isEmpty);
    await bloc.expand(ActivityWindow.olderMessages, target: 'thread');
    expect(bloc.state.snapshot?.conversations?.first.recent, hasLength(2));
    expect(bloc.state.snapshot?.conversations?.first.hasOlder, isFalse);
    await bloc.perform(ActivityAction.readNotice, target: 'n1');
    expect(bloc.state.snapshot?.notices?.single.read, isTrue);
    await bloc.perform(
      ActivityAction.preference,
      preference: LearnerPreference.reminders,
      enabled: false,
    );
    expect(
      bloc.state.snapshot?.preferences?.values[LearnerPreference.reminders],
      isFalse,
    );
    await bloc.close();
  });

  test('late receipt cannot survive account replacement', () async {
    final identity = fixtureIdentity();
    var current = identity;
    final source = FixtureActivity(identity);
    final gate = source.delayed = Completer<ActivityReceipt>();
    final bloc = ActivityBloc(source, () => current);
    await bloc.start();
    final operation = bloc.perform(
      ActivityAction.send,
      target: 'thread',
      text: 'پیام',
    );
    current = fixtureIdentity(account: 'other');
    source.revision++;
    gate.complete((
      commandId: source.commands.single.id,
      snapshot: source.snapshot(),
    ));
    await operation;
    expect(bloc.state.stage, ActivityStage.blocked);
    expect(bloc.state.snapshot, isNull);
    expect(source.closes, 1);
    await bloc.close();
  });

  test('only authorized recipients and ordered remote updates', () async {
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity);
    final bloc = ActivityBloc(source, () => identity);
    await bloc.start();
    expect(
      await bloc.perform(
        ActivityAction.startConversation,
        target: 'unknown',
        text: 'پیام',
      ),
      isFalse,
    );
    await bloc.perform(
      ActivityAction.startConversation,
      target: 'teacher',
      text: 'پیام',
    );
    expect(source.startedConversation, isTrue);
    final stale = source.snapshot();
    source.readNotice = true;
    source.revision++;
    source.updates.add(source.snapshot());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.snapshot?.notices?.single.read, isTrue);
    source.updates.add(stale);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.snapshot?.notices?.single.read, isTrue);
    await bloc.close();
  });

  test('mismatched and duplicate records fail closed', () async {
    final identity = fixtureIdentity();
    for (final source in [
      FixtureActivity(identity)..wrongBinding = true,
      FixtureActivity(identity)..duplicateNotice = true,
    ]) {
      final bloc = ActivityBloc(source, () => identity);
      await bloc.start();
      expect(bloc.state.stage, ActivityStage.blocked);
      expect(bloc.state.snapshot, isNull);
      await bloc.close();
    }
  });

  test('revocation clears data and prevents subsequent writes', () async {
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity);
    final bloc = ActivityBloc(source, () => identity);
    await bloc.start();
    source.events.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.stage, ActivityStage.blocked);
    expect(bloc.state.snapshot, isNull);
    expect(
      await bloc.perform(ActivityAction.readNotice, target: 'n1'),
      isFalse,
    );
    expect(source.commands, isEmpty);
    await bloc.close();
    expect(source.closes, 1);
  });
}
