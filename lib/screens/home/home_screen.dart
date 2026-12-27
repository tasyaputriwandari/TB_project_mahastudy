import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/schedule_item.dart';
import '../../models/task_item.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agenda_timeline_card.dart';
import '../../widgets/deadline_risk_banner.dart';
import '../../widgets/quick_action_card.dart';
import '../../widgets/weekly_productivity_recap_card.dart';
import '../belajar/weekly_recap_screen.dart';
import '../tugas/detail_tugas_screen.dart';
import '../jadwal/detail_jadwal_screen.dart';
import '../jadwal/smart_agenda_screen.dart';
import '../notifikasi/notifikasi_screen.dart';

class HomeScreen extends StatefulWidget {
  final Function(int) onNavigateTab;
  final Function(ScheduleType)? onNavigateScheduleType;

  const HomeScreen({
    super.key,
    required this.onNavigateTab,
    this.onNavigateScheduleType,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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

  String get _todayName {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    return days[(DateTime.now().weekday - 1).clamp(0, 6)];
  }

  String _formatTodayIndonesian() {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final now = DateTime.now();
    return '$_todayName, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (_mockData.showEmptyState) {
      return _buildEmptyState();
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
                    ],
                  ),
                  Row(
                    children: [

                      IconButton(
                        tooltip: 'Beralih Tampilan Demo (Data / Kosong)',
                        icon: const Icon(Icons.swap_horiz, size: 20, color: AppTheme.textMuted),
                        onPressed: () => _mockData.toggleEmptyState(),
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotifikasiScreen(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppTheme.cardBorder),
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                size: 20,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            if (_mockData.unreadNotificationCount > 0)
                              Positioned(
                                top: -2,
                                right: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFDC2626),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${_mockData.unreadNotificationCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo, ${_mockData.currentUser.displayNickname}',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _formatTodayIndonesian(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Aktif',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildHeroStat(
                            '${_mockData.schedules.where((s) => s.type == ScheduleType.kuliah).length}',
                            'Kelas',
                            onTap: () {
                              if (widget.onNavigateScheduleType != null) {
                                widget.onNavigateScheduleType!(ScheduleType.kuliah);
                              } else {
                                widget.onNavigateTab(1);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildHeroStat(
                            '${_mockData.tasks.where((t) => t.status != TaskStatus.selesai).length}',
                            'Tugas',
                            onTap: () => widget.onNavigateTab(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildHeroStat(
                            '${_mockData.schedules.where((s) => s.type == ScheduleType.organisasi).length}',
                            'Kegiatan',
                            onTap: () {
                              if (widget.onNavigateScheduleType != null) {
                                widget.onNavigateScheduleType!(ScheduleType.organisasi);
                              } else {
                                widget.onNavigateTab(1);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Smart Daily Agenda',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SmartAgendaScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      'Lihat semua',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: _buildAgendaPreview(),
              ),
              const SizedBox(height: 20),

              _buildRiskBanner(),
              const SizedBox(height: 20),

              WeeklyProductivityRecapCard(
                completedTasks: _mockData.completedTasksCount,
                totalTasks: _mockData.totalTasksCount,
                studyHours: _mockData.weeklyStudyHours,
                targetStudyHours: _mockData.weeklyTargetHours,
                completedSessions: _mockData.currentWeekSessions.length,
                dailyStudyHours: _mockData.weeklyDailyStudyHours,
                onTapDetail: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WeeklyRecapScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              const Text(
                'Akses cepat',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  QuickActionChip(
                    icon: Icons.calendar_month_outlined,
                    label: 'Jadwal Kuliah',
                    onTap: () => widget.onNavigateTab(1),
                  ),
                  QuickActionChip(
                    icon: Icons.assignment_outlined,
                    label: 'Jadwal Ujian',
                    onTap: () => widget.onNavigateTab(1),
                  ),
                  QuickActionChip(
                    icon: Icons.groups_outlined,
                    label: 'Kegiatan Organisasi',
                    onTap: () => widget.onNavigateTab(1),
                  ),
                  QuickActionChip(
                    icon: Icons.menu_book_outlined,
                    label: 'Study Planner',
                    onTap: () => widget.onNavigateTab(3),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
                    ],
                  ),
                  IconButton(
                    tooltip: 'Kembali ke tampilan isi',
                    icon: const Icon(Icons.swap_horiz, size: 20, color: AppTheme.textMuted),
                    onPressed: () => _mockData.toggleEmptyState(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${_mockData.currentUser.name}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatTodayIndonesian(),
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const Spacer(),

              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.4), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.calendar_today_rounded,
                        size: 44,
                        color: AppTheme.primary,
                      ),
                    ),
                    Positioned(
                      bottom: 22,
                      right: 22,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppTheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.add, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Belum ada aktivitas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Hari yang teratur dimulai dari satu jadwal.\nTambahkan kuliah pertamamu di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 240,
                child: ElevatedButton(
                  onPressed: () {
                    _mockData.toggleEmptyState();
                    widget.onNavigateTab(1);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Tambah jadwal pertama',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAgendaPreview() {
    final List<AgendaEntry> entries = [];

    for (final s in _mockData.schedules.where(
      (s) => s.day.toLowerCase() == _todayName.toLowerCase(),
    )) {
      IconData icon = Icons.school_outlined;
      Color color = AppTheme.primary;
      String subtitle = '${s.day} • ${s.room}';
      AgendaFilter category = AgendaFilter.kuliah;

      if (s.type == ScheduleType.ujian) {
        icon = Icons.assignment_late_outlined;
        color = const Color(0xFFEA580C);
        subtitle = '${s.dateFormatted ?? s.day} • ${s.room}';
        category = AgendaFilter.ujian;
      } else if (s.type == ScheduleType.organisasi) {
        icon = Icons.groups_outlined;
        color = const Color(0xFF7C3AED);
        subtitle = '${s.organizer ?? "Kegiatan"} • ${s.room}';
        category = AgendaFilter.organisasi;
      }

      entries.add(
        AgendaEntry(
          id: s.id,
          time: s.time.split('-').first.trim(),
          title: s.title,
          subtitle: subtitle,
          icon: icon,
          color: color,
          category: category,
          scheduleItem: s,
        ),
      );
    }

    for (final t in _mockData.tasks.where((t) => t.status != TaskStatus.selesai)) {
      entries.add(
        AgendaEntry(
          id: t.id,
          time: t.deadlineText.contains(',')
              ? t.deadlineText.split(',').last.trim()
              : '23:59',
          title: t.title,
          subtitle: 'Tugas • ${t.courseName}',
          icon: Icons.assignment_outlined,
          color: const Color(0xFF10B981),
          category: AgendaFilter.tugas,
          taskItem: t,
        ),
      );
    }

    for (final sp in _mockData.studyPlans.where((sp) => !sp.isCompleted)) {
      entries.add(
        AgendaEntry(
          id: sp.id,
          time: sp.scheduledTime.contains(',')
              ? sp.scheduledTime.split(',').last.trim()
              : '19:30',
          title: 'Belajar: ${sp.topic}',
          subtitle: '${sp.courseName} • ${sp.durationMinutes} Menit',
          icon: Icons.timer_outlined,
          color: const Color(0xFF0284C7),
          category: AgendaFilter.belajar,
        ),
      );
    }

    entries.sort((a, b) => a.time.compareTo(b.time));
    final preview = entries.take(3).toList();

    if (preview.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Tidak ada jadwal kuliah atau agenda untuk hari $_todayName.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < preview.length; i++) ...[
          if (i > 0) const Divider(height: 12, color: AppTheme.cardBorder),
          AgendaTimelineCard(
            time: preview[i].time,
            title: preview[i].title,
            subtitle: preview[i].subtitle,
            icon: preview[i].icon,
            badgeColor: preview[i].color,
            onTap: () {
              final item = preview[i];
              if (item.scheduleItem != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DetailJadwalScreen(schedule: item.scheduleItem!),
                  ),
                );
              } else if (item.taskItem != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DetailTugasScreen(task: item.taskItem!),
                  ),
                );
              } else {
                widget.onNavigateTab(3);
              }
            },
          ),
        ],
      ],
    );
  }

  Widget _buildRiskBanner() {
    final atRiskTasks = _mockData.tasks
        .where(
          (t) =>
              t.status != TaskStatus.selesai &&
              (t.isRiskAlert || _mockData.isTaskAtRisk(t)),
        )
        .toList();

    if (atRiskTasks.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        for (int i = 0; i < atRiskTasks.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          DeadlineRiskBanner(
            title: atRiskTasks[i].title,
            deadlineText: atRiskTasks[i].deadlineText,
            statusText: atRiskTasks[i].status == TaskStatus.proses
                ? 'Sedang dikerjakan'
                : 'Belum selesai',
            isOverdue: atRiskTasks[i].deadline.isBefore(DateTime.now()),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailTugasScreen(task: atRiskTasks[i]),
                ),
              );
            },
            onScheduleStudy: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailTugasScreen(task: atRiskTasks[i]),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildHeroStat(String count, String label, {VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: Colors.white.withValues(alpha: 0.25),
        highlightColor: Colors.white.withValues(alpha: 0.14),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
          ),
          child: Column(
            children: [
              Text(
                count,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 13,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
