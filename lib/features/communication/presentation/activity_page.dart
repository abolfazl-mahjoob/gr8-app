import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../core/security/learner_lifecycle.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../../design_system/motion/gr8_motion.dart';
import '../../auth/domain/identity.dart';
import '../../gamification/presentation/game_components.dart';
import '../../gamification/presentation/game_pages.dart';
import '../../gamification/presentation/rewards_panel.dart';
import '../../settings/presentation/settings_panel.dart';
import '../domain/activity.dart';
import 'activity_bloc.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({
    this.access,
    this.currentIdentity,
    this.identityChanges,
    this.settingsOnly = false,
    this.initialSection = ActivitySection.rewards,
    this.navigateSection,
    super.key,
  });

  final ActivityAccess? access;
  final SessionIdentity? Function()? currentIdentity;
  final Stream<void>? identityChanges;
  final bool settingsOnly;
  final ActivitySection initialSection;
  final ValueChanged<ActivitySection>? navigateSection;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage>
    with WidgetsBindingObserver {
  ActivityBloc? _bloc;
  late ActivitySection _section;
  bool _sectionChanged = false;
  String? _thread;
  String? _recipient;
  String _query = '';
  final _draft = TextEditingController();

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  void _open() {
    final access = widget.access;
    final identity = widget.currentIdentity;
    if (access != null && identity != null) {
      final bloc = ActivityBloc(
        access,
        identity,
        identityChanges: widget.identityChanges,
      );
      _bloc = bloc;
      unawaited(bloc.start());
    }
  }

  void _retry() {
    final previous = _bloc;
    if (previous != null) unawaited(previous.close());
    _draft.clear();
    setState(() {
      _thread = null;
      _recipient = null;
      _bloc = null;
      _open();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (shouldEndLearnerSession(state)) {
      _bloc?.block(ActivityProblem.unavailable);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final bloc = _bloc;
    if (bloc != null) unawaited(bloc.close());
    _draft.dispose();
    super.dispose();
  }

  void _setSection(ActivitySection section) {
    if (_section == section) return;
    _sectionChanged = true;
    _section = section;
    _draft.clear();
    _thread = null;
    _recipient = null;
    _query = '';
  }

  @override
  void didUpdateWidget(covariant ActivityPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSection != oldWidget.initialSection) {
      _setSection(widget.initialSection);
    }
  }

  void _selectSection(ActivitySection section) {
    final navigate = widget.navigateSection;
    if (navigate != null) {
      navigate(section);
    } else {
      setState(() => _setSection(section));
    }
  }

  String get _sectionTitle => switch (_section) {
    ActivitySection.rewards => 'دستاوردها',
    ActivitySection.challenges => 'چالش‌ها و استمرار',
    ActivitySection.shop => 'فروشگاه پاداش',
    ActivitySection.league => 'لیگ هفتگی',
    ActivitySection.friends => 'چالش دوستانه',
    ActivitySection.reminders => 'یادآوری یادگیری',
    ActivitySection.messages => 'پیام‌ها',
    ActivitySection.notifications => 'اطلاعیه‌ها',
    ActivitySection.settings => 'تنظیمات',
  };

  @override
  Widget build(BuildContext context) {
    final bloc = _bloc;
    return Gr8Workspace(
      key: ValueKey(_section),
      title: widget.settingsOnly ? 'تنظیمات' : _sectionTitle,
      destinations: learnerDestinations(
        context,
        widget.settingsOnly
            ? '/settings'
            : _section == ActivitySection.rewards
            ? '/activity'
            : '/activity?section=${_section.name}',
      ),
      leading: Gr8IconAction(
        glyph: Gr8Glyph.arrowRight,
        tooltip: 'بازگشت',
        onPressed: () => context.go('/account'),
      ),
      actions: [
        if (bloc != null)
          Gr8IconAction(
            glyph: Gr8Glyph.refreshCw,
            tooltip: 'به‌روزرسانی فعالیت‌ها',
            onPressed: () {
              if (bloc.state.stage == ActivityStage.blocked) {
                _retry();
              } else {
                unawaited(bloc.refresh());
              }
            },
          ),
      ],
      child: Gr8SectionEntrance(
        key: ValueKey(_section),
        animate: _sectionChanged && !Gr8DestinationMotion.active(context),
        child: bloc == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _heading(
                    widget.settingsOnly ? 'تنظیمات' : _sectionTitle,
                    widget.settingsOnly
                        ? 'ظاهر، اعلان‌ها و امنیت حساب'
                        : 'اتصال حساب در دسترس نیست.',
                  ),
                  if (widget.settingsOnly) const SettingsPanel(),
                ],
              )
            : BlocConsumer<ActivityBloc, ActivityState>(
                bloc: bloc,
                listener: (context, state) {
                  if (state.stage == ActivityStage.blocked) {
                    _draft.clear();
                    _thread = null;
                    _recipient = null;
                    _query = '';
                  }
                },
                builder: (context, state) => _body(bloc, state),
              ),
      ),
    );
  }

  Widget _body(ActivityBloc bloc, ActivityState state) {
    final snapshot = state.snapshot;
    final busy = state.busy || state.pending;
    if (widget.settingsOnly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading('تنظیمات', 'ظاهر، اعلان‌ها و امنیت حساب'),
          _pendingNotice(bloc, state),
          SettingsPanel(
            preferences: snapshot?.preferences,
            remoteLoading: state.stage == ActivityStage.loading,
            remoteError: state.stage == ActivityStage.blocked,
            onRetry: state.stage == ActivityStage.blocked ? _retry : null,
            onPreference: busy
                ? null
                : (preference, enabled) => unawaited(
                    bloc.perform(
                      ActivityAction.preference,
                      preference: preference,
                      enabled: enabled,
                    ),
                  ),
          ),
        ],
      );
    }
    if (snapshot == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(_sectionTitle, 'مسیر یادگیری و ارتباطات آموزشی'),
          if (state.stage == ActivityStage.loading)
            const Center(child: CircularProgressIndicator())
          else
            _unavailable(
              'ارتباط با فعالیت‌های حساب برقرار نیست.',
              action: _retry,
            ),
        ],
      );
    }
    final features = context.read<LearnerFeatures>();
    final VoidCallback? onLearn = features.discovery
        ? () => context.go('/home')
        : features.library
        ? () => context.go('/library')
        : null;
    if (_section != ActivitySection.messages &&
        _section != ActivitySection.notifications &&
        _section != ActivitySection.settings) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RewardHud(
            rewards: snapshot.rewards,
            onChallenges: () => _selectSection(ActivitySection.challenges),
            onShop: () => _selectSection(ActivitySection.shop),
          ),
          const SizedBox(height: 12),
          _pendingNotice(bloc, state),
          if (state.busy) const LinearProgressIndicator(),
          if (_section == ActivitySection.rewards)
            snapshot.rewards == null
                ? _unavailable('دستاوردهای حساب هنوز در دسترس نیستند.')
                : RewardsPanel(summary: snapshot.rewards!, onLearn: onLearn)
          else
            GamePages(
              key: ValueKey(_section),
              section: _section,
              snapshot: snapshot,
              bloc: bloc,
              busy: busy,
              onSection: _selectSection,
              onLearn: onLearn,
            ),
        ],
      );
    }
    final threads = snapshot.conversations;
    final notices = snapshot.notices;
    final unreadThreads = threads?.where((t) => t.unread > 0).length ?? 0;
    final unreadNotices = notices?.where((n) => !n.read).length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RewardHud(
          rewards: snapshot.rewards,
          onChallenges: () => _selectSection(ActivitySection.challenges),
          onShop: () => _selectSection(ActivitySection.shop),
        ),
        const SizedBox(height: 12),
        _heading(_sectionTitle, 'ارتباطات آموزشی'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (section, glyph, label) in [
              (ActivitySection.rewards, Gr8Glyph.trophy, 'دستاوردها'),
              (
                ActivitySection.messages,
                Gr8Glyph.messageSquare,
                unreadThreads > 0 ? 'پیام‌ها ($unreadThreads)' : 'پیام‌ها',
              ),
              (
                ActivitySection.notifications,
                Gr8Glyph.bell,
                unreadNotices > 0 ? 'اعلان‌ها ($unreadNotices)' : 'اعلان‌ها',
              ),
            ])
              ChoiceChip(
                key: ValueKey(section),
                avatar: Gr8Icon(glyph),
                label: Text(label),
                selected: _section == section,
                onSelected: (_) => _selectSection(section),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _pendingNotice(bloc, state),
        if (state.busy) const LinearProgressIndicator(),
        switch (_section) {
          ActivitySection.rewards ||
          ActivitySection.challenges ||
          ActivitySection.shop ||
          ActivitySection.league ||
          ActivitySection.friends ||
          ActivitySection.reminders => const SizedBox.shrink(),
          ActivitySection.messages =>
            threads == null
                ? _unavailable('پیام‌رسانی هنوز در دسترس نیست.')
                : _messages(bloc, snapshot, busy),
          ActivitySection.notifications =>
            notices == null
                ? _unavailable('اعلان‌های حساب هنوز در دسترس نیستند.')
                : _notices(bloc, snapshot, busy),
          ActivitySection.settings => const SettingsPanel(),
        },
      ],
    );
  }

  Widget _heading(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );

  Widget _unavailable(String message, {VoidCallback? action}) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Gr8Icon(Gr8Glyph.info, size: 28),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (action != null)
            TextButton(onPressed: action, child: const Text('تلاش دوباره')),
        ],
      ),
    ),
  );

  Widget _pendingNotice(ActivityBloc bloc, ActivityState state) {
    if (!state.pending || state.busy) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: const Gr8Icon(Gr8Glyph.circleAlert),
        title: const Text('نتیجه عملیات هنوز مشخص نیست'),
        subtitle: const Text('تلاش دوباره همان درخواست را ارسال می‌کند.'),
        trailing: TextButton(
          onPressed: () => unawaited(bloc.retry()),
          child: const Text('تلاش دوباره'),
        ),
      ),
    );
  }

  Widget _messages(ActivityBloc bloc, ActivitySnapshot snapshot, bool busy) {
    final threads = snapshot.conversations!;
    LearnerConversation? selected;
    for (final thread in threads) {
      if (thread.id == _thread) selected = thread;
    }
    final current = selected;
    final query = _query.trim().toLowerCase();
    final recipients = snapshot.recipients ?? const <LearnerRecipient>[];
    final recipient = _recipient;
    if (recipient != null && recipients.any((r) => r.id == recipient)) {
      return _newConversation(bloc, recipients, recipient, busy);
    }
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (recipients.isNotEmpty)
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => setState(() {
                    _recipient = recipients.first.id;
                    _draft.clear();
                    _thread = null;
                  }),
            icon: const Gr8Icon(Gr8Glyph.messageSquare),
            label: const Text('گفتگوی جدید'),
          ),
        TextField(
          key: const Key('activity-search'),
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            labelText: 'جست‌وجو در گفتگوهای نمایش‌داده‌شده',
            prefixIcon: Gr8Icon(Gr8Glyph.search),
          ),
        ),
        const SizedBox(height: 8),
        for (final thread in threads)
          if (query.isEmpty || thread.title.toLowerCase().contains(query))
            Card(
              color: thread.id == current?.id
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              child: ListTile(
                key: ValueKey(thread.id),
                leading: const Gr8Icon(Gr8Glyph.messageSquare),
                title: Text(thread.title),
                subtitle: thread.recent.isEmpty
                    ? const Text('هنوز پیامی وجود ندارد')
                    : Text(
                        thread.recent.last.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: thread.unread > 0
                    ? Text('${thread.unread}')
                    : const Gr8Icon(Gr8Glyph.chevronLeft),
                onTap: busy
                    ? null
                    : () => setState(() {
                        _thread = thread.id;
                        _draft.clear();
                      }),
              ),
            ),
        if (threads.isEmpty) _unavailable('هنوز گفتگویی برای شما وجود ندارد.'),
        if (snapshot.moreConversations)
          OutlinedButton(
            onPressed: busy || threads.length >= 200
                ? null
                : () => unawaited(bloc.expand(ActivityWindow.conversations)),
            child: const Text('گفتگوهای بیشتر'),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        if (current == null) return list;
        final detail = _conversation(bloc, current, busy, wide);
        if (!wide) return detail;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 290, child: list),
            const SizedBox(width: 16),
            Expanded(child: detail),
          ],
        );
      },
    );
  }

  Widget _newConversation(
    ActivityBloc bloc,
    List<LearnerRecipient> recipients,
    String recipient,
    bool busy,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextButton.icon(
            onPressed: busy
                ? null
                : () => setState(() {
                    _recipient = null;
                    _draft.clear();
                  }),
            icon: const Gr8Icon(Gr8Glyph.arrowRight),
            label: const Text('بازگشت به گفتگوها'),
          ),
          Text('گیرنده مجاز', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in recipients)
                ChoiceChip(
                  key: ValueKey(item.id),
                  label: Text(item.label),
                  selected: recipient == item.id,
                  onSelected: busy
                      ? null
                      : (_) => setState(() => _recipient = item.id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('activity-new-message'),
            controller: _draft,
            maxLength: 4000,
            maxLines: 3,
            enabled: !busy,
            decoration: const InputDecoration(hintText: 'پیام آموزشی'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    final accepted = await bloc.perform(
                      ActivityAction.startConversation,
                      target: recipient,
                      text: _draft.text.trim(),
                    );
                    if (mounted && accepted) {
                      _draft.clear();
                      setState(() => _recipient = null);
                    }
                  },
            child: const Text('شروع گفتگو'),
          ),
        ],
      ),
    ),
  );

  Widget _conversation(
    ActivityBloc bloc,
    LearnerConversation thread,
    bool busy,
    bool wide,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (!wide)
                IconButton(
                  tooltip: 'بازگشت به گفتگوها',
                  onPressed: () => setState(() {
                    _thread = null;
                    _draft.clear();
                    _query = '';
                  }),
                  icon: const Gr8Icon(Gr8Glyph.arrowRight),
                ),
              Expanded(
                child: Text(
                  thread.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          if (thread.unread > 0)
            TextButton(
              onPressed: busy
                  ? null
                  : () => unawaited(
                      bloc.perform(
                        ActivityAction.readConversation,
                        target: thread.id,
                      ),
                    ),
              child: const Text('علامت‌گذاری به‌عنوان خوانده‌شده'),
            ),
          if (thread.hasOlder)
            OutlinedButton(
              onPressed: busy || thread.recent.length >= 200
                  ? null
                  : () => unawaited(
                      bloc.expand(
                        ActivityWindow.olderMessages,
                        target: thread.id,
                      ),
                    ),
              child: const Text('پیام‌های قبلی'),
            ),
          const Divider(),
          if (thread.recent.isEmpty) const Text('گفتگو خالی است.'),
          for (final message in thread.recent) _messageBubble(message),
          if (thread.canReply) ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('activity-message'),
              controller: _draft,
              maxLength: 4000,
              maxLines: 3,
              enabled: !busy,
              decoration: const InputDecoration(
                hintText: 'پیام آموزشی خود را بنویسید',
              ),
            ),
            FilledButton.icon(
              key: const Key('activity-send'),
              onPressed: busy
                  ? null
                  : () async {
                      final text = _draft.text.trim();
                      final accepted = await bloc.perform(
                        ActivityAction.send,
                        target: thread.id,
                        text: text,
                      );
                      if (mounted && accepted && _draft.text.trim() == text) {
                        _draft.clear();
                      }
                    },
              icon: const Gr8Icon(Gr8Glyph.arrowLeft),
              label: const Text('ارسال پیام'),
            ),
          ] else
            const Text('ارسال پیام در این گفتگو مجاز نیست.'),
        ],
      ),
    ),
  );

  Widget _messageBubble(LearnerMessage message) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Align(
      alignment: message.mine
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: message.mine
              ? colors.primaryContainer
              : colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message.author, style: theme.textTheme.labelLarge),
            Text(message.text),
            Text(_date(message.sentAt), style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  String _date(DateTime date) {
    final local = date.toLocal();
    final localization = MaterialLocalizations.of(context);
    return '${localization.formatShortDate(local)} · '
        '${localization.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  Widget _notices(ActivityBloc bloc, ActivitySnapshot snapshot, bool busy) {
    final notices = snapshot.notices!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notices.isEmpty) _unavailable('اعلان جدیدی وجود ندارد.'),
        for (final notice in notices)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Gr8Icon(
                        notice.kind == NoticeKind.security
                            ? Gr8Glyph.shieldCheck
                            : Gr8Glyph.bell,
                        color: notice.read
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          notice.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(notice.body),
                  Text(_date(notice.sentAt)),
                  if (!notice.read)
                    TextButton(
                      key: ValueKey('notice-${notice.id}'),
                      onPressed: busy
                          ? null
                          : () => unawaited(
                              bloc.perform(
                                ActivityAction.readNotice,
                                target: notice.id,
                              ),
                            ),
                      child: const Text('خوانده شد'),
                    ),
                ],
              ),
            ),
          ),
        if (snapshot.moreNotices)
          OutlinedButton(
            onPressed: busy || notices.length >= 300
                ? null
                : () => unawaited(bloc.expand(ActivityWindow.notices)),
            child: const Text('اعلان‌های بیشتر'),
          ),
      ],
    );
  }
}
