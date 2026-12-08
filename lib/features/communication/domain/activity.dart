import '../../auth/domain/identity.dart';
import '../../gamification/domain/rewards.dart';
import '../../settings/domain/learner_preferences.dart';

enum ActivitySection {
  rewards,
  messages,
  notifications,
  settings,
  challenges,
  shop,
  league,
  friends,
  reminders,
}

enum ActivityProblem { unavailable, denied, expired, conflict, invalid }

final class ActivityFailure implements Exception {
  const ActivityFailure(this.problem);

  final ActivityProblem problem;
}

typedef LearnerMessage = ({
  String id,
  String author,
  String text,
  DateTime sentAt,
  bool mine,
});

final class LearnerConversation {
  LearnerConversation({
    required this.id,
    required this.title,
    required this.unread,
    required this.canReply,
    required Iterable<LearnerMessage> recent,
    this.hasOlder = false,
  }) : recent = List.unmodifiable(recent);

  final String id;
  final String title;
  final int unread;
  final bool canReply;
  final bool hasOlder;
  final List<LearnerMessage> recent;
}

typedef LearnerRecipient = ({String id, String label});

enum NoticeKind { learning, classReminder, message, security, general }

typedef LearnerNotice = ({
  String id,
  String title,
  String body,
  DateTime sentAt,
  NoticeKind kind,
  bool read,
});

final class ActivitySnapshot {
  ActivitySnapshot({
    required this.revision,
    required this.binding,
    this.rewards,
    Iterable<LearnerConversation>? conversations,
    Iterable<LearnerRecipient>? recipients,
    Iterable<LearnerNotice>? notices,
    this.preferences,
    this.moreConversations = false,
    this.moreNotices = false,
  }) : conversations = conversations == null
           ? null
           : List.unmodifiable(conversations),
       recipients = recipients == null ? null : List.unmodifiable(recipients),
       notices = notices == null ? null : List.unmodifiable(notices);

  final int revision;
  final SessionIdentity binding;
  final RewardSummary? rewards;
  final List<LearnerConversation>? conversations;
  final List<LearnerRecipient>? recipients;
  final List<LearnerNotice>? notices;
  final LearnerPreferences? preferences;
  final bool moreConversations;
  final bool moreNotices;
}

enum ActivityAction {
  send,
  startConversation,
  readConversation,
  readNotice,
  preference,
  purchaseFrame,
  equipFrame,
  leagueParticipation,
  joinFriendGoal,
  leaveFriendGoal,
  reminderSchedule,
  dismissReminder,
}

enum ActivityWindow { conversations, notices, olderMessages }

typedef ActivityPageRequest = ({
  ActivityWindow window,
  String target,
  int expectedRevision,
});

/// Immutable, idempotent application intent, not an HTTP request format.
typedef ActivityCommand = ({
  String id,
  int expectedRevision,
  ActivityAction action,
  String target,
  String text,
  LearnerPreference? preference,
  bool? enabled,
  int? expectedCost,
  int? minuteOfDay,
  int? weekdayMask,
});

typedef ActivityReceipt = ({String commandId, ActivitySnapshot snapshot});

abstract interface class ActivitySession {
  SessionIdentity get binding;
  Stream<void> get invalidations;

  /// Ordered, account-scoped updates; never a push token or arbitrary link.
  Stream<ActivitySnapshot> get changes;
  Future<ActivitySnapshot> read();

  /// The adapter must enforce response byte and row limits before allocation.
  /// Expand the authorized recent window using the server cursor owned by
  /// this session. Existing rows must remain present; the client bounds the
  /// expanded view. A full history cursor contract is still required.
  Future<ActivitySnapshot> expand(ActivityPageRequest request);

  /// The adapter must bind commands to the exact authenticated session,
  /// authorize thread/notice IDs and deduplicate the exact command ID.
  Future<ActivityReceipt> perform(ActivityCommand command);

  /// Revoke access at entry. No pending task may resurrect a closed session.
  Future<void> close();
}

abstract interface class ActivityAccess {
  Future<ActivitySession> authorize(SessionIdentity identity);
}
