import 'dart:async';

import 'package:gr8_app/features/auth/domain/identity.dart';
import 'package:gr8_app/features/communication/domain/activity.dart';
import 'package:gr8_app/features/gamification/domain/game_projection.dart';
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
  bool gameAvailable = true;
  bool malformedGame = false;
  int gems = 50;
  final ownedFrames = <String>{};
  String? equippedFrame;
  bool leagueJoined = false;
  String? activeGoal;
  int reminderMinute = 1200;
  int reminderDays = 127;
  bool reminderDismissed = false;

  GameProjection _game() => GameProjection(
    levelProgressPercent: malformedGame ? 101 : 60,
    medals: const [
      (achievementId: 'a1', progress: 1, target: 1, tone: GameTone.butter),
      (achievementId: 'a2', progress: 1, target: 3, tone: GameTone.lilac),
    ],
    calendar: RewardCalendar(
      bestStreak: 6,
      days: [
        for (var i = 0; i < 28; i++)
          (
            date: DateTime.utc(2026, 12, 8)
                .subtract(Duration(days: 27 - i))
                .toIso8601String()
                .substring(0, 10),
            active: i >= 21 && i <= 26,
            today: i == 27,
          ),
      ],
    ),
    shop: FrameShop(
      canPurchase: true,
      canEquip: true,
      equippedId: equippedFrame,
      items: [
        for (final (id, title, description, tone, cost) in [
          ('sprout', 'قاب جوانه', 'قاب سبز برای پروفایل', GameTone.mint, 15),
          (
            'lavender',
            'قاب اسطوخودوس',
            'قاب بنفش برای پروفایل',
            GameTone.lilac,
            25,
          ),
          ('sun', 'قاب آفتابی', 'قاب طلایی برای پروفایل', GameTone.butter, 40),
          ('bloom', 'قاب شکوفه', 'قاب هلویی برای پروفایل', GameTone.peach, 30),
        ])
          (
            id: id,
            title: title,
            description: description,
            tone: tone,
            cost: cost,
            owned: ownedFrames.contains(id),
          ),
      ],
    ),
    league: WeeklyLeague(
      title: 'لیگ جوانه‌ها',
      periodLabel: 'هفته ۵ تا ۱۱ دسامبر',
      joined: leagueJoined,
      canChangeParticipation: true,
      weekXp: leagueJoined ? 60 : null,
      entries: leagueJoined
          ? const [
              (
                id: 'demo-peer',
                label: 'همراه سبز',
                rank: 1,
                xp: 90,
                self: false,
              ),
              (id: 'demo-self', label: 'من', rank: 2, xp: 60, self: true),
            ]
          : const [],
    ),
    friends: FriendGoals(
      canJoin: activeGoal == null,
      canLeave: activeGoal != null,
      activeId: activeGoal,
      ownProgress: activeGoal == null ? null : 1,
      peerProgress: activeGoal == null ? null : 0,
      periodLabel: 'این هفته',
      choices: const [
        (
          id: 'three-lessons',
          title: 'سه قدم با هم',
          description: 'این هفته هرکدام سه درس تازه تکمیل کنیم.',
          companionLabel: 'همراه سبز',
          target: 3,
        ),
        (
          id: 'two-days',
          title: 'دو روز همراه',
          description: 'این هفته دو روز فعالیت آموزشی داشته باشیم.',
          companionLabel: 'همراه آبی',
          target: 2,
        ),
      ],
    ),
    reminder: ReminderPlan(
      minuteOfDay: reminderMinute,
      weekdayMask: reminderDays,
      canEdit: true,
      canDismissToday: !reminderDismissed,
      suggestionTitle: reminderDismissed ? null : 'یه قدم کوچیک امروز',
      suggestionBody: reminderDismissed ? null : 'برای ادامه یادگیری آماده‌ای؟',
    ),
  );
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
        gemBalance: gems,
        game: gameAvailable ? _game() : null,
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
        final item = _game().shop!.items.singleWhere(
          (i) => i.id == command.target,
        );
        if (item.owned ||
            item.cost != command.expectedCost ||
            gems < item.cost) {
          throw const ActivityFailure(ActivityProblem.denied);
        }
        gems -= item.cost;
        ownedFrames.add(item.id);
      case ActivityAction.equipFrame:
        equippedFrame = command.target.isEmpty ? null : command.target;
      case ActivityAction.leagueParticipation:
        leagueJoined = command.enabled!;
      case ActivityAction.joinFriendGoal:
        activeGoal = command.target;
      case ActivityAction.leaveFriendGoal:
        activeGoal = null;
      case ActivityAction.reminderSchedule:
        reminderMinute = command.minuteOfDay!;
        reminderDays = command.weekdayMask!;
      case ActivityAction.dismissReminder:
        reminderDismissed = true;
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
