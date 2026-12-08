import 'dart:async';

import 'package:gr8_app/features/auth/domain/identity.dart';
import 'package:gr8_app/features/communication/domain/activity.dart';
import 'package:gr8_app/features/gamification/domain/rewards.dart';
import 'package:gr8_app/features/settings/domain/learner_preferences.dart';

SessionIdentity fixtureIdentity({String account = 'learner'}) =>
    SessionIdentity(
      accountId: account,
      sessionId: 'session',
      deviceId: 'device',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );

/// Synthetic only. A receipt survives a lost response within this fixture.
final class FixtureActivity implements ActivityAccess, ActivitySession {
  FixtureActivity(this.binding);

  @override
  final SessionIdentity binding;
  final events = StreamController<void>.broadcast();
  final updates = StreamController<ActivitySnapshot>.broadcast();
  final commands = <ActivityCommand>[];
  final receipts = <String, ActivityReceipt>{};
  final preferences = <LearnerPreference, bool>{
    LearnerPreference.reminders: true,
    LearnerPreference.messages: true,
    LearnerPreference.push: false,
  };
  final messages = <LearnerMessage>[
    (
      id: 'm1',
      author: 'مدرس دوره',
      text: 'تمرین این جلسه را بررسی کنید.',
      sentAt: DateTime.utc(2026, 12, 8),
      mine: false,
    ),
  ];
  int revision = 0;
  int authorizations = 0;
  int closes = 0;
  bool loseResponse = false;
  bool readNotice = false;
  bool readThread = false;
  bool hasOlder = true;
  bool wrongBinding = false;
  bool duplicateNotice = false;
  bool startedConversation = false;
  final newMessages = <LearnerMessage>[];
  Completer<ActivityReceipt>? delayed;

  @override
  Stream<void> get invalidations => events.stream;

  @override
  Stream<ActivitySnapshot> get changes => updates.stream;

  ActivitySnapshot snapshot() {
    final notice = (
      id: 'n1',
      title: 'یادآوری کلاس',
      body: 'زمان کلاس را در دوره بررسی کنید.',
      sentAt: DateTime.utc(2026, 12, 8),
      kind: NoticeKind.classReminder,
      read: readNotice,
    );
    return ActivitySnapshot(
      binding: wrongBinding ? fixtureIdentity(account: 'other') : binding,
      revision: revision,
      rewards: RewardSummary(
        xp: 240,
        level: 2,
        levelTitle: 'یادگیرنده فعال',
        nextLevelXp: 400,
        streakDays: 6,
        gemBalance: 50,
        dailyGoalMinutes: 20,
        dailyQuestBonusXp: 20,
        dailyQuests: const [
          (
            id: 'quest-practice',
            title: 'تمرین امروز',
            kind: DailyQuestKind.practice,
            progress: 5,
            target: 20,
          ),
          (
            id: 'quest-lesson',
            title: 'تکمیل یک درس جدید',
            kind: DailyQuestKind.lesson,
            progress: 0,
            target: 1,
          ),
          (
            id: 'quest-note',
            title: 'ثبت یک یادداشت تازه',
            kind: DailyQuestKind.note,
            progress: 0,
            target: 1,
          ),
        ],
        achievements: const [
          (
            id: 'a1',
            title: 'اولین گام',
            description: 'اولین فعالیت ثبت شده است.',
            earned: true,
          ),
          (
            id: 'a2',
            title: 'مسیر یادگیری',
            description: 'ادامه مسیر آموزشی',
            earned: false,
          ),
        ],
      ),
      recipients: const [(id: 'teacher', label: 'مدرس دوره')],
      conversations: [
        LearnerConversation(
          id: 'thread',
          title: 'دوره مدیریت محصول',
          unread: readThread ? 0 : 1,
          canReply: true,
          recent: messages,
          hasOlder: hasOlder,
        ),
        if (startedConversation)
          LearnerConversation(
            id: 'new-thread',
            title: 'گفتگوی جدید',
            unread: 0,
            canReply: true,
            recent: newMessages,
          ),
        LearnerConversation(
          id: 'readonly',
          title: 'اطلاع‌رسانی دوره',
          unread: 0,
          canReply: false,
          recent: const [],
        ),
      ],
      notices: [notice, if (duplicateNotice) notice],
      preferences: LearnerPreferences(preferences),
    );
  }

  @override
  Future<ActivitySession> authorize(SessionIdentity identity) async {
    authorizations++;
    return this;
  }

  @override
  Future<ActivitySnapshot> read() async => snapshot();

  @override
  Future<ActivitySnapshot> expand(ActivityPageRequest request) async {
    if (request.window == ActivityWindow.olderMessages) {
      messages.insert(0, (
        id: 'm0',
        author: 'مدرس دوره',
        text: 'به کلاس خوش آمدید.',
        sentAt: DateTime.utc(2026, 12, 7),
        mine: false,
      ));
      hasOlder = false;
    }
    return snapshot();
  }

  @override
  Future<ActivityReceipt> perform(ActivityCommand command) async {
    commands.add(command);
    final existing = receipts[command.id];
    if (existing != null) return existing;
    final gate = delayed;
    if (gate != null) return gate.future;
    switch (command.action) {
      case ActivityAction.send:
        messages.add((
          id: command.id,
          author: 'دانش‌پذیر',
          text: command.text,
          sentAt: DateTime.utc(2026, 12, 8, 12),
          mine: true,
        ));
      case ActivityAction.startConversation:
        startedConversation = true;
        newMessages.add((
          id: command.id,
          author: 'دانش‌پذیر',
          text: command.text,
          sentAt: DateTime.utc(2026, 12, 8, 12),
          mine: true,
        ));
      case ActivityAction.readNotice:
        readNotice = true;
      case ActivityAction.readConversation:
        readThread = true;
      case ActivityAction.preference:
        preferences[command.preference!] = command.enabled!;
      case ActivityAction.purchaseFrame:
      case ActivityAction.equipFrame:
      case ActivityAction.leagueParticipation:
      case ActivityAction.joinFriendGoal:
      case ActivityAction.leaveFriendGoal:
      case ActivityAction.reminderSchedule:
      case ActivityAction.dismissReminder:
        throw const ActivityFailure(ActivityProblem.denied);
    }
    revision++;
    final receipt = (commandId: command.id, snapshot: snapshot());
    receipts[command.id] = receipt;
    if (loseResponse) {
      loseResponse = false;
      throw const ActivityFailure(ActivityProblem.unavailable);
    }
    return receipt;
  }

  @override
  Future<void> close() async {
    closes++;
    await events.close();
    await updates.close();
  }
}
