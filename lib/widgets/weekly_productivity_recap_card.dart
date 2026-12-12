import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class WeeklyProductivityRecapCard extends StatelessWidget {
  final int completedTasks;
  final int totalTasks;
  final double studyHours;
  final double targetStudyHours;
  final int completedSessions;
  final List<double> dailyStudyHours;
  final VoidCallback onTapDetail;

  const WeeklyProductivityRecapCard({
    super.key,
    required this.completedTasks,
    required this.totalTasks,
    required this.studyHours,
    required this.targetStudyHours,
    required this.completedSessions,
    required this.dailyStudyHours,
    required this.onTapDetail,
  });

  @override
  Widget build(BuildContext context) {
    final taskRatio =
        totalTasks > 0 ? (completedTasks / totalTasks).clamp(0.0, 1.0) : 0.0;
    final taskPercent = (taskRatio * 100).round();

    final studyRatio = targetStudyHours > 0
        ? (studyHours / targetStudyHours).clamp(0.0, 1.0)
        : 0.0;
    final studyPercent = (studyRatio * 100).round();

    final days = const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final safeDaily = dailyStudyHours.length == 7
        ? dailyStudyHours
        : List<double>.filled(7, 0.0);
    final maxDaily = safeDaily.fold<double>(
      2.5,
      (prev, el) => el > prev ? el : prev,
    );
    final todayIdx = (DateTime.now().weekday - 1).clamp(0, 6);

    final studyHoursStr = studyHours == studyHours.roundToDouble()
        ? studyHours.toStringAsFixed(0)
        : studyHours.toStringAsFixed(1);
    final targetStr = targetStudyHours == targetStudyHours.roundToDouble()
        ? targetStudyHours.toStringAsFixed(0)
        : targetStudyHours.toStringAsFixed(1);

    return InkWell(
      onTap: onTapDetail,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF10B981), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF10B981).withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppTheme.success,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.insights_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Weekly Productivity Recap',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.success,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Detail',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right,
                        size: 14,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Comparison: Tugas Selesai vs Jam Belajar Minggu Ini
            Row(
              children: [
                Expanded(
                  child: _buildComparisonBox(
                    label: 'Tugas Selesai',
                    percentText: '$taskPercent%',
                    subText: '$completedTasks/$totalTasks tugas tuntas',
                    progress: taskRatio,
                    accentColor: AppTheme.success,
                    bgColor: const Color(0xFFF0FDF4),
                    icon: Icons.task_alt_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildComparisonBox(
                    label: 'Jam Belajar',
                    percentText: '$studyPercent%',
                    subText: '$studyHoursStr/$targetStr jam ($completedSessions sesi)',
                    progress: studyRatio,
                    accentColor: AppTheme.primary,
                    bgColor: const Color(0xFFEFF6FF),
                    icon: Icons.timer_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Mini Bar Chart Distribusi Jam Belajar Minggu Ini
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Grafik Jam Belajar Minggu Ini',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Text(
                  'Total $studyHoursStr Jam',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 82,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (idx) {
                  final hours = safeDaily[idx];
                  final barRatio = (hours / maxDaily).clamp(0.08, 1.0);
                  final isToday = idx == todayIdx;

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        hours > 0 ? hours.toStringAsFixed(1) : '',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: isToday
                              ? AppTheme.primaryDark
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 22,
                        height: 46 * barRatio,
                        decoration: BoxDecoration(
                          color: hours > 0
                              ? (isToday
                                  ? AppTheme.primaryDark
                                  : AppTheme.primary)
                              : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        days[idx],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              isToday ? FontWeight.bold : FontWeight.w500,
                          color: isToday
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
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
    );
  }

  Widget _buildComparisonBox({
    required String label,
    required String percentText,
    required String subText,
    required double progress,
    required Color accentColor,
    required Color bgColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              Icon(icon, size: 15, color: accentColor),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            percentText,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
