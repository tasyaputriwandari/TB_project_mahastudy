import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahastudy/data/mock_data.dart';
import 'package:mahastudy/data/session_helper.dart';
import 'package:mahastudy/models/study_plan_item.dart';
import 'package:mahastudy/models/user_model.dart';
import 'package:mahastudy/screens/belajar/progres_belajar_screen.dart';
import 'package:mahastudy/screens/belajar/weekly_recap_screen.dart';
import 'package:mahastudy/screens/home/home_screen.dart';
import 'package:mahastudy/screens/main_navigation_screen.dart';
import 'package:mahastudy/screens/splash_screen.dart';
import 'package:mahastudy/widgets/weekly_productivity_recap_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockData().hasSavedSession = false;
  });

  test('SessionHelper saves, loads, and clears user login session', () async {
    const testUser = UserModel(
      id: 'u_tasya',
      name: 'Tasya Putri',
      email: 'tasya@mahasiswa.ac.id',
      major: 'Sistem Informasi',
    );

    await SessionHelper.saveLoginSession(testUser);
    final loaded = await SessionHelper.loadLoginSession();
    expect(loaded.isLoggedIn, isTrue);
    expect(loaded.user?.name, 'Tasya Putri');
    expect(loaded.user?.major, 'Sistem Informasi');

    await SessionHelper.clearLoginSession();
    final afterClear = await SessionHelper.loadLoginSession();
    expect(afterClear.isLoggedIn, isFalse);
    expect(afterClear.user, isNull);
  });

  testWidgets(
    'SplashScreen skips LoginScreen when saved session is active',
    (WidgetTester tester) async {
      MockData().hasSavedSession = true;

      await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigationScreen), findsOneWidget);
      MockData().hasSavedSession = false;
    },
  );

  test('recordStudySession updates study plan minutes and weekly study hours',
      () {
    final mock = MockData();
    final beforeMinutes = mock.weeklyStudyMinutes;
    final plan = StudyPlanItem(
      id: 'sp_test_1',
      courseCode: 'PM',
      courseName: 'Pemrograman Mobile',
      topic: 'Integrasi SQLite & Notifikasi',
      scheduledTime: 'Hari ini, 20:00',
      durationMinutes: 30,
    );
    mock.addStudyPlan(plan);

    final updated = mock.recordStudySession(
      plan: plan,
      courseCode: plan.courseCode,
      courseName: plan.courseName,
      topic: plan.topic,
      completedMinutes: 30,
    );

    expect(updated?.completedMinutes, 30);
    expect(updated?.isCompleted, isTrue);
    expect(mock.weeklyStudyMinutes, beforeMinutes + 30);
  });

  testWidgets(
    'HomeScreen renders WeeklyProductivityRecapCard and navigates to WeeklyRecapScreen',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(onNavigateTab: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WeeklyProductivityRecapCard), findsOneWidget);
      expect(find.text('Weekly Productivity Recap'), findsOneWidget);
      expect(find.text('Grafik Jam Belajar Minggu Ini'), findsOneWidget);

      await tester.ensureVisible(find.byType(WeeklyProductivityRecapCard));
      await tester.tap(find.byType(WeeklyProductivityRecapCard));
      await tester.pumpAndSettle();

      expect(find.byType(WeeklyRecapScreen), findsOneWidget);
      expect(
        find.text('Perbandingan Tugas Selesai vs Jam Belajar'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ProgresBelajarScreen displays timer history section',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ProgresBelajarScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Progres Aktivitas Belajar'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Riwayat Timer Fokus'),
        200,
      );
      expect(find.text('Riwayat Timer Fokus'), findsOneWidget);
    },
  );
}
