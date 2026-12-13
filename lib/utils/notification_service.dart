import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/mock_data.dart';
import '../models/notification_item.dart';
import '../models/schedule_item.dart';
import '../models/study_plan_item.dart';
import '../models/task_item.dart';
import '../routes/app_routes.dart';

/// Handler untuk pesan Firebase Cloud Messaging (FCM) yang tiba saat
/// aplikasi berada di background atau sudah ditutup.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Pesan FCM background diterima: ${message.messageId}');
  debugPrint('Data FCM: ${message.data}');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  GlobalKey<NavigatorState>? _navigatorKey;
  final ValueNotifier<String?> installationId = ValueNotifier<String?>(null);
  final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;
  RemoteMessage? _pendingInitialMessage;

  bool _isInitialized = false;
  bool _isFirebaseInitialized = false;
  bool enableClassReminders = true; // FR-16
  bool enableTaskReminders = true; // FR-17
  bool enableStudyAlarms = true; // FR-18

  bool get hasPendingInitialMessage => _pendingInitialMessage != null;

  static const AndroidNotificationDetails _classChannel =
      AndroidNotificationDetails(
    'mahastudy_class_channel',
    'Pengingat Kuliah H-1',
    channelDescription: 'Notifikasi pengingat H-1 jadwal kuliah dan ujian',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const AndroidNotificationDetails _taskChannel =
      AndroidNotificationDetails(
    'mahastudy_task_channel',
    'Pengingat Deadline Tugas',
    channelDescription: 'Notifikasi pengingat batas waktu pengumpulan tugas',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const AndroidNotificationDetails _studyChannel =
      AndroidNotificationDetails(
    'mahastudy_study_channel',
    'Alarm Sesi Belajar',
    channelDescription: 'Alarm jadwal rencana belajar dan selesai timer fokus',
    importance: Importance.max,
    priority: Priority.high,
  );

  static const AndroidNotificationDetails _fcmChannel =
      AndroidNotificationDetails(
    'mahastudy_fcm_channel',
    'Push Notification Firebase',
    channelDescription: 'Notifikasi jarak jauh dari server / Firebase Console',
    importance: Importance.max,
    priority: Priority.high,
  );

  Future<void> init({GlobalKey<NavigatorState>? navigatorKey}) async {
    if (navigatorKey != null) {
      _navigatorKey = navigatorKey;
    }

    if (!_isInitialized) {
      try {
        tz_data.initializeTimeZones();
        try {
          tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
        } catch (_) {
          // Gunakan tz.local default jika timezone tidak ditemukan
        }

        const initSettings = InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
          macOS: DarwinInitializationSettings(),
          linux: LinuxInitializationSettings(
            defaultActionName: 'Buka Mahastudy',
          ),
          windows: WindowsInitializationSettings(
            appName: 'Mahastudy',
            appUserModelId: 'com.example.mahastudy',
            guid: 'a863ec22-6f88-428c-a853-fb98beabb45a',
          ),
        );

        await _plugin.initialize(settings: initSettings);

        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          final androidImpl = _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
          await androidImpl?.requestNotificationsPermission();
          await androidImpl?.requestExactAlarmsPermission();
        }

        _isInitialized = true;
      } catch (e) {
        debugPrint('NotificationService init skipped/error: $e');
      }
    }

    await _initFirebaseMessaging();
  }

  Future<void> _initFirebaseMessaging() async {
    if (_isFirebaseInitialized || kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      authorizationStatus.value = settings.authorizationStatus;
      debugPrint('Status izin FCM: ${settings.authorizationStatus}');

      _registrationSubscription ??= messaging.onRegistered.listen(
        (String id) {
          installationId.value = id;
          debugPrint('Firebase Installation ID: $id');
        },
        onError: (Object error) {
          debugPrint('Gagal registrasi ke FCM: $error');
        },
      );

      await messaging.register();

      _foregroundSubscription ??= FirebaseMessaging.onMessage.listen(
        _handleForegroundMessage,
      );

      _openedAppSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen(
        _handleMessageTap,
      );

      final RemoteMessage? initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        if (_navigatorKey?.currentState != null) {
          _handleMessageTap(initialMessage);
        } else {
          _pendingInitialMessage = initialMessage;
        }
      }

      _isFirebaseInitialized = true;
    } catch (e) {
      debugPrint('FirebaseMessaging init skipped/error: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Pesan FCM foreground: ${message.messageId}');
    debugPrint('Data pesan FCM: ${message.data}');

    final title = message.notification?.title ?? 'Notifikasi Mahastudy';
    final body =
        message.notification?.body ?? 'Ada pembaruan baru dari Firebase.';

    // Tampilkan ke status bar HP & catat ke Pusat Notifikasi
    showInstantNotification(
      id: _generateId('fcm_${message.messageId ?? DateTime.now().toIso8601String()}'),
      title: title,
      body: body,
      category: _categoryFromData(message.data['type']?.toString()),
      androidDetails: _fcmChannel,
    );

    // Tampilkan banner SnackBar di dalam aplikasi dengan aksi "Lihat"
    final overlayContext = _navigatorKey?.currentState?.overlay?.context;
    if (overlayContext == null) return;

    final taskId = message.data['taskId'] ?? message.data['itemId'];
    ScaffoldMessenger.of(overlayContext).showSnackBar(
      SnackBar(
        content: Text(title),
        duration: const Duration(seconds: 6),
        action: taskId == null
            ? null
            : SnackBarAction(
                label: 'Lihat',
                onPressed: () => _handleMessageTap(message),
              ),
      ),
    );
  }

  NotificationCategory _categoryFromData(String? type) {
    switch (type) {
      case 'kuliah':
        return NotificationCategory.kuliah;
      case 'ujian':
        return NotificationCategory.ujian;
      case 'organisasi':
        return NotificationCategory.organisasi;
      case 'belajar':
        return NotificationCategory.belajar;
      default:
        return NotificationCategory.tugas;
    }
  }

  void consumeInitialMessage() {
    final pending = _pendingInitialMessage;
    if (pending == null) return;
    _pendingInitialMessage = null;
    _handleMessageTap(pending);
  }

  void _handleMessageTap(RemoteMessage message) {
    final String? type = message.data['type']?.toString();
    final String? taskId =
        (message.data['taskId'] ?? message.data['itemId'])?.toString();

    if ((type == 'tugas' || type == 'detail') && taskId != null) {
      _navigatorKey?.currentState?.pushNamed(
        AppRoutes.detailTugas,
        arguments: taskId,
      );
      return;
    }

    debugPrint('Notifikasi FCM tanpa data navigasi: ${message.data}');
  }

  int _generateId(String seed) => seed.hashCode.abs() % 100000;

  // ================= FR-16: PENGINGAT H-1 KULIAH =================
  Future<void> scheduleClassReminderHMinus1(ScheduleItem schedule) async {
    if (!enableClassReminders) return;
    await init();

    final targetDate = _nextClassDateTime(schedule).subtract(
      const Duration(days: 1),
    );
    final title = 'Pengingat H-1 Kuliah: ${schedule.title}';
    final body =
        'Besok (${schedule.day}, ${schedule.time}) kuliah di ${schedule.room}. Siapkan materimu!';

    await _scheduleOrFallbackShow(
      id: _generateId('class_${schedule.id}'),
      title: title,
      body: body,
      scheduledAt: targetDate,
      androidDetails: _classChannel,
      payload: 'schedule:${schedule.id}',
    );
  }

  // ================= FR-17: PENGINGAT DEADLINE TUGAS =================
  Future<void> scheduleTaskDeadlineReminder(TaskItem task) async {
    if (!enableTaskReminders) return;
    await init();

    final now = DateTime.now();
    // Pengingat H-1 sebelum deadline (atau 1 jam sebelum deadline jika < 24 jam)
    DateTime reminderTime = task.deadline.subtract(const Duration(days: 1));
    if (reminderTime.isBefore(now)) {
      reminderTime = task.deadline.subtract(const Duration(hours: 1));
    }

    final title = 'Pengingat Deadline Tugas: ${task.courseName}';
    final body =
        '"${task.title}" mendekati batas pengumpulan (${task.deadlineText}).';

    await _scheduleOrFallbackShow(
      id: _generateId('task_${task.id}'),
      title: title,
      body: body,
      scheduledAt: reminderTime,
      androidDetails: _taskChannel,
      payload: 'task:${task.id}',
    );
  }

  // ================= FR-18: ALARM SESI BELAJAR =================
  Future<void> scheduleStudyPlanAlarm(
    StudyPlanItem plan, {
    DateTime? scheduledAt,
  }) async {
    if (!enableStudyAlarms) return;
    await init();

    final title = 'Alarm Sesi Belajar: ${plan.courseName}';
    final body =
        'Waktunya fokus belajar "${plan.topic}" (${plan.durationMinutes} menit).';

    if (scheduledAt != null && scheduledAt.isAfter(DateTime.now())) {
      await _scheduleOrFallbackShow(
        id: _generateId('study_${plan.id}'),
        title: title,
        body: body,
        scheduledAt: scheduledAt,
        androidDetails: _studyChannel,
        payload: 'study:${plan.id}',
      );
    } else {
      await showInstantNotification(
        id: _generateId('study_created_${plan.id}'),
        title: 'Pengingat Belajar Terjadwal: ${plan.courseName}',
        body: '${plan.topic} dijadwalkan pada ${plan.scheduledTime}.',
        category: NotificationCategory.belajar,
        androidDetails: _studyChannel,
      );
    }
  }

  static const int _timerAlarmNotificationId = 1899;

  Future<void> scheduleTimerFinishedAlarm({
    required String courseName,
    required String topic,
    required int minutes,
    required DateTime targetEndTime,
  }) async {
    if (!enableStudyAlarms) return;
    await init();

    await _scheduleOrFallbackShow(
      id: _timerAlarmNotificationId,
      title: 'Sesi Fokus Selesai! ($minutes Menit)',
      body:
          'Target belajar "$topic" untuk $courseName telah tuntas. Ketuk untuk mencatat progresmu!',
      scheduledAt: targetEndTime,
      androidDetails: _studyChannel,
      payload: 'study_timer',
    );
  }

  Future<void> cancelTimerFinishedAlarm() async {
    try {
      await _plugin.cancel(id: _timerAlarmNotificationId);
    } catch (e) {
      debugPrint('cancelTimerFinishedAlarm error: $e');
    }
  }

  Future<void> showTimerFinishedAlarm({
    required String courseName,
    required String topic,
    required int minutes,
  }) async {
    if (!enableStudyAlarms) return;
    await cancelTimerFinishedAlarm();
    await showInstantNotification(
      id: _generateId('timer_${DateTime.now().millisecondsSinceEpoch}'),
      title: 'Sesi Fokus Selesai! ($minutes Menit)',
      body:
          'Target belajar "$topic" untuk $courseName telah tuntas dan tersimpan.',
      category: NotificationCategory.belajar,
      androidDetails: _studyChannel,
    );
  }

  /// Menampilkan notifikasi langsung ke status bar HP sekaligus mencatat ke Pusat Notifikasi.
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    required NotificationCategory category,
    AndroidNotificationDetails? androidDetails,
  }) async {
    await init();
    MockData().addInAppNotification(
      NotificationItem(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}_$id',
        title: title,
        message: body,
        timestamp: DateTime.now(),
        category: category,
        isRead: false,
      ),
    );

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails ?? _studyChannel,
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('showInstantNotification platform fallback: $e');
    }
  }

  Future<void> triggerTestClassReminder() async {
    final firstClass = MockData().schedules.isNotEmpty
        ? MockData().schedules.first
        : null;
    await showInstantNotification(
      id: 1601,
      title: 'Pengingat H-1 Kuliah: ${firstClass?.title ?? "Statistika"}',
      body:
          'Besok pukul ${firstClass?.time ?? "09:00 - 10:40"} di ${firstClass?.room ?? "Ruang A.102"}. Jangan lupa bawa modul!',
      category: NotificationCategory.kuliah,
      androidDetails: _classChannel,
    );
  }

  Future<void> triggerTestTaskReminder() async {
    final firstTask = MockData().tasks.isNotEmpty
        ? MockData().tasks.first
        : null;
    await showInstantNotification(
      id: 1701,
      title:
          'Pengingat Deadline Tugas: ${firstTask?.courseName ?? "Statistika"}',
      body:
          'Tugas "${firstTask?.title ?? "Laporan Praktikum"}" batas pengumpulan ${firstTask?.deadlineText ?? "Hari ini, 20:00"}.',
      category: NotificationCategory.tugas,
      androidDetails: _taskChannel,
    );
  }

  Future<void> triggerTestStudyAlarm() async {
    final firstPlan = MockData().studyPlans.isNotEmpty
        ? MockData().studyPlans.first
        : null;
    await showInstantNotification(
      id: 1801,
      title:
          'Alarm Sesi Belajar: ${firstPlan?.courseName ?? "Pemrograman Web"}',
      body:
          'Saatnya mulai timer fokus "${firstPlan?.topic ?? "Slicing UI & Navigasi"}" selama ${firstPlan?.durationMinutes ?? 45} menit!',
      category: NotificationCategory.belajar,
      androidDetails: _studyChannel,
    );
  }

  Future<void> _scheduleOrFallbackShow({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required AndroidNotificationDetails androidDetails,
    String? payload,
  }) async {
    try {
      final now = DateTime.now();
      if (scheduledAt.isAfter(now)) {
        final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);
        final details = NotificationDetails(
          android: androidDetails,
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
        );
        try {
          await _plugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: tzDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            payload: payload,
          );
        } catch (_) {
          await _plugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: tzDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: payload,
          );
        }
      } else {
        await _plugin.show(
          id: id,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(
            android: androidDetails,
            iOS: const DarwinNotificationDetails(),
            macOS: const DarwinNotificationDetails(),
          ),
          payload: payload,
        );
      }
    } catch (e) {
      debugPrint('zonedSchedule fallback: $e');
    }
  }

  DateTime _nextClassDateTime(ScheduleItem schedule) {
    final now = DateTime.now();
    if (schedule.date != null) {
      return schedule.date!;
    }
    const dayMap = {
      'Senin': DateTime.monday,
      'Selasa': DateTime.tuesday,
      'Rabu': DateTime.wednesday,
      'Kamis': DateTime.thursday,
      'Jumat': DateTime.friday,
      'Sabtu': DateTime.saturday,
      'Minggu': DateTime.sunday,
    };
    final targetWeekday = dayMap[schedule.day] ?? DateTime.monday;
    int startHour = 8;
    int startMinute = 0;
    final firstPart =
        schedule.time.replaceAll('–', '-').split('-').first.trim();
    final hm = firstPart.split(':');
    if (hm.length == 2) {
      startHour = int.tryParse(hm[0]) ?? 8;
      startMinute = int.tryParse(hm[1]) ?? 0;
    }

    int daysUntil = (targetWeekday - now.weekday) % 7;
    if (daysUntil <= 0) daysUntil += 7;
    final classDay = DateTime(
      now.year,
      now.month,
      now.day,
      startHour,
      startMinute,
    ).add(Duration(days: daysUntil));
    return classDay;
  }

  void dispose() {
    _registrationSubscription?.cancel();
    _foregroundSubscription?.cancel();
    _openedAppSubscription?.cancel();
    installationId.dispose();
    authorizationStatus.dispose();
  }
}
