import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../communication/domain/activity.dart';
import '../../communication/presentation/activity_bloc.dart';
import '../../settings/domain/learner_preferences.dart';
import '../domain/game_projection.dart';
import '../domain/rewards.dart';
import 'game_components.dart';
import 'game_surfaces.dart';
import 'learning_companion.dart';

/// The reference screens use the same validated ActivityBloc and immutable
/// commands as communications. No local reward ledger or demo account exists.
class GamePages extends StatelessWidget {
  const GamePages({
    required this.section,
    required this.snapshot,
    required this.bloc,
    required this.busy,
    required this.onSection,
    this.onLearn,
    super.key,
  });

  final ActivitySection section;
  final ActivitySnapshot snapshot;
  final ActivityBloc bloc;
  final bool busy;
  final ValueChanged<ActivitySection> onSection;
  final VoidCallback? onLearn;

  @override
  Widget build(BuildContext context) {
    final summary = snapshot.rewards;
    return switch (section) {
      ActivitySection.challenges => _Challenges(
        summary: summary,
        remindersEnabled:
            snapshot.preferences?.values[LearnerPreference.reminders],
        onSection: onSection,
        onLearn: onLearn,
      ),
      ActivitySection.shop => _Shop(summary: summary, bloc: bloc, busy: busy),
      ActivitySection.league => _League(
        league: summary?.game?.league,
        bloc: bloc,
        busy: busy,
        onLearn: onLearn,
      ),
      ActivitySection.friends => _Friends(
        goals: summary?.game?.friends,
        bloc: bloc,
        busy: busy,
        onLearn: onLearn,
      ),
      ActivitySection.reminders => _Reminders(
        plan: summary?.game?.reminder,
        enabled: snapshot.preferences?.values[LearnerPreference.reminders],
        goal: summary?.dailyGoalMinutes,
        bloc: bloc,
        busy: busy,
        onLearn: onLearn,
      ),
      _ => const _Unavailable('این بخش در دسترس نیست.'),
    };
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => GameCard(
    radius: 21,
    child: Row(
      children: [
        const GameBadge(Gr8Glyph.info),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: gameMuted(context))),
      ],
    ),
  );
}

/// Reference challenge title, shared missions, shortcuts and activity cards.
class _Challenges extends StatelessWidget {
  const _Challenges({
    this.summary,
    this.remindersEnabled,
    required this.onSection,
    this.onLearn,
  });

  final RewardSummary? summary;
  final bool? remindersEnabled;
  final ValueChanged<ActivitySection> onSection;
  final VoidCallback? onLearn;

  @override
  Widget build(BuildContext context) {
    final rewards = summary;
    final next = rewards?.nextLevelXp;
    final calendar = rewards?.game?.calendar;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final gap = MediaQuery.sizeOf(context).width >= 640 ? 20.0 : 16.0;
    final muted = gameMuted(context)?.copyWith(fontSize: 10);
    final note = gameMuted(context)?.copyWith(fontSize: 12, height: 1.9);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            const GameBadge(
              Gr8Glyph.star,
              key: Key('reference-challenge-title-icon'),
              warm: true,
              glyphSize: 28,
            ),
            Text(
              'چالش‌های من',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 24,
                height: 1.7,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'رقابت با خودت، نه فشار برای یادگیری.',
              style: gameMuted(context)?.copyWith(fontSize: 13),
            ),
          ],
        ),
        MissionCard(
          rewards: rewards,
          showInteractionNote: true,
          onQuest: onLearn == null ? null : (_) => onLearn!(),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 550 &&
                MediaQuery.textScalerOf(context).scale(16) <= 24;
            final links = [
              _ChallengeLink(
                key: const Key('game-open-shop'),
                title: 'پاداش‌ها',
                subtitle: '${gameNumber(rewards?.gemBalance)} جواهر',
                glyph: Gr8Glyph.gem,
                compact: wide,
                onTap: () => onSection(ActivitySection.shop),
              ),
              _ChallengeLink(
                key: const Key('game-open-league'),
                title: 'لیگ هفتگی',
                subtitle: 'رقابت اختیاری',
                glyph: Gr8Glyph.trophy,
                warm: true,
                compact: wide,
                onTap: () => onSection(ActivitySection.league),
              ),
              _ChallengeLink(
                key: const Key('game-open-friends'),
                title: 'چالش دوستانه',
                subtitle: 'یادگیری همراه هم',
                glyph: Gr8Glyph.users,
                mint: true,
                compact: wide,
                onTap: () => onSection(ActivitySection.friends),
              ),
            ];
            return Wrap(
              key: const Key('reference-challenge-shortcuts'),
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final link in links)
                  SizedBox(
                    width: wide
                        ? (constraints.maxWidth - 16) / 3
                        : constraints.maxWidth,
                    child: link,
                  ),
              ],
            );
          },
        ),
        _ChallengeCard(
          key: const Key('reference-challenge-streak'),
          kicker: 'استمرار یادگیری',
          title: rewards?.streakDays == null
              ? 'تقویم یادگیری'
              : '${gameNumber(rewards?.streakDays)} روز پشت سر هم!',
          emblem: Container(
            key: const Key('reference-challenge-flame'),
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFCE6CE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Gr8Icon(
              Gr8Glyph.flame,
              size: 37,
              color: Color(0xFFDF8C40),
            ),
          ),
          children: [
            Text(
              'فعالیت ثبت‌شده حساب در تقویم نمایش داده می‌شود.',
              style: note,
            ),
            if (calendar == null)
              const Text('تقویم فعالیت هنوز دریافت نشده است.')
            else ...[
              _Calendar(calendar: calendar),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 7,
                children: [
                  Text(
                    'بهترین زنجیره: ${gameNumber(calendar.bestStreak)} روز',
                    style: muted,
                  ),
                  Text(
                    '${gameNumber(calendar.days.length)} روز اخیر',
                    style: muted,
                  ),
                ],
              ),
            ],
          ],
        ),
        _ChallengeCard(
          key: const Key('reference-challenge-xp'),
          kicker: 'امتیاز تجربه',
          title: 'سطح ${gameNumber(rewards?.level)}',
          emblem: const GameBadge(Gr8Glyph.star, glyphSize: 27),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 7,
              children: [
                Text(
                  '${gameNumber(rewards?.xp)} XP',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 10,
                    color: colors.primary,
                  ),
                ),
                if (next != null && rewards != null)
                  Text(
                    '${gameNumber(next - rewards.xp)} تا سطح بعدی',
                    style: muted,
                  ),
              ],
            ),
            if (rewards?.game?.levelProgressPercent case final progress?)
              LinearProgressIndicator(
                key: const Key('reference-challenge-xp-progress'),
                value: progress / 100,
                minHeight: 7,
                borderRadius: BorderRadius.circular(100),
                color: BrandColors.primary,
                backgroundColor: colors.outlineVariant,
                semanticsLabel: 'پیشرفت سطح',
              ),
            Text(
              'امتیاز از فعالیت تأییدشده دریافت می‌شود؛ '
              'مرور دوباره پاداش تکراری ندارد.',
              style: note,
            ),
          ],
        ),
        _ChallengeLink(
          key: const Key('game-open-achievements'),
          title: 'تالار افتخار من',
          subtitle:
              '${gameNumber(rewards?.achievements.where((a) => a.earned).length)} نشان کسب شده',
          glyph: Gr8Glyph.star,
          glyphSize: 21,
          warm: true,
          onTap: () => onSection(ActivitySection.rewards),
        ),
        _ChallengeLink(
          key: const Key('game-open-reminders'),
          title: 'یادآوری یادگیری',
          subtitle: remindersEnabled == true ? 'فعال' : 'اختیاری و قابل تنظیم',
          glyph: Gr8Glyph.bell,
          glyphSize: 21,
          onTap: () => onSection(ActivitySection.reminders),
        ),
      ],
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.kicker,
    required this.title,
    required this.emblem,
    required this.children,
    super.key,
  });

  final String kicker;
  final String title;
  final Widget emblem;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GameCard(
    radius: 21,
    padding: MediaQuery.sizeOf(context).width <= 600 ? 12 : 15,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    kicker,
                    style: gameMuted(context)?.copyWith(fontSize: 10),
                  ),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 19,
                      height: 1.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            emblem,
          ],
        ),
        ...children,
      ],
    ),
  );
}

class _ChallengeLink extends StatelessWidget {
  const _ChallengeLink({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.onTap,
    this.glyphSize = 23,
    this.warm = false,
    this.mint = false,
    this.compact = false,
    super.key,
  });

  final String title;
  final String subtitle;
  final Gr8Glyph glyph;
  final VoidCallback onTap;
  final double glyphSize;
  final bool warm;
  final bool mint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final badge = GameBadge(
      glyph,
      warm: warm,
      mint: mint,
      glyphSize: glyphSize,
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(fontSize: 12),
        ),
        Text(subtitle, style: gameMuted(context)?.copyWith(fontSize: 10)),
      ],
    );
    return GameCard(
      radius: 16,
      padding: 11,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wrap = compact && constraints.maxWidth * .65 + 49 >
              constraints.maxWidth;
          if (wrap) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [badge, copy],
            );
          }
          return Row(
            children: [
              badge,
              const SizedBox(width: 10),
              Expanded(child: copy),
              if (!compact)
                Gr8Icon(
                  Gr8Glyph.chevronLeft,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar({required this.calendar});

  final RewardCalendar calendar;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 510),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = MediaQuery.textScalerOf(context).scale(16) > 24
                ? 4
                : 7;
            final size = (constraints.maxWidth - (columns - 1) * 5) / columns;
            return Wrap(
              key: const Key('reference-challenge-calendar'),
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final day in calendar.days)
                  Semantics(
                    label: '${day.date} ${day.active ? 'فعال' : 'بدون فعالیت'}',
                    child: Container(
                      key: ValueKey('calendar-day-${day.date}'),
                      width: size,
                      constraints: BoxConstraints(minHeight: size),
                      decoration: BoxDecoration(
                        color: day.active
                            ? const Color(0xFFF9D6A6)
                            : Theme.of(context).scaffoldBackgroundColor,
                        border: Border.all(
                          color: day.today
                              ? BrandColors.primary
                              : day.active
                              ? const Color(0xFFEDBC7B)
                              : colors.outlineVariant,
                          width: day.today ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 1,
                        children: [
                          Text(
                            gameNumber(int.parse(day.date.substring(8))),
                            style: TextStyle(
                              fontSize: 10,
                              color: day.active
                                  ? const Color(0xFF9A5C23)
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                          if (day.active)
                            const Gr8Icon(
                              Gr8Glyph.flame,
                              size: 15,
                              color: Color(0xFF9A5C23),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Shop extends StatefulWidget {
  const _Shop({this.summary, required this.bloc, required this.busy});

  final RewardSummary? summary;
  final ActivityBloc bloc;
  final bool busy;

  @override
  State<_Shop> createState() => _ShopState();
}

class _ShopState extends State<_Shop> {
  bool _ownedOnly = false;
  String? _confirmId;
  int? _confirmCost;

  void _clear() => setState(() {
    _confirmId = null;
    _confirmCost = null;
  });

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final shop = summary?.game?.shop;
    final balance = summary?.gemBalance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameHero(
          kicker: 'پاداش قدم‌های کوچیک',
          title: 'گنجینه من',
          subtitle: '${gameNumber(balance)} جواهر',
        ),
        const SizedBox(height: 8),
        Text(
          'جواهرها ارزش پولی ندارند و دسترسی به درس‌ها را تغییر نمی‌دهند.',
          style: gameMuted(context),
        ),
        const SizedBox(height: 12),
        if (shop == null)
          const _Unavailable('فهرست پاداش‌های حساب هنوز در دسترس نیست.')
        else ...[
          Wrap(
            spacing: 7,
            children: [
              ChoiceChip(
                label: const Text('همه آیتم‌ها'),
                selected: !_ownedOnly,
                onSelected: (_) {
                  setState(() => _ownedOnly = false);
                  _clear();
                },
              ),
              ChoiceChip(
                label: const Text('دارایی‌های من'),
                selected: _ownedOnly,
                onSelected: (_) {
                  setState(() => _ownedOnly = true);
                  _clear();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!shop.items.any((i) => !_ownedOnly || i.owned))
            const GameHero(
              kicker: 'همراه یادگیری GR8',
              title: 'گنجینه‌ات منتظرته',
              subtitle: 'هنوز آیتمی در این دسته وجود ندارد.',
              mood: CompanionMood.hello,
              tone: GameHeroTone.message,
            )
          else
            GameGrid(
              children: [
                for (final item in shop.items)
                  if (!_ownedOnly || item.owned)
                    GameCard(
                      radius: 19,
                      padding: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: GameMedal(
                              tone: item.tone,
                              glyph: Gr8Glyph.user,
                              frame: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            item.description,
                            textAlign: TextAlign.center,
                            style: gameMuted(context),
                          ),
                          const SizedBox(height: 8),
                          if (item.owned)
                            OutlinedButton(
                              onPressed:
                                  widget.busy ||
                                      !shop.canEquip ||
                                      shop.equippedId == item.id
                                  ? null
                                  : () => unawaited(
                                      widget.bloc.perform(
                                        ActivityAction.equipFrame,
                                        target: item.id,
                                      ),
                                    ),
                              child: Text(
                                shop.equippedId == item.id
                                    ? 'در حال استفاده'
                                    : 'استفاده از قاب',
                              ),
                            )
                          else ...[
                            FilledButton(
                              key: ValueKey('frame-buy-${item.id}'),
                              onPressed:
                                  widget.busy ||
                                      !shop.canPurchase ||
                                      balance == null ||
                                      balance < item.cost
                                  ? null
                                  : () => setState(() {
                                      _confirmId = item.id;
                                      _confirmCost = item.cost;
                                    }),
                              child: Text('${gameNumber(item.cost)} جواهر'),
                            ),
                            if (balance != null && balance < item.cost)
                              Text(
                                'جواهر کافی نیست',
                                style: gameMuted(context),
                              ),
                            if (_confirmId == item.id &&
                                _confirmCost == item.cost) ...[
                              const SizedBox(height: 8),
                              Text('کسر ${gameNumber(item.cost)} جواهر؟'),
                              FilledButton(
                                key: ValueKey('frame-confirm-${item.id}'),
                                onPressed:
                                    widget.busy ||
                                        !shop.canPurchase ||
                                        balance == null ||
                                        balance < item.cost
                                    ? null
                                    : () {
                                        _clear();
                                        unawaited(
                                          widget.bloc.perform(
                                            ActivityAction.purchaseFrame,
                                            target: item.id,
                                            expectedCost: item.cost,
                                          ),
                                        );
                                      },
                                child: const Text('تأیید'),
                              ),
                              OutlinedButton(
                                onPressed: _clear,
                                child: const Text('انصراف'),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
              ],
            ),
          const SizedBox(height: 12),
          GameSectionCard(
            kicker: 'دارایی‌های من',
            title: 'قاب فعلی پروفایل',
            glyph: Gr8Glyph.user,
            children: [
              for (final item in shop.items)
                if (item.id == shop.equippedId)
                  Center(
                    child: GameMedal(
                      tone: item.tone,
                      glyph: Gr8Glyph.user,
                      frame: true,
                    ),
                  ),
              if (shop.equippedId == null)
                const Center(child: Gr8Icon(Gr8Glyph.user, size: 42)),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed:
                    widget.busy || !shop.canEquip || shop.equippedId == null
                    ? null
                    : () => unawaited(
                        widget.bloc.perform(ActivityAction.equipFrame),
                      ),
                child: const Text('بازگشت به قاب پیش‌فرض'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _League extends StatelessWidget {
  const _League({
    this.league,
    required this.bloc,
    required this.busy,
    this.onLearn,
  });

  final WeeklyLeague? league;
  final ActivityBloc bloc;
  final bool busy;
  final VoidCallback? onLearn;

  @override
  Widget build(BuildContext context) {
    final value = league;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameHero(
          kicker: 'رقابت اختیاری',
          title: value?.title ?? 'لیگ هفتگی',
          subtitle: value?.periodLabel ?? 'اطلاعات هفته هنوز دریافت نشده است.',
          tone: GameHeroTone.league,
        ),
        const SizedBox(height: 12),
        if (value == null)
          const _Unavailable('لیگ هفتگی حساب در دسترس نیست.')
        else ...[
          GameCard(
            radius: 21,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  key: const Key('league-participation'),
                  title: const Text('شرکت در لیگ همین هفته'),
                  value: value.joined,
                  onChanged: busy || !value.canChangeParticipation
                      ? null
                      : (enabled) => unawaited(
                          bloc.perform(
                            ActivityAction.leagueParticipation,
                            enabled: enabled,
                          ),
                        ),
                ),
                Text(
                  'امتیاز همین هفته، نه کل XP. عضویت و خروج اختیاری است.',
                  style: gameMuted(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (value.joined) ...[
            GameSectionCard(
              kicker: '${gameNumber(value.weekXp)} XP این هفته',
              title:
                  'رتبه ${gameNumber(value.entries.singleWhere((e) => e.self).rank)}',
              glyph: Gr8Glyph.trophy,
              warm: true,
              children: [
                for (final entry in value.entries)
                  GameCard(
                    radius: 13,
                    color: entry.self
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                    child: Row(
                      children: [
                        Text(gameNumber(entry.rank)),
                        const SizedBox(width: 8),
                        const GameBadge(Gr8Glyph.user),
                        const SizedBox(width: 8),
                        Expanded(child: Text(entry.label)),
                        Text('${gameNumber(entry.xp)} XP'),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: onLearn,
                  child: const Text('ادامه یادگیری'),
                ),
              ],
            ),
          ] else
            const GameHero(
              kicker: 'همراه یادگیری GR8',
              title: 'رقابت، انتخاب توئه',
              subtitle:
                  'بدون عضویت در لیگ هم تمام درس‌ها و پاداش‌های آموزشی در دسترس‌اند.',
              mood: CompanionMood.hello,
              tone: GameHeroTone.message,
            ),
        ],
      ],
    );
  }
}

class _Friends extends StatelessWidget {
  const _Friends({
    this.goals,
    required this.bloc,
    required this.busy,
    this.onLearn,
  });

  final FriendGoals? goals;
  final ActivityBloc bloc;
  final bool busy;
  final VoidCallback? onLearn;

  @override
  Widget build(BuildContext context) {
    final value = goals;
    final activeId = value?.activeId;
    final active = activeId == null
        ? null
        : value?.choices.singleWhere((g) => g.id == activeId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameHero(
          kicker: 'با هم، نه علیه هم',
          title: 'چالش دوستانه',
          subtitle: value?.periodLabel ?? 'هدف مشترک هفتگی',
          mood: CompanionMood.study,
        ),
        const SizedBox(height: 12),
        if (value == null)
          const _Unavailable('چالش‌های مجاز حساب هنوز دریافت نشده‌اند.')
        else if (active == null)
          GameSectionCard(
            kicker: 'یادگیری همراه هم',
            title: 'یک هدف مشترک انتخاب کن',
            glyph: Gr8Glyph.users,
            children: [
              if (value.choices.isEmpty)
                const Text('هدف مشترکی برای انتخاب وجود ندارد.'),
              for (final goal in value.choices) ...[
                GameCard(
                  radius: 13,
                  child: Row(
                    children: [
                      const GameBadge(Gr8Glyph.bookOpen),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              goal.title,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            Text(goal.description, style: gameMuted(context)),
                            Text(
                              goal.companionLabel,
                              style: gameMuted(context),
                            ),
                            OutlinedButton(
                              key: ValueKey('goal-join-${goal.id}'),
                              onPressed: busy || !value.canJoin
                                  ? null
                                  : () => unawaited(
                                      bloc.perform(
                                        ActivityAction.joinFriendGoal,
                                        target: goal.id,
                                      ),
                                    ),
                              child: const Text('پیوستن'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          )
        else
          GameSectionCard(
            kicker: active.companionLabel,
            title: active.title,
            glyph: Gr8Glyph.users,
            children: [
              Text(active.description),
              const SizedBox(height: 8),
              Text(
                'من · ${gameNumber(value.ownProgress)} از ${gameNumber(active.target)}',
              ),
              LinearProgressIndicator(
                value: value.ownProgress! / active.target,
              ),
              const SizedBox(height: 8),
              Text(
                'همراه · ${gameNumber(value.peerProgress)} از ${gameNumber(active.target)}',
              ),
              LinearProgressIndicator(
                value: value.peerProgress! / active.target,
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: onLearn,
                child: const Text('ادامه یادگیری'),
              ),
              OutlinedButton(
                onPressed: busy || !value.canLeave
                    ? null
                    : () => unawaited(
                        bloc.perform(
                          ActivityAction.leaveFriendGoal,
                          target: active.id,
                        ),
                      ),
                child: const Text('خروج از چالش'),
              ),
            ],
          ),
        const SizedBox(height: 8),
        Text(
          'این بخش تنها همراهان مجاز را نمایش می‌دهد؛ دسترسی به مخاطبین ندارد و خروج از چالش اختیاری است.',
          style: gameMuted(context),
        ),
      ],
    );
  }
}

class _Reminders extends StatefulWidget {
  const _Reminders({
    this.plan,
    this.enabled,
    this.goal,
    required this.bloc,
    required this.busy,
    this.onLearn,
  });

  final ReminderPlan? plan;
  final bool? enabled;
  final int? goal;
  final ActivityBloc bloc;
  final bool busy;
  final VoidCallback? onLearn;

  @override
  State<_Reminders> createState() => _RemindersState();
}

class _RemindersState extends State<_Reminders> {
  bool _preview = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final enabled = widget.enabled;
    final canEdit = !widget.busy && plan != null && plan.canEdit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GameHero(
          kicker: 'همراه یادگیری GR8',
          title: 'با هم یادگیری رو به عادت تبدیل کنیم',
          subtitle:
              'زمانی رو انتخاب کن که به برنامه زندگی‌ات می‌خوره. هر وقت خواستی می‌تونی خاموشش کنی.',
          tone: GameHeroTone.message,
          mood: CompanionMood.hello,
        ),
        const SizedBox(height: 12),
        GameSectionCard(
          kicker: 'انتخاب خودت',
          title: 'یادآوری یادگیری',
          glyph: Gr8Glyph.bell,
          warm: true,
          children: [
            if (enabled == null)
              const _Unavailable('تنظیمات یادآوری هنوز دریافت نشده‌اند.')
            else
              SwitchListTile(
                key: const Key('reminder-opt-in'),
                title: const Text('تمایل به یادآوری'),
                value: enabled,
                onChanged: widget.busy
                    ? null
                    : (value) {
                        setState(() => _preview = false);
                        unawaited(
                          widget.bloc.perform(
                            ActivityAction.preference,
                            preference: LearnerPreference.reminders,
                            enabled: value,
                          ),
                        );
                      },
              ),
            if (enabled == true && plan == null)
              const _Unavailable('برنامه زمان‌بندی هنوز در دسترس نیست.')
            else if (enabled == true && plan != null) ...[
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'زمان پیشنهادی (ساعت محلی)',
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    key: const Key('reminder-time'),
                    value: plan.minuteOfDay,
                    isExpanded: true,
                    onChanged: canEdit
                        ? (minute) {
                            if (minute == null) return;
                            setState(() => _preview = false);
                            unawaited(
                              widget.bloc.perform(
                                ActivityAction.reminderSchedule,
                                minuteOfDay: minute,
                                weekdayMask: plan.weekdayMask,
                              ),
                            );
                          }
                        : null,
                    items: [
                      for (var minute = 0; minute < 1440; minute += 30)
                        DropdownMenuItem(
                          value: minute,
                          child: Text(
                            '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}',
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (final (index, label) in [
                    'ش',
                    'ی',
                    'د',
                    'س',
                    'چ',
                    'پ',
                    'ج',
                  ].indexed)
                    FilterChip(
                      key: ValueKey('reminder-day-$index'),
                      label: Text(label),
                      selected: (plan.weekdayMask & (1 << index)) != 0,
                      onSelected: canEdit
                          ? (_) {
                              setState(() => _preview = false);
                              unawaited(
                                widget.bloc.perform(
                                  ActivityAction.reminderSchedule,
                                  minuteOfDay: plan.minuteOfDay,
                                  weekdayMask: plan.weekdayMask ^ (1 << index),
                                ),
                              );
                            }
                          : null,
                    ),
                ],
              ),
              if (plan.weekdayMask == 0)
                const Text(
                  'هیچ روزی انتخاب نشده؛ یادآوری پیشنهادی غیرفعال است.',
                ),
            ],
            const SizedBox(height: 8),
            if (widget.goal != null)
              Text('هدف انتخابی: ${gameNumber(widget.goal)} دقیقه در روز.'),
            Text(
              'حداکثر یک یادآوری پیشنهادی در روز؛ دریافت پیشنهاد از سرور است.',
              style: gameMuted(context),
            ),
            const SizedBox(height: 10),
            FilledButton(
              key: const Key('reminder-preview'),
              onPressed:
                  widget.busy ||
                      enabled != true ||
                      plan == null ||
                      plan.weekdayMask == 0
                  ? null
                  : () => setState(() => _preview = true),
              child: const Text('پیش‌نمایش یادآوری'),
            ),
            if (_preview && enabled == true && plan != null) ...[
              const SizedBox(height: 8),
              GameHero(
                kicker: 'همراه یادگیری GR8',
                title: plan.suggestionTitle ?? 'فعلاً یادآوری لازم نیست',
                subtitle:
                    plan.suggestionBody ??
                    'پیشنهاد فعالی برای امروز دریافت نشده است.',
                tone: GameHeroTone.message,
                mood: plan.suggestionTitle == null
                    ? CompanionMood.rest
                    : CompanionMood.study,
              ),
              if (plan.canDismissToday) ...[
                OutlinedButton(
                  onPressed: widget.busy
                      ? null
                      : () {
                          setState(() => _preview = false);
                          unawaited(
                            widget.bloc.perform(ActivityAction.dismissReminder),
                          );
                        },
                  child: const Text('امروز نه'),
                ),
              ],
              if (plan.suggestionTitle != null)
                FilledButton(
                  onPressed: widget.onLearn,
                  child: const Text('بریم یاد بگیریم'),
                ),
            ],
            const SizedBox(height: 10),
            const GameLink(
              title: 'یادآوری روی همه دستگاه‌ها',
              subtitle:
                  'اعلان سیستم‌عامل فقط با مجوز و پشتیبانی واقعی دستگاه فعال می‌شود. این صفحه تنظیمات حساب و پیش‌نمایش را نمایش می‌دهد.',
              glyph: Gr8Glyph.shieldCheck,
              onTap: null,
            ),
          ],
        ),
      ],
    );
  }
}
