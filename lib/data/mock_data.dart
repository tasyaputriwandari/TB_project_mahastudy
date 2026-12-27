import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/course.dart';
import '../models/notification_item.dart';
import '../models/schedule_item.dart';
import '../models/study_plan_item.dart';
import '../models/study_session_log.dart';
import '../models/task_item.dart';
import '../models/user_model.dart';
import 'database_helper.dart';
import 'session_helper.dart';

class MockUserAccount {
  final UserModel user;
  final String password;

  const MockUserAccount({
    required this.user,
    required this.password,
  });

  Map<String, dynamic> toMap() => {
        'user': user.toMap(),
        'password': password,
      };

  factory MockUserAccount.fromMap(Map<String, dynamic> map) {
    final userMap = map['user'] is Map
        ? Map<String, dynamic>.from(map['user'] as Map)
        : <String, dynamic>{};
    return MockUserAccount(
      user: UserModel.fromMap(userMap),
      password: map['password']?.toString() ?? '',
    );
  }
}

class ActiveStudySession {
  final String? planId;
  final String courseCode;
  final String courseName;
  final String topic;
  final int totalSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final DateTime? targetEndTime;

  const ActiveStudySession({
    this.planId,
    required this.courseCode,
    required this.courseName,
    required this.topic,
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.isRunning,
    this.targetEndTime,
  });

  int get currentRemainingSeconds {
    if (isRunning && targetEndTime != null) {
      return targetEndTime!.difference(DateTime.now()).inSeconds.clamp(0, totalSeconds);
    }
    return remainingSeconds.clamp(0, totalSeconds);
  }

  int get elapsedSeconds => (totalSeconds - currentRemainingSeconds).clamp(0, totalSeconds);

  int get elapsedMinutes => elapsedSeconds ~/ 60;

  Map<String, dynamic> toMap() => {
        'planId': planId,
        'courseCode': courseCode,
        'courseName': courseName,
        'topic': topic,
        'totalSeconds': totalSeconds,
        'remainingSeconds': remainingSeconds,
        'isRunning': isRunning,
        'targetEndTime': targetEndTime?.toIso8601String(),
      };

  factory ActiveStudySession.fromMap(Map<String, dynamic> map) {
    return ActiveStudySession(
      planId: map['planId']?.toString(),
      courseCode: map['courseCode']?.toString() ?? '',
      courseName: map['courseName']?.toString() ?? 'Mata Kuliah',
      topic: map['topic']?.toString() ?? '',
      totalSeconds: (map['totalSeconds'] as num?)?.toInt() ?? 1500,
      remainingSeconds: (map['remainingSeconds'] as num?)?.toInt() ?? 1500,
      isRunning: map['isRunning'] == true,
      targetEndTime: map['targetEndTime'] != null
          ? DateTime.tryParse(map['targetEndTime'].toString())
          : null,
    );
  }
}

class MockData extends ChangeNotifier {
  static final MockData _instance = MockData._internal();
  factory MockData() => _instance;
  MockData._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper();
  bool _isDbInitialized = false;
  bool _isSessionInitialized = false;
  static const String _activeStudySessionKey = 'mahastudy_active_study_session';
  ActiveStudySession? activeStudySession;

  void Function(StudyPlanItem plan, DateTime? scheduledAt)? onStudyPlanScheduled;
  void Function(ScheduleItem schedule)? onScheduleSaved;
  void Function(TaskItem task)? onTaskSaved;

  static List<StudySessionLog> _buildDefaultStudySessions() {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return [
      StudySessionLog(
        id: 'ss1',
        planId: 'sp1',
        courseCode: 'PW',
        courseName: 'Pemrograman Web',
        topic: 'Slicing UI & Navigasi',
        durationMinutes: 90,
        completedAt: monday.add(const Duration(hours: 19)),
      ),
      StudySessionLog(
        id: 'ss2',
        planId: 'sp2',
        courseCode: 'ST',
        courseName: 'Statistika',
        topic: 'Latihan Regresi Bab 4',
        durationMinutes: 120,
        completedAt: monday.add(const Duration(days: 1, hours: 14)),
      ),
      StudySessionLog(
        id: 'ss3',
        planId: 'sp3',
        courseCode: 'BD',
        courseName: 'Basis Data',
        topic: 'Normalisasi Database',
        durationMinutes: 60,
        completedAt: monday.add(const Duration(days: 2, hours: 16)),
      ),
      StudySessionLog(
        id: 'ss4',
        planId: 'sp1',
        courseCode: 'PW',
        courseName: 'Pemrograman Web',
        topic: 'State Management & SQLite',
        durationMinutes: 90,
        completedAt: monday.add(const Duration(days: 3, hours: 20)),
      ),
    ];
  }

  Future<void> initSession() async {
    if (_isSessionInitialized) return;
    try {
      final savedAccounts = await SessionHelper.loadRegisteredAccounts();
      for (final raw in savedAccounts) {
        final acc = MockUserAccount.fromMap(raw);
        _registeredUsers.removeWhere(
          (existing) =>
              existing.user.email.toLowerCase() ==
                  acc.user.email.toLowerCase() ||
              existing.user.name.toLowerCase() == acc.user.name.toLowerCase(),
        );
        _registeredUsers.add(acc);
      }

      final savedTarget = await SessionHelper.loadWeeklyTargetHours();
      if (savedTarget != null && savedTarget > 0) {
        weeklyTargetHours = savedTarget;
      }

      final session = await SessionHelper.loadLoginSession();
      if (session.isLoggedIn && session.user != null) {
        currentUser = session.user!;
        isUserLoggedIn = true;
        hasSavedSession = true;
      } else {
        hasSavedSession = false;
      }
      _isSessionInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Session initialization error: $e');
    }
  }

  bool _isDemoAccount(String email) =>
      email.trim().toLowerCase() == 'nadia@mahasiswa.ac.id';

  List<Course>? _defaultDemoCourses;
  List<ScheduleItem>? _defaultDemoSchedules;
  List<TaskItem>? _defaultDemoTasks;
  List<StudyPlanItem>? _defaultDemoStudyPlans;
  List<StudySessionLog>? _defaultDemoStudySessions;
  List<NotificationItem>? _defaultDemoNotifications;

  void _captureDemoDefaultsIfNeeded() {
    if (_defaultDemoCourses != null) return;
    _defaultDemoCourses = List<Course>.from(courses);
    _defaultDemoSchedules = List<ScheduleItem>.from(schedules);
    _defaultDemoTasks = List<TaskItem>.from(tasks);
    _defaultDemoStudyPlans = List<StudyPlanItem>.from(studyPlans);
    _defaultDemoStudySessions = List<StudySessionLog>.from(studySessions);
    _defaultDemoNotifications = List<NotificationItem>.from(notifications);
  }

  Future<void> _loadUserDataForCurrentUser() async {
    _captureDemoDefaultsIfNeeded();
    final isDemo = _isDemoAccount(currentUser.email);
    await _dbHelper.switchUserDatabase(
      currentUser.email,
      seedDemoData: isDemo,
    );

    final db = await _dbHelper.database;
    if (db == null) {
      if (isDemo) {
        courses
          ..clear()
          ..addAll(_defaultDemoCourses ?? const []);
        schedules
          ..clear()
          ..addAll(_defaultDemoSchedules ?? const []);
        tasks
          ..clear()
          ..addAll(_defaultDemoTasks ?? const []);
        studyPlans
          ..clear()
          ..addAll(_defaultDemoStudyPlans ?? const []);
        studySessions
          ..clear()
          ..addAll(_defaultDemoStudySessions ?? const []);
        notifications
          ..clear()
          ..addAll(_defaultDemoNotifications ?? const []);
      } else {
        courses.clear();
        schedules.clear();
        tasks.clear();
        studyPlans.clear();
        studySessions.clear();
        notifications.clear();
      }
      activeStudySession = null;
      notifyListeners();
      return;
    }

    final dbCourses = await _dbHelper.getCourses();
    if (dbCourses.isNotEmpty) {
      courses
        ..clear()
        ..addAll(dbCourses);
    } else if (isDemo) {
      courses
        ..clear()
        ..addAll(_defaultDemoCourses ?? const []);
      for (final c in courses) {
        await _dbHelper.insertCourse(c);
      }
    } else {
      courses.clear();
    }

    final dbSchedules = await _dbHelper.getSchedules();
    if (dbSchedules.isNotEmpty) {
      schedules
        ..clear()
        ..addAll(dbSchedules);
    } else if (isDemo) {
      schedules
        ..clear()
        ..addAll(_defaultDemoSchedules ?? const []);
      for (final s in schedules) {
        await _dbHelper.insertSchedule(s);
      }
    } else {
      schedules.clear();
    }

    await syncCoursesFromSchedules();

    final dbStudyPlans = await _dbHelper.getStudyPlans();
    if (dbStudyPlans.isNotEmpty) {
      studyPlans
        ..clear()
        ..addAll(dbStudyPlans);
    } else if (isDemo) {
      studyPlans
        ..clear()
        ..addAll(_defaultDemoStudyPlans ?? const []);
      for (final sp in studyPlans) {
        await _dbHelper.insertStudyPlan(sp);
      }
    } else {
      studyPlans.clear();
    }

    final dbStudySessions = await _dbHelper.getStudySessions();
    if (dbStudySessions.isNotEmpty) {
      studySessions
        ..clear()
        ..addAll(dbStudySessions);
    } else if (isDemo) {
      studySessions
        ..clear()
        ..addAll(_defaultDemoStudySessions ?? const []);
      for (final ss in studySessions) {
        await _dbHelper.insertStudySession(ss);
      }
    } else {
      studySessions.clear();
    }

    final dbTasks = await _dbHelper.getTasks();
    if (dbTasks.isNotEmpty) {
      tasks
        ..clear()
        ..addAll(dbTasks);
    } else if (isDemo) {
      tasks
        ..clear()
        ..addAll(_defaultDemoTasks ?? const []);
      for (final t in tasks) {
        await _dbHelper.insertTask(t);
      }
    } else {
      tasks.clear();
    }

    if (isDemo) {
      notifications
        ..clear()
        ..addAll(_defaultDemoNotifications ?? const []);
    } else {
      notifications.clear();
    }

    activeStudySession = null;
    await _loadActiveStudySession();
    notifyListeners();
  }

  Future<void> initDatabase() async {
    if (_isDbInitialized) return;
    try {
      await _loadUserDataForCurrentUser();
      _isDbInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Database initialization fallback to in-memory: $e');
    }
  }

  final List<MockUserAccount> _registeredUsers = [
    const MockUserAccount(
      user: UserModel(
        id: 'u1',
        name: 'Nadia',
        email: 'nadia@mahasiswa.ac.id',
        major: 'Informatika',
      ),
      password: 'password123',
    ),
  ];

  List<MockUserAccount> get registeredUsers =>
      List.unmodifiable(_registeredUsers);

  MockUserAccount? findAccount(String identifier) {
    final clean = identifier.trim().toLowerCase();
    if (clean.isEmpty) return null;
    try {
      return _registeredUsers.firstWhere(
        (acc) =>
            acc.user.email.toLowerCase() == clean ||
            acc.user.name.toLowerCase() == clean,
      );
    } catch (_) {
      return null;
    }
  }

  bool isAccountRegistered(String identifier) {
    return findAccount(identifier) != null;
  }

  Future<void> loginUser(UserModel user) async {
    currentUser = user;
    isUserLoggedIn = true;
    hasSavedSession = true;
    await SessionHelper.saveLoginSession(user);
    await _loadUserDataForCurrentUser();
  }

  Future<void> registerUser(UserModel user, String password) async {
    _registeredUsers.removeWhere(
      (acc) =>
          acc.user.email.toLowerCase() == user.email.toLowerCase() ||
          acc.user.name.toLowerCase() == user.name.toLowerCase(),
    );
    _registeredUsers.add(MockUserAccount(user: user, password: password));
    currentUser = user;
    isUserLoggedIn = true;
    hasSavedSession = true;
    await SessionHelper.saveRegisteredAccounts(
      _registeredUsers.map((a) => a.toMap()).toList(),
    );
    await SessionHelper.saveLoginSession(user);
    await _loadUserDataForCurrentUser();
  }

  Future<void> logoutUser() async {
    isUserLoggedIn = false;
    hasSavedSession = false;
    await SessionHelper.clearLoginSession();
    notifyListeners();
  }

  Future<void> updateWeeklyTargetHours(double hours) async {
    if (hours <= 0) return;
    weeklyTargetHours = hours;
    await SessionHelper.saveWeeklyTargetHours(hours);
    notifyListeners();
  }

  Future<void> updateCurrentUser({
    required String name,
    String? nickname,
    required String major,
    String? photoPath,
    bool clearPhoto = false,
  }) async {
    final updated = UserModel(
      id: currentUser.id,
      name: name.trim(),
      nickname: nickname != null ? nickname.trim() : currentUser.nickname,
      email: currentUser.email,
      major: major.trim(),
      photoPath: clearPhoto ? null : (photoPath ?? currentUser.photoPath),
    );
    final idx = _registeredUsers.indexWhere(
      (acc) => acc.user.email.toLowerCase() == currentUser.email.toLowerCase(),
    );
    if (idx != -1) {
      _registeredUsers[idx] = MockUserAccount(
        user: updated,
        password: _registeredUsers[idx].password,
      );
      await SessionHelper.saveRegisteredAccounts(
        _registeredUsers.map((a) => a.toMap()).toList(),
      );
    }
    currentUser = updated;
    await SessionHelper.saveLoginSession(updated);
    notifyListeners();
  }

  Future<String?> updateCurrentPassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final idx = _registeredUsers.indexWhere(
      (acc) => acc.user.email.toLowerCase() == currentUser.email.toLowerCase(),
    );
    if (idx == -1) {
      return 'Akun tidak ditemukan.';
    }
    if (_registeredUsers[idx].password != oldPassword) {
      return 'Kata sandi lama tidak sesuai.';
    }
    _registeredUsers[idx] = MockUserAccount(
      user: _registeredUsers[idx].user,
      password: newPassword,
    );
    await SessionHelper.saveRegisteredAccounts(
      _registeredUsers.map((a) => a.toMap()).toList(),
    );
    notifyListeners();
    return null;
  }

  UserModel currentUser = const UserModel(
    id: 'u1',
    name: 'Nadia',
    email: 'nadia@mahasiswa.ac.id',
    major: 'Informatika',
  );

  bool isUserLoggedIn = true;
  bool hasSavedSession = false;
  bool showEmptyState = false;
  double weeklyTargetHours = 10.0;

  final List<Course> courses = [
    const Course(
      id: 'c1',
      code: 'ST',
      name: 'Statistika',
      lecturer: 'Dr. Irwan, M.Kom',
      room: 'Ruang A.102',
      sks: 3,
    ),
    const Course(
      id: 'c2',
      code: 'PW',
      name: 'Pemrograman Web',
      lecturer: 'Ahmad Fauzi, M.T',
      room: 'Lab Komputer 2',
      sks: 4,
    ),
    const Course(
      id: 'c3',
      code: 'IMK',
      name: 'Interaksi Manusia Komputer',
      lecturer: 'Siti Rahma, M.Kom',
      room: 'Ruang C.301',
      sks: 3,
    ),
    const Course(
      id: 'c4',
      code: 'BD',
      name: 'Basis Data',
      lecturer: 'Hendra Saputra, S.T., M.Cs',
      room: 'Lab Komputer 1',
      sks: 3,
    ),
  ];

  final List<ScheduleItem> schedules = [
    const ScheduleItem(
      id: 's1',
      title: 'Statistika',
      subtitle: 'Kuliah • Ruang A.102',
      time: '09:00 - 10:40',
      day: 'Selasa',
      room: 'Ruang A.102',
      locationDetail: 'Lantai 1, Sayap Barat',
      type: ScheduleType.kuliah,
      lecturer: 'Dr. Irwan, M.Kom',
      notes: 'Bawa modul praktikum bab 4 regresi.',
    ),
    const ScheduleItem(
      id: 's2',
      title: 'Pemrograman Web',
      subtitle: 'Kuliah • Lab Komputer 2',
      time: '13:00 - 14:40',
      day: 'Selasa',
      room: 'Lab Komputer 2',
      locationDetail: 'Lantai 2, Gedung FTI Barat',
      type: ScheduleType.kuliah,
      lecturer: 'Ahmad Fauzi, M.T',
      notes: 'Lanjutan materi Flutter state management.',
    ),
    const ScheduleItem(
      id: 's3',
      title: 'Basis Data',
      subtitle: 'Kuliah • Lab Komputer 1',
      time: '08:00 - 09:40',
      day: 'Senin',
      room: 'Lab Komputer 1',
      locationDetail: 'Lantai 2, Gedung FTI Timur',
      type: ScheduleType.kuliah,
      lecturer: 'Hendra Saputra, S.T., M.Cs',
    ),
    const ScheduleItem(
      id: 's4',
      title: 'Interaksi Manusia Komputer',
      subtitle: 'Kuliah • Ruang C.301',
      time: '10:00 - 11:40',
      day: 'Rabu',
      room: 'Ruang C.301',
      locationDetail: 'Lantai 3, Gedung Utama',
      type: ScheduleType.kuliah,
      lecturer: 'Siti Rahma, M.Kom',
    ),
    ScheduleItem(
      id: 's5',
      title: 'UTS Statistika',
      subtitle: 'Ujian Tengah Semester',
      time: '08:00 - 10:00',
      day: 'Senin',
      room: 'Ruang B.201',
      locationDetail: 'Lantai 2, Sayap Timur',
      type: ScheduleType.ujian,
      date: DateTime.now().add(const Duration(days: 2)),
      dateFormatted: 'Senin, 28 Desember 2026',
      examType: 'UTS',
      notes: 'Wajib membawa kalkulator scientific & KTM fisik.',
    ),
    ScheduleItem(
      id: 's5b',
      title: 'UAS Pemrograman Web',
      subtitle: 'Ujian Akhir Praktikum',
      time: '13:00 - 14:00',
      day: 'Rabu',
      room: 'Lab Komputer 2',
      locationDetail: 'Lantai 2, Gedung FTI Barat',
      type: ScheduleType.ujian,
      date: DateTime.now().add(const Duration(days: 4)),
      dateFormatted: 'Rabu, 30 Desember 2026',
      examType: 'UAS',
      notes: 'Materi seputar REST API dan Model Data.',
    ),
    ScheduleItem(
      id: 's6',
      title: 'Rapat BEM FTI',
      subtitle: 'Kegiatan Organisasi Kampus',
      time: '16:00 - 17:30',
      day: 'Selasa',
      room: 'Sekretariat BEM',
      locationDetail: 'Gedung Pusat Kegiatan Mahasiswa Lt. 1',
      type: ScheduleType.organisasi,
      date: DateTime.now().add(const Duration(days: 1)),
      dateFormatted: 'Selasa, 29 Desember 2026',
      organizer: 'BEM FTI',
      notes: 'Pembahasan persiapan Dies Natalis dan proposal sponsorship.',
    ),
    ScheduleItem(
      id: 's6b',
      title: 'Workshop Flutter HIMATIF',
      subtitle: 'Seminar & Hands-on Coding',
      time: '09:00 - 12:00',
      day: 'Jumat',
      room: 'Auditorium Kampus Utama',
      locationDetail: 'Gedung Rektorat Lt. 4',
      type: ScheduleType.organisasi,
      date: DateTime.now().add(const Duration(days: 6)),
      dateFormatted: 'Jumat, 25 Desember 2026',
      organizer: 'HIMATIF',
      notes: 'Harap membawa laptop yang telah terinstall Flutter SDK.',
    ),
  ];

  final List<TaskItem> tasks = [
    TaskItem(
      id: 't1',
      courseId: 'c1',
      courseName: 'Statistika',
      title: 'Laporan praktikum Statistika',
      deadlineText: 'Hari ini, 20:00',
      deadline: DateTime.now().add(const Duration(hours: 8)),
      priority: TaskPriority.tinggi,
      status: TaskStatus.belum,
      notes: 'Analisis regresi linier berganda dan lampirkan output SPSS.',
      isRiskAlert: true,
      proofFileName: 'Bukti_Statistika.jpg',
      proofFileSize: '1.2 MB • Foto dokumen',
    ),
    TaskItem(
      id: 't2',
      courseId: 'c3',
      courseName: 'Interaksi Manusia Komputer',
      title: 'Review presentasi IMK',
      deadlineText: 'Besok, 23:59',
      deadline: DateTime.now().add(const Duration(days: 1)),
      priority: TaskPriority.sedang,
      status: TaskStatus.proses,
      notes: 'Review slide evaluasi heuristik 10 Nielsen.',
      isRiskAlert: false,
    ),
    TaskItem(
      id: 't3',
      courseId: 'c2',
      courseName: 'Pemrograman Web',
      title: 'Tugas slicing halaman Profile',
      deadlineText: '3 hari lagi',
      deadline: DateTime.now().add(const Duration(days: 3)),
      priority: TaskPriority.rendah,
      status: TaskStatus.belum,
      notes: 'Gunakan Flutter StatelessWidget & theme system.',
      isRiskAlert: false,
    ),
    TaskItem(
      id: 't4',
      courseId: 'c4',
      courseName: 'Basis Data',
      title: 'Latihan ERD & Normalisasi 3NF',
      deadlineText: 'Kemarin, 23:59',
      deadline: DateTime.now().subtract(const Duration(days: 1)),
      priority: TaskPriority.sedang,
      status: TaskStatus.selesai,
      notes: 'Studi kasus sistem akademik kampus.',
      isRiskAlert: false,
      proofFileName: 'ERD_BasisData.pdf',
      proofFileSize: '840 KB • Dokumen PDF',
    ),
    TaskItem(
      id: 't5',
      courseId: 'c2',
      courseName: 'Pemrograman Web',
      title: 'Setup project Flutter Mahastudy',
      deadlineText: '2 hari lalu',
      deadline: DateTime.now().subtract(const Duration(days: 2)),
      priority: TaskPriority.tinggi,
      status: TaskStatus.selesai,
      notes: 'Inisialisasi struktur folder & navigasi utama.',
      isRiskAlert: false,
      proofFileName: 'Repo_Mahastudy.png',
      proofFileSize: '950 KB • Tangkapan layar',
    ),
  ];

  final List<StudyPlanItem> studyPlans = [
    StudyPlanItem(
      id: 'sp1',
      courseCode: 'PW',
      courseName: 'Pemrograman Web',
      topic: 'Slicing UI & Navigasi',
      scheduledTime: 'Hari ini, 19:30',
      durationMinutes: 45,
      completedMinutes: 15,
    ),
    StudyPlanItem(
      id: 'sp2',
      courseCode: 'ST',
      courseName: 'Statistika',
      topic: 'Latihan Bab 4',
      scheduledTime: 'Besok, 14:00',
      durationMinutes: 60,
    ),
    StudyPlanItem(
      id: 'sp3',
      courseCode: 'BD',
      courseName: 'Basis Data',
      topic: 'Normalisasi Database',
      scheduledTime: 'Kamis, 16:00',
      durationMinutes: 50,
      completedMinutes: 50,
      isCompleted: true,
    ),
  ];

  final List<StudySessionLog> studySessions = _buildDefaultStudySessions();

  final List<NotificationItem> notifications = [
    NotificationItem(
      id: 'n1',
      title: 'Pengingat Kuliah: Statistika',
      message: 'Kuliah Statistika dimulai dalam 30 menit di Ruang A.102.',
      timestamp: DateTime.now().subtract(const Duration(minutes: 25)),
      category: NotificationCategory.kuliah,
      isRead: false,
    ),
    NotificationItem(
      id: 'n2',
      title: 'Peringatan Deadline Tugas',
      message:
          'Laporan praktikum Statistika batas pengumpulan malam ini pukul 20:00 WIB.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      category: NotificationCategory.tugas,
      isRead: false,
    ),
    NotificationItem(
      id: 'n3',
      title: 'Jadwal Ujian Mendatang',
      message:
          'UTS Statistika dijadwalkan pada Senin, 28 Desember di Ruang B.201.',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      category: NotificationCategory.ujian,
      isRead: true,
    ),
    NotificationItem(
      id: 'n4',
      title: 'Undangan Rapat BEM',
      message:
          'Rapat koordinasi BEM FTI besok Selasa pukul 16:00 di Sekretariat.',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      category: NotificationCategory.organisasi,
      isRead: true,
    ),
    NotificationItem(
      id: 'n5',
      title: 'Sesi Belajar Mahastudy',
      message:
          'Sesi belajar Slicing UI & Navigasi dijadwalkan pukul 19:30 nanti malam.',
      timestamp: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
      category: NotificationCategory.belajar,
      isRead: true,
    ),
  ];

  DateTime get currentWeekMonday {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
  }

  List<StudySessionLog> get currentWeekSessions {
    final start = currentWeekMonday;
    final end = start.add(const Duration(days: 7));
    return studySessions.where((s) {
      return !s.completedAt.isBefore(start) && s.completedAt.isBefore(end);
    }).toList();
  }

  int get weeklyStudyMinutes {
    return currentWeekSessions.fold<int>(
      0,
      (sum, item) => sum + item.durationMinutes,
    );
  }

  double get weeklyStudyHours => weeklyStudyMinutes / 60.0;

  String get weeklyStudyHoursFormatted {
    final h = weeklyStudyHours;
    return h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);
  }

  double get weeklyStudyProgress => weeklyTargetHours > 0
      ? (weeklyStudyHours / weeklyTargetHours).clamp(0.0, 1.0)
      : 0.0;

  int get completedTasksCount =>
      tasks.where((t) => t.status == TaskStatus.selesai).length;

  int get totalTasksCount => tasks.length;

  double get taskCompletionProgress => totalTasksCount > 0
      ? (completedTasksCount / totalTasksCount).clamp(0.0, 1.0)
      : 0.0;

  int get taskCompletionPercent => (taskCompletionProgress * 100).round();

  List<double> get weeklyDailyStudyHours {
    final dailyMinutes = List<int>.filled(7, 0);
    for (final session in currentWeekSessions) {
      final idx = (session.completedAt.weekday - 1).clamp(0, 6);
      dailyMinutes[idx] += session.durationMinutes;
    }
    return dailyMinutes
        .map((m) => double.parse((m / 60.0).toStringAsFixed(1)))
        .toList();
  }

  void addCourse(Course course) {
    courses.add(course);
    _dbHelper.insertCourse(course).catchError((e) {
      debugPrint('Error inserting course into SQLite: $e');
      return 0;
    });
    notifyListeners();
  }

  void updateCourse(Course updated) {
    final index = courses.indexWhere((c) => c.id == updated.id);
    if (index != -1) {
      courses[index] = updated;
      _dbHelper.updateCourse(updated).catchError((e) {
        debugPrint('Error updating course in SQLite: $e');
        return 0;
      });
      notifyListeners();
    }
  }

  void deleteCourse(String id) {
    courses.removeWhere((c) => c.id == id);
    _dbHelper.deleteCourse(id).catchError((e) {
      debugPrint('Error deleting course from SQLite: $e');
      return 0;
    });
    notifyListeners();
  }

  void updateCourseSks(String courseName, int sks, {String? room}) {
    final clean = courseName.trim();
    if (clean.isEmpty) return;
    final idx = courses.indexWhere(
      (c) => c.name.trim().toLowerCase() == clean.toLowerCase(),
    );
    if (idx != -1) {
      final old = courses[idx];
      final updated = Course(
        id: old.id,
        code: old.code,
        name: old.name,
        lecturer: old.lecturer,
        room: (room != null && room.trim().isNotEmpty) ? room.trim() : old.room,
        sks: sks,
      );
      courses[idx] = updated;
      _dbHelper.updateCourse(updated);
      notifyListeners();
    } else {
      final code = clean.length >= 2
          ? clean.substring(0, 2).toUpperCase()
          : clean.toUpperCase();
      final created = Course(
        id: 'c_${DateTime.now().millisecondsSinceEpoch}',
        code: code,
        name: clean,
        lecturer: '-',
        room: (room != null && room.trim().isNotEmpty) ? room.trim() : '-',
        sks: sks,
      );
      courses.add(created);
      _dbHelper.insertCourse(created);
      notifyListeners();
    }
  }

  Future<void> syncCoursesFromSchedules() async {
    for (final item in schedules.where((s) => s.type == ScheduleType.kuliah)) {
      final title = item.title.trim();
      if (title.isEmpty) continue;
      final exists = courses.any(
        (c) => c.name.trim().toLowerCase() == title.toLowerCase(),
      );
      if (!exists) {
        final words =
            title.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        final code = words.length >= 2
            ? '${words[0][0]}${words[1][0]}'.toUpperCase()
            : (title.length >= 2
                ? title.substring(0, 2).toUpperCase()
                : title.toUpperCase());
        final newCourse = Course(
          id: 'c_${item.id}',
          code: code,
          name: title,
          lecturer: (item.lecturer ?? '').trim().isNotEmpty
              ? item.lecturer!.trim()
              : 'Dosen Pengampu',
          room: item.room,
        );
        courses.add(newCourse);
        await _dbHelper.insertCourse(newCourse).catchError((e) {
          debugPrint('Error syncing course into SQLite: $e');
          return 0;
        });
      }
    }
  }

  List<String> get availableCourseNames {
    final seen = <String>{};
    final result = <String>[];
    for (final c in courses) {
      final name = c.name.trim();
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    for (final s in schedules.where((s) => s.type == ScheduleType.kuliah)) {
      final name = s.title.trim();
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    return result;
  }

  void addSchedule(ScheduleItem item) {
    if (schedules.any((s) => s.id == item.id)) return;
    schedules.add(item);
    _dbHelper.insertSchedule(item).catchError((e) {
      debugPrint('Error inserting schedule into SQLite: $e');
      return 0;
    });
    if (item.type == ScheduleType.kuliah) {
      final title = item.title.trim();
      final exists = courses.any(
        (c) => c.name.trim().toLowerCase() == title.toLowerCase(),
      );
      if (!exists && title.isNotEmpty) {
        final words = title.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        final code = words.length >= 2
            ? '${words[0][0]}${words[1][0]}'.toUpperCase()
            : (title.length >= 2 ? title.substring(0, 2).toUpperCase() : title.toUpperCase());
        final newCourse = Course(
          id: 'c_${item.id}',
          code: code,
          name: title,
          lecturer: (item.lecturer ?? '').trim().isNotEmpty ? item.lecturer!.trim() : 'Dosen Pengampu',
          room: item.room,
        );
        courses.add(newCourse);
        _dbHelper.insertCourse(newCourse).catchError((e) {
          debugPrint('Error syncing course into SQLite: $e');
          return 0;
        });
      }
    }
    onScheduleSaved?.call(item);
    notifyListeners();
  }

  void updateSchedule(ScheduleItem updated) {
    final index = schedules.indexWhere((s) => s.id == updated.id);
    if (index != -1) {
      schedules[index] = updated;
      _dbHelper.updateSchedule(updated).catchError((e) {
        debugPrint('Error updating schedule in SQLite: $e');
        return 0;
      });
      if (updated.type == ScheduleType.kuliah) {
        final title = updated.title.trim();
        final exists = courses.any(
          (c) => c.name.trim().toLowerCase() == title.toLowerCase(),
        );
        if (!exists && title.isNotEmpty) {
          final code = title.length >= 2 ? title.substring(0, 2).toUpperCase() : title.toUpperCase();
          final newCourse = Course(
            id: 'c_${updated.id}',
            code: code,
            name: title,
            lecturer: (updated.lecturer ?? '').trim().isNotEmpty ? updated.lecturer!.trim() : 'Dosen Pengampu',
            room: updated.room,
          );
          courses.add(newCourse);
          _dbHelper.insertCourse(newCourse).catchError((e) {
            debugPrint('Error syncing updated course into SQLite: $e');
            return 0;
          });
        }
      }
      onScheduleSaved?.call(updated);
      notifyListeners();
    }
  }

  void deleteSchedule(String id) {
    final index = schedules.indexWhere((s) => s.id == id);
    final removed = index != -1 ? schedules[index] : null;
    schedules.removeWhere((s) => s.id == id);
    _dbHelper.deleteSchedule(id).catchError((e) {
      debugPrint('Error deleting schedule from SQLite: $e');
      return 0;
    });
    if (removed != null && removed.type == ScheduleType.kuliah) {
      final stillHasSchedule = schedules.any(
        (s) =>
            s.type == ScheduleType.kuliah &&
            s.title.trim().toLowerCase() == removed.title.trim().toLowerCase(),
      );
      if (!stillHasSchedule) {
        final matchingCourses = courses
            .where((c) => c.name.trim().toLowerCase() == removed.title.trim().toLowerCase())
            .toList();
        for (final c in matchingCourses) {
          courses.removeWhere((item) => item.id == c.id);
          _dbHelper.deleteCourse(c.id).catchError((e) {
            debugPrint('Error deleting synced course from SQLite: $e');
            return 0;
          });
        }
      }
    }
    notifyListeners();
  }

  void addInAppNotification(NotificationItem item) {
    notifications.insert(0, item);
    notifyListeners();
  }

  void markNotificationAsRead(String id) {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index != -1) {
      notifications[index] = notifications[index].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void markAllNotificationsAsRead() {
    for (int i = 0; i < notifications.length; i++) {
      notifications[i] = notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length;

  void addTask(TaskItem task) {
    tasks.insert(0, task);
    _dbHelper.insertTask(task).catchError((e) {
      debugPrint('Error inserting task into SQLite: $e');
      return 0;
    });
    onTaskSaved?.call(task);
    notifyListeners();
  }

  void updateTask(TaskItem updated) {
    final index = tasks.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      tasks[index] = updated;
      _dbHelper.updateTask(updated).catchError((e) {
        debugPrint('Error updating task in SQLite: $e');
        return 0;
      });
      onTaskSaved?.call(updated);
      notifyListeners();
    }
  }

  void updateTaskStatus(String taskId, TaskStatus status) {
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      final updated = tasks[index].copyWith(status: status);
      tasks[index] = updated;
      _dbHelper.updateTask(updated).catchError((e) {
        debugPrint('Error updating task status in SQLite: $e');
        return 0;
      });
      notifyListeners();
    }
  }

  void deleteTask(String taskId) {
    tasks.removeWhere((t) => t.id == taskId);
    _dbHelper.deleteTask(taskId).catchError((e) {
      debugPrint('Error deleting task from SQLite: $e');
      return 0;
    });
    notifyListeners();
  }

  void markTaskComplete(
    String taskId,
    String fileName,
    String fileSize, {
    String? filePath,
  }) {
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      final updated = tasks[index].copyWith(
        status: TaskStatus.selesai,
        proofFileName: fileName,
        proofFileSize: fileSize,
        proofFilePath: filePath ?? tasks[index].proofFilePath,
      );
      tasks[index] = updated;
      _dbHelper.updateTask(updated).catchError((e) {
        debugPrint('Error marking task complete in SQLite: $e');
        return 0;
      });
      notifyListeners();
    }
  }

  static String _weekdayNameId(int weekday) {
    const names = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return names[(weekday - 1).clamp(0, 6)];
  }

  bool hasStudyPlanForTask(TaskItem task) {
    final targetCourse = task.courseName.trim().toLowerCase();
    return studyPlans.any(
      (p) => !p.isCompleted && p.courseName.trim().toLowerCase() == targetCourse,
    );
  }

  int scheduleCountOnDate(DateTime date) {
    final dayName = _weekdayNameId(date.weekday);
    return schedules.where((s) {
      if (s.date != null) {
        return s.date!.year == date.year &&
            s.date!.month == date.month &&
            s.date!.day == date.day;
      }
      return s.day.toLowerCase() == dayName.toLowerCase();
    }).length;
  }

  bool isTaskAtRisk(TaskItem task) {
    if (task.status == TaskStatus.selesai) return false;
    final remaining = task.deadline.difference(DateTime.now());
    return remaining.inHours < 24;
  }

  String getTaskRiskReason(TaskItem task) {
    final remaining = task.deadline.difference(DateTime.now());
    if (remaining.isNegative) {
      return 'Deadline sudah lewat • segera selesaikan!';
    }

    final timeStr = remaining.inHours >= 1
        ? 'Sisa ${remaining.inHours} jam'
        : 'Sisa ${remaining.inMinutes.clamp(1, 59)} menit';

    final hasPlan = hasStudyPlanForTask(task);
    final isBusyDay = scheduleCountOnDate(task.deadline) >= 2;

    if (!hasPlan && isBusyDay) {
      return '$timeStr • jadwal padat & belum ada rencana belajar';
    } else if (!hasPlan) {
      return '$timeStr • belum ada rencana belajar!';
    } else if (isBusyDay) {
      return '$timeStr • jadwal hari deadline padat';
    }
    return '$timeStr • deadline semakin dekat!';
  }

  void addStudyPlan(StudyPlanItem plan, {DateTime? scheduledAt}) {
    studyPlans.add(plan);
    _dbHelper.insertStudyPlan(plan).catchError((e) {
      debugPrint('Error inserting study plan into SQLite: $e');
      return 0;
    });
    onStudyPlanScheduled?.call(plan, scheduledAt);
    notifyListeners();
  }

  void updateStudyPlan(StudyPlanItem updated) {
    final index = studyPlans.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      studyPlans[index] = updated;
      _dbHelper.updateStudyPlan(updated).catchError((e) {
        debugPrint('Error updating study plan in SQLite: $e');
        return 0;
      });
      notifyListeners();
    }
  }

  void deleteStudyPlan(String id) {
    studyPlans.removeWhere((p) => p.id == id);
    _dbHelper.deleteStudyPlan(id).catchError((e) {
      debugPrint('Error deleting study plan from SQLite: $e');
      return 0;
    });
    notifyListeners();
  }

  StudyPlanItem? recordStudySession({
    StudyPlanItem? plan,
    required String courseCode,
    required String courseName,
    required String topic,
    required int completedMinutes,
  }) {
    if (completedMinutes <= 0) return plan;

    final sessionLog = StudySessionLog(
      id: 'ss_${DateTime.now().millisecondsSinceEpoch}',
      planId: plan?.id,
      courseCode: courseCode,
      courseName: courseName,
      topic: topic,
      durationMinutes: completedMinutes,
      completedAt: DateTime.now(),
    );

    studySessions.insert(0, sessionLog);
    _dbHelper.insertStudySession(sessionLog).catchError((e) {
      debugPrint('Error inserting study session into SQLite: $e');
      return 0;
    });

    StudyPlanItem? updatedPlan;
    if (plan != null) {
      final newCompleted = plan.completedMinutes + completedMinutes;
      updatedPlan = plan.copyWith(
        completedMinutes: newCompleted,
        isCompleted: newCompleted >= plan.durationMinutes,
      );
      final index = studyPlans.indexWhere((p) => p.id == plan.id);
      if (index != -1) {
        studyPlans[index] = updatedPlan;
      }
      _dbHelper.updateStudyPlan(updatedPlan).catchError((e) {
        debugPrint('Error updating study plan minutes in SQLite: $e');
        return 0;
      });
    }

    notifyListeners();
    return updatedPlan;
  }

  void toggleEmptyState() {
    showEmptyState = !showEmptyState;
    notifyListeners();
  }

  String get _currentActiveStudySessionKey {
    final cleanEmail = currentUser.email
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '_');
    return '${_activeStudySessionKey}_$cleanEmail';
  }

  Future<void> _loadActiveStudySession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_currentActiveStudySessionKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final loaded = ActiveStudySession.fromMap(decoded);
        final exists = studyPlans.any((p) => p.id == loaded.planId);
        activeStudySession = exists ? loaded : null;
      } else {
        activeStudySession = null;
      }
    } catch (e) {
      debugPrint('Error loading active study session: $e');
    }
  }

  Future<void> setActiveStudySession(ActiveStudySession session) async {
    activeStudySession = session;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _currentActiveStudySessionKey,
        jsonEncode(session.toMap()),
      );
    } catch (e) {
      debugPrint('Error saving active study session: $e');
    }
  }

  Future<void> clearActiveStudySession() async {
    activeStudySession = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_currentActiveStudySessionKey);
    } catch (e) {
      debugPrint('Error clearing active study session: $e');
    }
  }
}
