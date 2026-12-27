import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/schedule_item.dart';
import '../../theme/app_theme.dart';
import '../../widgets/location_picker_section.dart';

class FormUjianScreen extends StatefulWidget {
  final ScheduleItem? examToEdit;

  const FormUjianScreen({super.key, this.examToEdit});

  bool get isEditing => examToEdit != null;

  @override
  State<FormUjianScreen> createState() => _FormUjianScreenState();
}

class _FormUjianScreenState extends State<FormUjianScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedCourse = 'Statistika';
  String _selectedExamType = 'UTS';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 3));
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  late final TextEditingController _roomController;
  late final TextEditingController _notesController;
  late String _locationDetail;
  String? _errorMessage;

  final List<String> _examTypes = ['UTS', 'UAS'];

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      final e = widget.examToEdit!;
      _selectedCourse = e.title.replaceAll(RegExp(r'^(UTS|UAS|Kuis|Responsi)\s+'), '');
      _selectedExamType = e.examType ?? 'UTS';
      if (e.date != null) _selectedDate = e.date!;
      _roomController = TextEditingController(text: e.room);
      _notesController = TextEditingController(text: e.notes ?? '');
      _locationDetail = e.locationDetail.isNotEmpty
          ? e.locationDetail
          : 'Titik Peta: Gedung A - Kampus Utama';

      final parts = e.time.replaceAll('–', '-').split('-');
      if (parts.length == 2) {
        final startParts = parts[0].trim().split(':');
        final endParts = parts[1].trim().split(':');
        if (startParts.length == 2 && endParts.length == 2) {
          final sh = int.tryParse(startParts[0]);
          final sm = int.tryParse(startParts[1]);
          final eh = int.tryParse(endParts[0]);
          final em = int.tryParse(endParts[1]);
          if (sh != null && sm != null) _startTime = TimeOfDay(hour: sh, minute: sm);
          if (eh != null && em != null) _endTime = TimeOfDay(hour: eh, minute: em);
        }
      }
    } else {
      _roomController = TextEditingController();
      _notesController = TextEditingController();
      _locationDetail = 'Titik Peta: Gedung A - Kampus Utama';
    }
  }

  @override
  void dispose() {
    _roomController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool _isValidGoogleMapsLink(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return false;
    }
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();
    return host == 'maps.app.goo.gl' ||
        host == 'maps.google.com' ||
        host == 'maps.google.co.id' ||
        (host == 'goo.gl' && path.startsWith('/maps')) ||
        ((host == 'google.com' ||
                host == 'www.google.com' ||
                host == 'google.co.id' ||
                host == 'www.google.co.id') &&
            path.startsWith('/maps'));
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    final dayName = days[date.weekday - 1];
    return '$dayName, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      final examDay = DateTime(picked.year, picked.month, picked.day);
      setState(() {
        _selectedDate = picked;
        _errorMessage = examDay.isBefore(today)
            ? 'Harap masukkan tanggal yang valid'
            : null;
      });
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
        final startMinutes = _startTime.hour * 60 + _startTime.minute;
        final endMinutes = _endTime.hour * 60 + _endTime.minute;
        if (startMinutes < 6 * 60 ||
            startMinutes > 18 * 60 ||
            endMinutes < 6 * 60 ||
            endMinutes > 18 * 60) {
          _errorMessage = 'Harap masukkan jam yang valid (06.00-18.00)';
        } else if (endMinutes <= startMinutes) {
          _errorMessage = 'Jam selesai ujian harus lebih besar dari jam mulai.';
        } else {
          _errorMessage = null;
        }
      });
    }
  }

  void _validateAndSave() {
    setState(() => _errorMessage = null);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final examDay = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);

    if (examDay.isBefore(today)) {
      setState(() => _errorMessage = 'Harap masukkan tanggal yang valid');
      return;
    }

    final room = _roomController.text.trim();
    if (room.isEmpty) {
      setState(() => _errorMessage = 'Ruang ujian wajib diisi.');
      return;
    }

    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (startMinutes < 6 * 60 ||
        startMinutes > 18 * 60 ||
        endMinutes < 6 * 60 ||
        endMinutes > 18 * 60) {
      setState(() => _errorMessage = 'Harap masukkan jam yang valid (06.00-18.00)');
      return;
    }
    if (endMinutes <= startMinutes) {
      setState(() => _errorMessage = 'Jam selesai ujian harus lebih besar dari jam mulai.');
      return;
    }

    final startDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _startTime.hour,
      _startTime.minute,
    );
    if (!widget.isEditing &&
        _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day &&
        startDateTime.isBefore(now)) {
      setState(() => _errorMessage = 'Jam mulai ujian tidak boleh di waktu yang sudah lewat.');
      return;
    }

    if (!_locationDetail.startsWith('Titik Peta:') &&
        !_isValidGoogleMapsLink(_locationDetail)) {
      setState(() => _errorMessage = 'Gunakan tautan Google Maps yang valid (maps.app.goo.gl atau google.com/maps).');
      return;
    }

    final formattedTime = '${_formatTime(_startTime)} - ${_formatTime(_endTime)}';
    const dayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    final dayName = dayNames[_selectedDate.weekday - 1];
    final targetCourse = (_selectedCourse ?? '').trim();

    for (final s in MockData().schedules) {
      if (widget.isEditing && s.id == widget.examToEdit!.id) continue;

      if (s.type == ScheduleType.ujian) {
        final existingCourse = s.title
            .replaceAll(RegExp(r'^(UTS|UAS|Kuis|Responsi)\s+'), '')
            .trim();
        if (existingCourse.toLowerCase() == targetCourse.toLowerCase()) {
          setState(() => _errorMessage = 'Mata kuliah $targetCourse sudah memiliki jadwal ujian (maksimal 1 ujian per mata kuliah).');
          return;
        }
        final sameDay = s.date != null
            ? (s.date!.year == _selectedDate.year &&
                s.date!.month == _selectedDate.month &&
                s.date!.day == _selectedDate.day)
            : s.day.toLowerCase() == dayName.toLowerCase();
        if (sameDay && _hasTimeOverlap(s.time, startMinutes, endMinutes)) {
          setState(() => _errorMessage = 'Jam ujian bentrok dengan ${s.title} (${s.time}).');
          return;
        }
      }
    }

    final title = '$_selectedExamType $_selectedCourse';
    final examItem = ScheduleItem(
      id: widget.isEditing ? widget.examToEdit!.id : 'u_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      subtitle: '$_selectedExamType • $room',
      time: formattedTime,
      day: dayName,
      room: room,
      locationDetail: _locationDetail,
      type: ScheduleType.ujian,
      date: _selectedDate,
      dateFormatted: _formatDate(_selectedDate),
      examType: _selectedExamType,
      notes: _notesController.text.trim(),
    );

    if (widget.isEditing) {
      MockData().updateSchedule(examItem);
    } else {
      MockData().addSchedule(examItem);
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: AppTheme.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, color: AppTheme.success, size: 30),
              ),
              const SizedBox(height: 16),
              Text(
                widget.isEditing ? 'Jadwal Ujian Diperbarui!' : 'Jadwal Ujian Tersimpan!',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                '${examItem.title}\n${examItem.dateFormatted}\n${examItem.time} • ${examItem.room}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogCtx);
                    Navigator.pop(context, examItem);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _hasTimeOverlap(String timeRange, int newStart, int newEnd) {
    final parts = timeRange.replaceAll('–', '-').split('-');
    if (parts.length != 2) return false;
    final sp = parts[0].trim().split(':');
    final ep = parts[1].trim().split(':');
    if (sp.length != 2 || ep.length != 2) return false;
    final es = (int.tryParse(sp[0]) ?? 0) * 60 + (int.tryParse(sp[1]) ?? 0);
    final ee = (int.tryParse(ep[0]) ?? 0) * 60 + (int.tryParse(ep[1]) ?? 0);
    return newStart < ee && newEnd > es;
  }

  void _confirmDeleteExam() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hapus Jadwal Ujian'),
        content: Text('Apakah Anda yakin ingin menghapus jadwal "${widget.examToEdit!.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              Navigator.pop(context, {'deleted': true, 'id': widget.examToEdit!.id});
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableCourses = MockData().availableCourseNames;
    if (availableCourses.isNotEmpty &&
        (_selectedCourse == null || !availableCourses.contains(_selectedCourse))) {
      _selectedCourse = availableCourses.first;
    }

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Column(
          children: [

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.school_rounded, size: 12, color: Colors.white),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Mahastudy',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(Icons.arrow_back, size: 22, color: Color(0xFF172C46)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.isEditing ? 'Edit Jadwal Ujian' : 'Tambah Jadwal Ujian',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF172C46),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.isEditing
                        ? 'Perbarui detail tanggal, jam, dan ruangan ujian.'
                        : 'Atur jadwal UTS, UAS, atau kuis agar tidak terlewat.',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.cardBorder),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFDA4AF)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppTheme.danger, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: AppTheme.danger,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jenis Ujian *',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedExamType,
                                  decoration: _buildInputDecoration(),
                                  items: _examTypes
                                      .map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13))))
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedExamType = val);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Mata Kuliah *',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedCourse,
                                  isExpanded: true,
                                  decoration: _buildInputDecoration(),
                                  items: availableCourses
                                      .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13))))
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedCourse = val);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Tanggal Ujian * (Tidak boleh masa lampau)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: _buildInputDecoration(
                            suffixIcon: const Icon(Icons.calendar_month_outlined, size: 20, color: AppTheme.textSecondary),
                          ),
                          child: Text(_formatDate(_selectedDate), style: const TextStyle(fontSize: 14)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Waktu Mulai *',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () => _pickTime(isStart: true),
                                  borderRadius: BorderRadius.circular(12),
                                  child: InputDecorator(
                                    decoration: _buildInputDecoration(
                                      suffixIcon: const Icon(Icons.access_time, size: 18, color: AppTheme.textSecondary),
                                    ),
                                    child: Text(_formatTime(_startTime), style: const TextStyle(fontSize: 14)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Waktu Selesai *',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () => _pickTime(isStart: false),
                                  borderRadius: BorderRadius.circular(12),
                                  child: InputDecorator(
                                    decoration: _buildInputDecoration(
                                      suffixIcon: const Icon(Icons.access_time, size: 18, color: AppTheme.textSecondary),
                                    ),
                                    child: Text(_formatTime(_endTime), style: const TextStyle(fontSize: 14)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Ruang / Kelas Ujian *',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _roomController,
                        decoration: _buildInputDecoration(hintText: 'Contoh: Ruang B.201'),
                        onChanged: (_) {
                          if (_errorMessage != null) setState(() => _errorMessage = null);
                        },
                      ),
                      const SizedBox(height: 14),

                      LocationPickerSection(
                        label: 'Lokasi Peta / Link Google Maps',
                        initialLocationDetail: _locationDetail,
                        onLocationChanged: (val) => _locationDetail = val,
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Catatan Ujian (Opsional)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: _buildInputDecoration(hintText: 'Cth: Bawa kalkulator scientific, open 1 lembar rumus.'),
                      ),

                      const SizedBox(height: 32),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: _validateAndSave,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            widget.isEditing ? 'Simpan Perubahan' : 'Simpan Jadwal Ujian',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                      ),
                      if (widget.isEditing) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: _confirmDeleteExam,
                            icon: const Icon(Icons.delete_outline, color: AppTheme.danger, size: 18),
                            label: const Text(
                              'Hapus Jadwal Ujian',
                              style: TextStyle(color: AppTheme.danger, fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppTheme.danger),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({Widget? suffixIcon, String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );
  }
}
