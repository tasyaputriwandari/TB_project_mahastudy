import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mahastudy/data/mock_data.dart';
import 'package:mahastudy/models/schedule_item.dart';
import 'package:mahastudy/screens/auth/login_screen.dart';
import 'package:mahastudy/screens/belajar/belajar_screen.dart';
import 'package:mahastudy/screens/belajar/weekly_recap_screen.dart';
import 'package:mahastudy/screens/home/home_screen.dart';
import 'package:mahastudy/screens/jadwal/add_schedule_screen.dart';
import 'package:mahastudy/screens/jadwal/smart_agenda_screen.dart';
import 'package:mahastudy/screens/tugas/tugas_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('BB-01: Login dengan akun tidak terdaftar ditolak', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    final emailField = find.byType(TextField).at(0);
    final passwordField = find.byType(TextField).at(1);
    await tester.enterText(emailField, 'tidak_terdaftar@kampus.ac.id');
    await tester.enterText(passwordField, 'password123');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Akun Belum Terdaftar'), findsOneWidget);
    expect(find.text('Buat Akun Terlebih Dahulu'), findsOneWidget);
  });

  testWidgets('BB-02: HomeScreen menampilkan Hero Card, Smart Daily Agenda, Risk Banner & Recap',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(onNavigateTab: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Halo,'), findsOneWidget);
    expect(find.text('Smart Daily Agenda'), findsOneWidget);
    expect(find.text('Deadline terdekat'), findsWidgets);
    expect(find.text('Berisiko telat'), findsWidgets);
    expect(find.text('Weekly Productivity Recap'), findsOneWidget);
  });

  testWidgets('BB-03: AddScheduleScreen mendeteksi bentrok jadwal pada hari yang sama',
      (tester) async {
    final existing = [
      const ScheduleItem(
        id: 's_test',
        title: 'Basis Data',
        subtitle: 'Kuliah • Lab Komputer 1',
        time: '08:00 - 09:40',
        day: 'Senin',
        room: 'Lab Komputer 1',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: AddScheduleScreen(
          existingSchedules: existing,
          scheduleToEdit: const ScheduleItem(
            id: 's_new',
            title: 'Pemrograman Web',
            subtitle: 'Kuliah • Lab Komputer 2',
            time: '08:30 - 10:00',
            day: 'Senin',
            room: 'Lab Komputer 2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Bentrok dengan jadwal Basis Data'), findsOneWidget);
  });

  testWidgets('BB-04: SmartAgendaScreen menampilkan agenda lintas modul dan filter bekerja',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SmartAgendaScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Smart Daily Agenda'), findsOneWidget);
    final tugasChip = find.text('Tugas');
    expect(tugasChip, findsWidgets);
    await tester.tap(tugasChip.first);
    await tester.pumpAndSettle();
  });

  testWidgets('BB-05: TugasScreen search bar menyaring daftar tugas', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TugasScreen()));
    await tester.pumpAndSettle();

    final searchField = find.byType(TextField);
    expect(searchField, findsOneWidget);
    await tester.enterText(searchField, 'Statistika');
    await tester.pumpAndSettle();

    expect(find.textContaining('Statistika'), findsWidgets);
  });

  testWidgets('BB-06: BelajarScreen dan WeeklyRecapScreen tampil tanpa error', (tester) async {
    MockData(); // ensure singleton initialized
    await tester.pumpWidget(const MaterialApp(home: BelajarScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Rencana Belajar'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: WeeklyRecapScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Productivity Recap'), findsOneWidget);
  });
}
