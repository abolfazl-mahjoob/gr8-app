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

Widget host(Widget child) => RepaintBoundary(
  key: surface,
  child: MaterialApp(
    locale: const Locale('fa'),
    supportedLocales: const [Locale('fa')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(Brightness.dark),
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
          initialSection: ActivitySection.challenges,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('چالش‌های من'), findsOneWidget);
    expect(find.text('مأموریت‌های امروز'), findsOneWidget);
    await save(tester, '06-challenges-desktop');
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    await save(tester, '07-challenges-mobile');
    await tap(tester, find.byKey(const Key('game-open-achievements')));
    expect(find.text('تالار افتخار من'), findsOneWidget);
    await save(tester, '08-achievements-mobile');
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
