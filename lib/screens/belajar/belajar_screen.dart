import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/study_plan_item.dart';
import '../../models/study_plan_model.dart';
import '../../theme/app_theme.dart';
import '../../utils/notification_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/study_session_card.dart';
import 'add_study_plan_screen.dart';
import 'detail_rencana_screen.dart';
import 'progres_belajar_screen.dart';
import 'weekly_recap_screen.dart';
import 'pomodoro_selector_sheet.dart';
import 'sesi_belajar_timer_screen.dart';

class BelajarScreen extends StatefulWidget {
  const BelajarScreen({super.key});

  @override
  State<BelajarScreen> createState() => _BelajarScreenState();
}

class _BelajarScreenState extends State<BelajarScreen> {
  final MockData _mockData = MockData();

  @override
  void initState() {
    super.initState();
    _mockData.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    _mockData.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _startTimerForPlan(StudyPlanItem plan) async {
    final defaultMinutes = plan.timerDefaultMinutes;
    final chosenMinutes = await showPomodoroSelectorSheet(
      context,
      currentMinutes: defaultMinutes,
    );
    if (!mounted) return;
    final minutes = chosenMinutes ?? defaultMinutes;

    final completed = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => SesiBelajarTimerScreen(
          planId: plan.id,
          courseCode: plan.courseCode,
          courseName: plan.courseName,
          topic: plan.topic,
          initialMinutes: minutes,
        ),
      ),
    );

    if (completed != null && mounted) {
      _mockData.recordStudySession(
        plan: plan,
        courseCode: plan.courseCode,
        courseName: plan.courseName,
        topic: plan.topic,
        completedMinutes: completed,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('Sesi belajar selesai (+$completed menit tersimpan ke SQLite)'),
            ],
          ),
          backgroundColor: AppTheme.success,
        ),
      );
    }
  }

  Future<void> _resumeActiveSession(ActiveStudySession session) async {
    final completed = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => SesiBelajarTimerScreen(
          planId: session.planId,
          courseCode: session.courseCode,
          courseName: session.courseName,
          topic: session.topic,
          initialMinutes: (session.totalSeconds / 60).ceil(),
          initialRemainingSeconds: session.currentRemainingSeconds,
          totalSecondsOverride: session.totalSeconds,
          startImmediately: session.isRunning,
        ),
      ),
    );

    if (completed != null && mounted) {
      StudyPlanItem? matchedPlan;
      if (session.planId != null) {
        final found = _mockData.studyPlans.where((p) => p.id == session.planId);
        if (found.isNotEmpty) matchedPlan = found.first;
      }
      _mockData.recordStudySession(
        plan: matchedPlan,
        courseCode: session.courseCode,
        courseName: session.courseName,
        topic: session.topic,
        completedMinutes: completed,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('Sesi belajar selesai (+$completed menit tersimpan ke SQLite)'),
            ],
          ),
          backgroundColor: AppTheme.success,
        ),
      );
    }
  }

  Widget _buildResumeSessionBar(ActiveStudySession session) {
    final rem = session.currentRemainingSeconds;
    final mins = (rem ~/ 60).toString().padLeft(2, '0');
    final secs = (rem % 60).toString().padLeft(2, '0');
    final elapsedMins = session.elapsedMinutes;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: const BoxDecoration(
              color: AppTheme.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              session.isRunning ? Icons.timer_rounded : Icons.pause_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.isRunning
                      ? 'Sesi Berjalan • ${session.courseName}'
                      : 'Sesi Dijeda • ${session.courseName}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Sudah belajar $elapsedMins menit • Sisa $mins:$secs',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _resumeActiveSession(session),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Lanjutkan',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            tooltip: 'Batalkan sesi',
            icon: const Icon(Icons.close, size: 18, color: AppTheme.textMuted),
            padding: const EdgeInsets.only(left: 4),
            constraints: const BoxConstraints(),
            onPressed: () {
              NotificationService().cancelTimerFinishedAlarm();
              _mockData.clearActiveStudySession();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Brand
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Mahastudy',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                      const Spacer(),
                      // Shortcut ke Weekly Productivity Recap (FR-21)
                      IconButton(
                        tooltip: 'Weekly Recap',
                        icon: const Icon(Icons.insights_rounded, color: AppTheme.primary),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const WeeklyRecapScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Rencana Belajar',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Atur sesi fokus belajar agar target tercapai.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Weekly Study Target Card (Hero Feature 3 - FR-09 & FR-21)
                  Builder(
                    builder: (context) {
                      final studyHours = _mockData.weeklyStudyHours;
                      final targetHours = _mockData.weeklyTargetHours;
                      final progress = _mockData.weeklyStudyProgress;
                      final percent = (progress * 100).round();
                      final remaining = (targetHours - studyHours).clamp(0.0, targetHours);
                      final remainingStr = remaining == remaining.roundToDouble()
                          ? remaining.toStringAsFixed(0)
                          : remaining.toStringAsFixed(1);
                      final targetStr = targetHours == targetHours.roundToDouble()
                          ? targetHours.toStringAsFixed(0)
                          : targetHours.toStringAsFixed(1);

                      return InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ProgresBelajarScreen()),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.cardBorder),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Target Minggu ini : ${_mockData.weeklyStudyHoursFormatted}/$targetStr Jam Belajar',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        '$percent%',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right, size: 16, color: AppTheme.textMuted),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 8,
                                  backgroundColor: AppTheme.cardBorder,
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    remaining <= 0
                                        ? 'Target belajar minggu ini tercapai!'
                                        : '$remainingStr jam lagi menuju targetmu',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    'Lihat Rincian Progres >',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primary.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_mockData.activeStudySession != null)
                    _buildResumeSessionBar(_mockData.activeStudySession!),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sesi belajarmu',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${_mockData.studyPlans.length} Rencana',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Study Plans List or Empty State (FR-14)
            Expanded(
              child: _mockData.studyPlans.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _mockData.studyPlans.length,
                      itemBuilder: (context, index) {
                        final plan = _mockData.studyPlans[index];
                        return StudySessionCard(
                          plan: plan,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailRencanaScreen(plan: plan),
                              ),
                            );
                          },
                          onStartTimer: () => _startTimerForPlan(plan),
                        );
                      },
                    ),
            ),

            // Bottom Action Button: + Tambah Rencana Belajar (FR-06)
            Padding(
              padding: const EdgeInsets.all(20),
              child: PrimaryButton(
                text: '+ Tambah Rencana Belajar',
                onPressed: _navigateToAddStudyPlan,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppTheme.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                size: 44,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Belum ada rencana belajar',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Yuk tentukan waktu dan target belajarmu hari ini agar lebih terarah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _navigateToAddStudyPlan() async {
    final result = await Navigator.push<StudyPlan>(
      context,
      MaterialPageRoute(builder: (_) => const AddStudyPlanScreen()),
    );
    if (!mounted || result == null) return;

    final code = result.course.length > 2
        ? result.course.substring(0, 2).toUpperCase()
        : result.course;
    final dur = (result.endTime.hour * 60 + result.endTime.minute) -
        (result.startTime.hour * 60 + result.startTime.minute);
    final durationMinutes = dur > 0 ? dur : 45;

    final newPlan = StudyPlanItem(
      id: 'sp_${DateTime.now().millisecondsSinceEpoch}',
      courseCode: code,
      courseName: result.course,
      topic: result.target,
      scheduledTime: '${StudyPlan.formatDate(result.date)}, ${result.formattedTime}',
      durationMinutes: durationMinutes,
    );

    final exactAlarmTime = DateTime(
      result.date.year,
      result.date.month,
      result.date.day,
      result.startTime.hour,
      result.startTime.minute,
    );

    _mockData.addStudyPlan(newPlan, scheduledAt: exactAlarmTime);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Rencana belajar berhasil dibuat'),
          ],
        ),
        backgroundColor: Color(0xFF24714E),
      ),
    );
  }
}
