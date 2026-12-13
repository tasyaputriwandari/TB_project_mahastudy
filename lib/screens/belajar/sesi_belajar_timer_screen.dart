import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import '../../utils/notification_service.dart';
import '../../widgets/custom_button.dart';
import 'ringkasan_sesi_dialog.dart';

class SesiBelajarTimerScreen extends StatefulWidget {
  final String? planId;
  final String courseCode;
  final String courseName;
  final String topic;
  final int initialMinutes;
  final int? initialRemainingSeconds;
  final int? totalSecondsOverride;
  final bool startImmediately;

  const SesiBelajarTimerScreen({
    super.key,
    this.planId,
    this.courseCode = '',
    required this.courseName,
    required this.topic,
    this.initialMinutes = 45,
    this.initialRemainingSeconds,
    this.totalSecondsOverride,
    this.startImmediately = true,
  });

  @override
  State<SesiBelajarTimerScreen> createState() => _SesiBelajarTimerScreenState();
}

class _SesiBelajarTimerScreenState extends State<SesiBelajarTimerScreen>
    with WidgetsBindingObserver {
  final MockData _mockData = MockData();
  late int _remainingSeconds;
  late int _totalSeconds;
  Timer? _timer;
  DateTime? _targetEndTime;
  bool _isRunning = true;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _totalSeconds = widget.totalSecondsOverride ?? (widget.initialMinutes * 60);
    _remainingSeconds =
        (widget.initialRemainingSeconds ?? _totalSeconds).clamp(0, _totalSeconds);
    _isRunning = widget.startImmediately;

    if (_isRunning) {
      if (_remainingSeconds <= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _finishSessionFromTimer());
      } else {
        _startTimer();
      }
    } else {
      _persistActiveSession();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isRunning && _targetEndTime != null) {
      _syncWithTargetEndTime();
    } else if (state == AppLifecycleState.paused && _isRunning) {
      _persistActiveSession();
    }
  }

  void _syncWithTargetEndTime() {
    if (_targetEndTime == null || _isCompleting) return;
    final diff = _targetEndTime!.difference(DateTime.now()).inSeconds;
    if (diff <= 0) {
      setState(() {
        _remainingSeconds = 0;
        _isRunning = false;
      });
      _finishSessionFromTimer();
    } else {
      setState(() => _remainingSeconds = diff.clamp(0, _totalSeconds));
    }
  }

  void _persistActiveSession() {
    _mockData.setActiveStudySession(
      ActiveStudySession(
        planId: widget.planId,
        courseCode: widget.courseCode,
        courseName: widget.courseName,
        topic: widget.topic,
        totalSeconds: _totalSeconds,
        remainingSeconds: _remainingSeconds,
        isRunning: _isRunning,
        targetEndTime: _targetEndTime,
      ),
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _isRunning = true;
    _targetEndTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
    NotificationService().scheduleTimerFinishedAlarm(
      courseName: widget.courseName,
      topic: widget.topic,
      minutes: (_totalSeconds / 60).ceil(),
      targetEndTime: _targetEndTime!,
    );
    _persistActiveSession();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_targetEndTime != null) {
        final diff = _targetEndTime!.difference(DateTime.now()).inSeconds;
        if (diff > 0) {
          setState(() => _remainingSeconds = diff.clamp(0, _totalSeconds));
        } else {
          setState(() => _remainingSeconds = 0);
          _finishSessionFromTimer();
        }
      }
    });
  }

  void _finishSessionFromTimer() {
    if (_isCompleting) return;
    _isCompleting = true;
    _timer?.cancel();
    _targetEndTime = null;
    if (mounted) {
      setState(() => _isRunning = false);
    }
    _mockData.clearActiveStudySession();
    NotificationService().showTimerFinishedAlarm(
      courseName: widget.courseName,
      topic: widget.topic,
      minutes: (_totalSeconds / 60).ceil(),
    );
    _showCompletedDialog();
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      _syncWithTargetEndTime();
      _targetEndTime = null;
      NotificationService().cancelTimerFinishedAlarm();
      setState(() => _isRunning = false);
      _persistActiveSession();
    } else {
      if (_remainingSeconds <= 0) {
        _remainingSeconds = _totalSeconds;
      }
      setState(() => _isRunning = true);
      _startTimer();
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    _targetEndTime = null;
    NotificationService().cancelTimerFinishedAlarm();
    _mockData.clearActiveStudySession();
    setState(() {
      _remainingSeconds = _totalSeconds;
      _isRunning = false;
    });
  }

  Future<void> _showCompletedDialog() async {
    _timer?.cancel();
    _targetEndTime = null;
    NotificationService().cancelTimerFinishedAlarm();
    _mockData.clearActiveStudySession();

    final elapsedSec = _totalSeconds - _remainingSeconds;
    final totalMin = (_totalSeconds / 60).ceil().clamp(1, 999);
    final elapsedMin = (elapsedSec / 60).ceil().clamp(1, totalMin);

    final res = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => RingkasanSesiDialog(
        courseName: widget.courseName,
        topic: widget.topic,
        initialMinutes: totalMin,
        completedMinutes: elapsedMin,
      ),
    );

    if (mounted) {
      Navigator.pop(context, res ?? elapsedMin);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime() {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalSeconds > 0 ? _remainingSeconds / _totalSeconds : 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Sesi Belajar'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Pill: SESI BERLANGSUNG
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isRunning ? 'SESI BERLANGSUNG' : 'SESI DIJEDA',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Subject Title & Topic
              Text(
                widget.courseName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Target: ${widget.topic}',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Spacer(),
              // Circular Countdown Timer
              Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Circular background track
                      SizedBox(
                        width: 220,
                        height: 220,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                        ),
                      ),
                      // Time display
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _formatTime(),
                            style: const TextStyle(
                              fontSize: 46,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'MENIT FOKUS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textMuted,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _isRunning
                    ? 'Tetap fokus dan selesaikan targetmu!'
                    : 'Sesi dijeda (${(_totalSeconds - _remainingSeconds) ~/ 60} menit telah berjalan). Kamu bisa keluar & lanjutkan kapan saja!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              // Pause / Play & Reset Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  InkWell(
                    onTap: _resetTimer,
                    borderRadius: BorderRadius.circular(28),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: const Icon(
                        Icons.refresh_rounded,
                        size: 24,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  InkWell(
                    onTap: _toggleTimer,
                    borderRadius: BorderRadius.circular(35),
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 72),
                ],
              ),
              const SizedBox(height: 18),
              // Secondary: Selesaikan Sesi
              SecondaryButton(
                text: 'Selesaikan Sesi',
                onPressed: () {
                  _timer?.cancel();
                  _showCompletedDialog();
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
