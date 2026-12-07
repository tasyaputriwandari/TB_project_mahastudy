import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/schedule_item.dart';
import '../../theme/app_theme.dart';

class WeeklyRecapScreen extends StatefulWidget {
  const WeeklyRecapScreen({super.key});

  @override
  State<WeeklyRecapScreen> createState() => _WeeklyRecapScreenState();
}

class _WeeklyRecapScreenState extends State<WeeklyRecapScreen> {
  final MockData _mockData = MockData();
  int _selectedWeekIndex = 0; // 0: Minggu Ini (Live), 1: Minggu Lalu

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

  String _formatPeriod(DateTime monday, String suffix) {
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
    final sunday = monday.add(const Duration(days: 6));
    if (monday.month == sunday.month) {
      return '${monday.day} – ${sunday.day} ${months[monday.month - 1]} ${monday.year} ($suffix)';
    }
    return '${monday.day} ${months[monday.month - 1]} – ${sunday.day} ${months[sunday.month - 1]} ${sunday.year} ($suffix)';
  }

  @override
  Widget build(BuildContext context) {
    final thisMonday = _mockData.currentWeekMonday;
    final lastMonday = thisMonday.subtract(const Duration(days: 7));
    final orgCount = _mockData.schedules
        .where((s) => s.type == ScheduleType.organisasi)
        .length;

    final bool isCurrentWeek = _selectedWeekIndex == 0;
    final String period = isCurrentWeek
        ? _formatPeriod(thisMonday, 'Minggu Ini')
        : _formatPeriod(lastMonday, 'Minggu Lalu');

    final int taskPercent =
        isCurrentWeek ? _mockData.taskCompletionPercent : 90;
    final String taskSub = isCurrentWeek
        ? '${_mockData.completedTasksCount} dari ${_mockData.totalTasksCount} tugas selesai'
        : '9 dari 10 tugas selesai';

    final double studyHours =
        isCurrentWeek ? _mockData.weeklyStudyHours : 9.5;
    final double targetHours =
        isCurrentWeek ? _mockData.weeklyTargetHours : 10.0;
    final int studyPercent = targetHours > 0
        ? ((studyHours / targetHours) * 100).round()
        : 0;

    final int timerSessions =
        isCurrentWeek ? _mockData.currentWeekSessions.length : 7;
    final String orgAttendance = isCurrentWeek
        ? '$orgCount / $orgCount Kegiatan'
        : '2 / 2 Kegiatan';

    final List<double> dailyHours = isCurrentWeek
        ? _mockData.weeklyDailyStudyHours
        : const [2.0, 1.5, 2.0, 1.0, 1.5, 1.5, 0.0];

    final days = const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final maxH = dailyHours.fold<double>(
      2.5,
      (prev, el) => el > prev ? el : prev,
    );

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Weekly Productivity Recap'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Selector Rentang Minggu (PRD FR-21)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedWeekIndex = 0),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedWeekIndex == 0
                              ? AppTheme.primaryLight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Minggu Ini',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _selectedWeekIndex == 0
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedWeekIndex = 1),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedWeekIndex == 1
                              ? AppTheme.primaryLight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Minggu Lalu',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _selectedWeekIndex == 1
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              period,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 20),

            // Perbandingan Utama: Persentase Tugas Selesai vs Total Jam Belajar
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Perbandingan Tugas Selesai vs Jam Belajar',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildComparisonBar(
                    label: 'Persentase Tugas Selesai',
                    rightValue: '$taskPercent%',
                    progress: (taskPercent / 100.0).clamp(0.0, 1.0),
                    color: AppTheme.success,
                  ),
                  const SizedBox(height: 12),
                  _buildComparisonBar(
                    label: 'Capaian Jam Belajar',
                    rightValue:
                        '${studyHours.toStringAsFixed(1)} / ${targetHours.toStringAsFixed(0)} Jam ($studyPercent%)',
                    progress: targetHours > 0
                        ? (studyHours / targetHours).clamp(0.0, 1.0)
                        : 0.0,
                    color: AppTheme.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Grid 4 Metrik Produktivitas PRD FR-21
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.check_circle_outline,
                    iconColor: AppTheme.success,
                    title: 'Tugas Selesai',
                    value: '$taskPercent%',
                    sub: taskSub,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.timer_outlined,
                    iconColor: AppTheme.primary,
                    title: 'Jam Belajar',
                    value:
                        '${studyHours.toStringAsFixed(1)} / ${targetHours.toStringAsFixed(0)} Jam',
                    sub: '$studyPercent% Target',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.repeat_rounded,
                    iconColor: const Color(0xFF8B5CF6),
                    title: 'Konsistensi Timer',
                    value: '$timerSessions Sesi',
                    sub: 'Sesi fokus tuntas',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.groups_outlined,
                    iconColor: const Color(0xFFF59E0B),
                    title: 'Kegiatan Kampus',
                    value: orgAttendance,
                    sub: 'Terjadwal aktif',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Bar Chart Jam Belajar Harian
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Distribusi Waktu Belajar Harian (Jam)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 140,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(7, (idx) {
                        final h = dailyHours[idx];
                        final ratio = (h / maxH).clamp(0.05, 1.0);

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              h > 0 ? h.toStringAsFixed(1) : '',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 24,
                              height: 90 * ratio,
                              decoration: BoxDecoration(
                                color: h > 0
                                    ? AppTheme.primary
                                    : AppTheme.cardBorder,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              days[idx],
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComparisonBar({
    required String label,
    required String rightValue,
    required double progress,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
              ),
            ),
            Text(
              rightValue,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppTheme.cardBorder,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String sub,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
