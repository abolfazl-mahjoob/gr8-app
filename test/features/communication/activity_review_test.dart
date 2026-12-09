import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/app/router/learner_destinations.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/design_system/theme/brand_theme_control.dart';
import 'package:gr8_app/features/communication/domain/activity.dart';
import 'package:gr8_app/features/communication/presentation/activity_page.dart';
import 'package:gr8_app/features/settings/domain/learner_preferences.dart';

import '../../support/brand_review.dart';
import 'activity_fixture.dart';

const capture = bool.fromEnvironment('GR8_CAPTURE_ACTIVITY');
const surface = Key('activity-review');

Future<void> save(WidgetTester tester, String name) => saveReview(
  tester,
  name,
  capture: capture,
  surface: surface,
  directoryName: 'activity-review',
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Widget host(Widget child, {bool systemTheme = false}) => RepaintBoundary(
  key: surface,
  child: MaterialApp(
    locale: const Locale('fa'),
    supportedLocales: const [Locale('fa')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(systemTheme ? Brightness.light : Brightness.dark),
    darkTheme: buildAppTheme(Brightness.dark),
    themeMode: systemTheme ? ThemeMode.system : ThemeMode.dark,
    home: RepositoryProvider.value(
      value: const LearnerFeatures(
        discovery: true,
        library: true,
        activity: true,
      ),
      child: child,
    ),
  ),
);

void main() {
  testWidgets('reference game pages and server-confirmed actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );
    await prepareReviewFonts(tester, capture: capture);
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity);
    tester.view.physicalSize = const Size(1440, 900);
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    await tester.pumpWidget(
      host(
        ActivityPage(
          access: source,
          currentIdentity: () => identity,
          initialSection: ActivitySection.challenges,
        ),
        systemTheme: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('چالش‌های من'), findsOneWidget);
    expect(find.text('مأموریت‌های امروز'), findsOneWidget);
    final title = find.byKey(const Key('reference-challenge-title-icon'));
    final missions = find.byKey(const Key('reference-daily-missions'));
    final shortcuts = find.byKey(const Key('reference-challenge-shortcuts'));
    final shop = find.byKey(const Key('game-open-shop'));
    final league = find.byKey(const Key('game-open-league'));
    final streak = find.byKey(const Key('reference-challenge-streak'));
    final flame = find.byKey(const Key('reference-challenge-flame'));
    final calendar = find.byKey(const Key('reference-challenge-calendar'));
    final day = find.byKey(const ValueKey('calendar-day-2026-12-08'));
    final xp = find.byKey(const Key('reference-challenge-xp'));
    final xpBar = find.byKey(const Key('reference-challenge-xp-progress'));
    expect(tester.getSize(title), const Size(39, 39));
    expect(tester.getSize(flame), const Size(64, 64));
    expect(tester.getSize(calendar).width, closeTo(510, .01));
    expect(tester.getSize(day).width, closeTo(480 / 7, .01));
    expect(tester.getSize(day).height, closeTo(480 / 7, .01));
    expect(tester.getSize(xpBar).height, 7);
    expect(tester.getTopLeft(shop).dy, tester.getTopLeft(league).dy);
    expect(
      tester.getTopLeft(missions).dy,
      lessThan(tester.getTopLeft(shortcuts).dy),
    );
    expect(
      tester.getTopLeft(shortcuts).dy,
      lessThan(tester.getTopLeft(streak).dy),
    );
    expect(tester.getTopLeft(streak).dy, lessThan(tester.getTopLeft(xp).dy));
    expect(source.commands, isEmpty);
    await save(tester, '06-challenges-desktop');
    await tester.ensureVisible(calendar);
    await tester.pumpAndSettle();
    await save(tester, '21-challenges-calendar-desktop-dark');
    await tester.ensureVisible(xp);
    await tester.pumpAndSettle();
    await save(tester, '22-challenges-xp-desktop-dark');
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.light;
    await tester.pumpAndSettle();
    await save(tester, '23-challenges-xp-desktop-light');
    await tester.ensureVisible(calendar);
    await tester.pumpAndSettle();
    await save(tester, '24-challenges-calendar-desktop-light');
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await save(tester, '25-challenges-desktop-light');
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(shop).dy, lessThan(tester.getTopLeft(league).dy));
    expect(tester.getSize(day).width, closeTo(tester.getSize(day).height, .01));
    await save(tester, '26-challenges-mobile-light');
    await tester.ensureVisible(calendar);
    await tester.pumpAndSettle();
    await save(tester, '27-challenges-calendar-mobile-light');
    await tester.ensureVisible(xp);
    await tester.pumpAndSettle();
    await save(tester, '28-challenges-xp-mobile-light');
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    await tester.pumpAndSettle();
    await save(tester, '29-challenges-xp-mobile-dark');
    await tester.ensureVisible(calendar);
    await tester.pumpAndSettle();
    await save(tester, '30-challenges-calendar-mobile-dark');
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await save(tester, '07-challenges-mobile');
    tester.view.physicalSize = const Size(320, 640);
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await save(tester, '31-challenges-large-text');
    tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const Key('game-open-achievements')));
    expect(find.text('تالار افتخار من'), findsOneWidget);
    final achievementHero = find.byKey(
      const Key('reference-achievement-hero'),
    );
    final achievementGrid = find.byKey(
      const Key('reference-achievement-grid'),
    );
    final companion = find.byKey(
      const Key('reference-achievement-companion'),
    );
    final earnedCard = find.byKey(const ValueKey('reference-achievement-a1'));
    final nextCard = find.byKey(const ValueKey('reference-achievement-a2'));
    final earnedMedal = find.byKey(const ValueKey('reference-medal-a1'));
    final nextMedal = find.byKey(const ValueKey('reference-medal-a2'));
    final earnedBar = find.byKey(
      const ValueKey('reference-medal-progress-a1'),
    );
    final nextBar = find.byKey(const ValueKey('reference-medal-progress-a2'));
    final totalBar = find.byKey(
      const Key('reference-achievement-total-progress'),
    );
    expect(tester.getSize(companion), const Size(80, 80));
    expect(tester.getSize(earnedMedal), const Size(58, 58));
    expect(tester.getSize(nextMedal), const Size(58, 58));
    expect(tester.getSize(earnedBar).height, 5);
    expect(tester.getSize(totalBar).height, 7);
    expect(tester.widget<LinearProgressIndicator>(totalBar).value, .5);
    expect(tester.widget<LinearProgressIndicator>(earnedBar).value, 1);
    expect(tester.widget<LinearProgressIndicator>(nextBar).value, 1 / 3);
    expect(
      tester.getSize(earnedCard).width,
      closeTo((tester.getSize(achievementGrid).width - 10) / 2, .01),
    );
    expect(tester.getSize(earnedCard).height, tester.getSize(nextCard).height);
    expect(tester.getTopLeft(earnedBar).dy, tester.getTopLeft(nextBar).dy);
    await save(tester, '08-achievements-mobile');
    await tester.ensureVisible(earnedCard);
    await tester.pumpAndSettle();
    await save(tester, '32-achievements-grid-mobile-dark');
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.light;
    await tester.pumpAndSettle();
    await save(tester, '33-achievements-grid-mobile-light');
    await tester.ensureVisible(achievementHero);
    await tester.pumpAndSettle();
    await save(tester, '34-achievements-mobile-light');
    tester.view.physicalSize = const Size(600, 900);
    await tester.pumpAndSettle();
    expect(tester.getSize(earnedMedal), const Size(58, 58));
    tester.view.physicalSize = const Size(601, 900);
    await tester.pumpAndSettle();
    expect(tester.getSize(earnedMedal), const Size(64, 64));
    expect(tester.getSize(companion), const Size(104, 104));
    tester.view.physicalSize = const Size(1023, 900);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(earnedCard).width,
      closeTo((tester.getSize(achievementGrid).width - 10) / 2, .01),
    );
    tester.view.physicalSize = const Size(1024, 900);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(earnedCard).width,
      closeTo((tester.getSize(achievementGrid).width - 20) / 3, .01),
    );
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    await save(tester, '35-achievements-desktop-light');
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    await tester.pumpAndSettle();
    await save(tester, '36-achievements-desktop-dark');
    tester.view.physicalSize = const Size(320, 640);
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(earnedCard).width,
      closeTo(tester.getSize(achievementGrid).width, .01),
    );
    await save(tester, '37-achievements-large-text');
    tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tap(tester, find.text('کسب‌شده'));
    expect(find.text('مسیر یادگیری'), findsNothing);
    expect(find.text('اولین گام'), findsOneWidget);
    await tap(tester, find.text('در مسیر'));
    expect(find.text('اولین گام'), findsNothing);
    expect(find.text('مسیر یادگیری'), findsOneWidget);
    // The shared HUD opens the shop, and purchase requires a second action.
    await tap(tester, find.text('۵۰'));
    expect(find.text('گنجینه من'), findsOneWidget);
    await save(tester, '09-shop-mobile');
    await tap(tester, find.byKey(const ValueKey('frame-buy-sprout')));
    expect(source.gems, 50);
    await tap(tester, find.byKey(const ValueKey('frame-confirm-sprout')));
    expect(source.gems, 35);
    await tap(tester, find.text('استفاده از قاب'));
    expect(source.equippedFrame, 'sprout');
    await tap(tester, find.text('بازگشت به قاب پیش‌فرض'));
    expect(source.equippedFrame, isNull);
    await tap(tester, find.text('۲۴۰'));
    await tap(tester, find.byKey(const Key('game-open-league')));
    expect(find.text('رقابت، انتخاب توئه'), findsOneWidget);
    await save(tester, '10-league-optout-mobile');
    await tap(tester, find.byKey(const Key('league-participation')));
    expect(source.leagueJoined, isTrue);
    expect(find.text('رتبه ۲'), findsOneWidget);
    await save(tester, '11-league-joined-mobile');
    await tap(tester, find.byKey(const Key('league-participation')));
    expect(source.leagueJoined, isFalse);
    await tap(tester, find.text('۲۴۰'));
    await tap(tester, find.byKey(const Key('game-open-friends')));
    await save(tester, '12-friend-goals-mobile');
    await tap(tester, find.byKey(const ValueKey('goal-join-three-lessons')));
    expect(source.activeGoal, 'three-lessons');
    await save(tester, '13-friend-active-mobile');
    await tap(tester, find.text('خروج از چالش'));
    expect(source.activeGoal, isNull);
    await tap(tester, find.text('۲۴۰'));
    await tap(tester, find.byKey(const Key('game-open-reminders')));
    await tap(tester, find.byKey(const ValueKey('reminder-day-0')));
    expect(source.reminderDays, 126);
    await tap(tester, find.byKey(const Key('reminder-preview')));
    expect(find.text('یه قدم کوچیک امروز'), findsOneWidget);
    await save(tester, '14-reminders-mobile');
    await tap(tester, find.text('امروز نه'));
    expect(source.reminderDismissed, isTrue);
    expect(source.gems, 35);
    expect(source.snapshot().rewards?.xp, 240);
    source.events.add(null);
    await tester.pumpAndSettle();
    expect(find.text('ارتباط با فعالیت‌های حساب برقرار نیست.'), findsOneWidget);
    expect(find.text('یه قدم کوچیک امروز'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('responsive rewards, inbox, notices and server mutations', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await prepareReviewFonts(tester, capture: capture);
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity);
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    await tester.pumpWidget(
      host(
        ActivityPage(
          access: source,
          currentIdentity: () => identity,
          initialSection: ActivitySection.messages,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('۲۴۰'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('thread')));
    await save(tester, '02-inbox-desktop');
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    await tap(tester, find.text('پیام‌های قبلی'));
    expect(find.text('به کلاس خوش آمدید.'), findsOneWidget);
    final composer = find.byKey(const Key('activity-message'));
    await tester.ensureVisible(composer);
    await tester.enterText(composer, 'تمرین انجام شد');
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const Key('activity-send')));
    expect(source.commands.single.action, ActivityAction.send);
    expect(source.messages.last.text, 'تمرین انجام شد');
    await save(tester, '03-inbox-mobile');
    await tap(tester, find.byTooltip('بازگشت به گفتگوها'));
    await tap(tester, find.text('گفتگوی جدید'));
    final newMessage = find.byKey(const Key('activity-new-message'));
    await tester.ensureVisible(newMessage);
    await tester.enterText(newMessage, 'سؤال جدید');
    await tester.pumpAndSettle();
    await tap(tester, find.text('شروع گفتگو'));
    expect(source.startedConversation, isTrue);
    await tap(
      tester,
      find.byKey(const ValueKey(ActivitySection.notifications)),
    );
    await tap(tester, find.byKey(const ValueKey('notice-n1')));
    expect(source.readNotice, isTrue);
    await save(tester, '04-notices-mobile');
    source.events.add(null);
    await tester.pumpAndSettle();
    expect(find.text('ارتباط با فعالیت‌های حساب برقرار نیست.'), findsOneWidget);
    expect(find.text('یادآوری کلاس'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings uses the existing theme owner and remote preference', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await prepareReviewFonts(tester, capture: capture);
    final identity = fixtureIdentity();
    final source = FixtureActivity(identity);
    var mode = ThemeMode.system;
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => BrandThemeControl(
            onToggle: (_) {},
            mode: mode,
            onSelect: (value) => setState(() => mode = value),
            child: ActivityPage(
              settingsOnly: true,
              access: source,
              currentIdentity: () => identity,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey(ThemeMode.dark)));
    expect(mode, ThemeMode.dark);
    final reminder = find.byKey(const ValueKey(LearnerPreference.reminders));
    await tap(tester, reminder);
    expect(source.preferences[LearnerPreference.reminders], isFalse);
    await save(tester, '05-settings-mobile');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
