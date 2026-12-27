import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/mock_data.dart';
import '../../models/schedule_item.dart';
import '../../theme/app_theme.dart';

class AddScheduleScreen extends StatefulWidget {
  final List<ScheduleItem>? existingSchedules;
  final ScheduleItem? scheduleToEdit;

  const AddScheduleScreen({
    super.key,
    this.existingSchedules,
    this.scheduleToEdit,
  });

  bool get isEditing => scheduleToEdit != null;

  @override
  State<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _courseController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();
  final TextEditingController _mapsLinkController = TextEditingController();

  String _selectedDay = 'Senin';
  ScheduleType _selectedType = ScheduleType.kuliah;
  int _selectedSks = 3;
  TimeOfDay _startTime = const TimeOfDay(hour: 13, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 14, minute: 40);

  bool _isMapLocationSelected = false;
  String _selectedMapPoint = 'Gedung A - Kampus Utama';
  LatLng _pickedLatLng = const LatLng(-0.91444, 100.45889);
  bool _hasCustomPin = false;
  String? _conflictMessage;

  final List<String> _dayOptions = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.scheduleToEdit != null) {
      final s = widget.scheduleToEdit!;
      _courseController.text = s.title;
      _selectedDay = s.day;
      _selectedType = s.type;
      _roomController.text = s.room;
      final existingCourse = MockData().courses.where(
        (c) => c.name.trim().toLowerCase() == s.title.trim().toLowerCase(),
      );
      if (existingCourse.isNotEmpty) {
        _selectedSks = existingCourse.first.sks;
      }

      if (s.locationDetail.startsWith('Titik Peta:')) {
        _isMapLocationSelected = true;
        final savedPoint = s.locationDetail.replaceFirst('Titik Peta:', '').trim();
        if (savedPoint.isNotEmpty) {
          _selectedMapPoint = savedPoint;
        }
        _mapsLinkController.text = '';
      } else {
        _isMapLocationSelected = false;
        _mapsLinkController.text = s.locationDetail;
      }

      final parts = s.time.replaceAll('–', '-').split('-');
      if (parts.length == 2) {
        final startParts = parts[0].trim().split(':');
        final endParts = parts[1].trim().split(':');
        if (startParts.length == 2 && endParts.length == 2) {
          final sh = int.tryParse(startParts[0]);
          final sm = int.tryParse(startParts[1]);
          final eh = int.tryParse(endParts[0]);
          final em = int.tryParse(endParts[1]);
          if (sh != null && sm != null) {
            _startTime = TimeOfDay(hour: sh, minute: sm);
          }
          if (eh != null && em != null) {
            _endTime = TimeOfDay(hour: eh, minute: em);
          }
        }
      }
    }
    _checkConflict();
  }

  @override
  void dispose() {
    _courseController.dispose();
    _roomController.dispose();
    _mapsLinkController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  int _timeToMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

  void _checkConflict() {
    final existing = widget.existingSchedules ?? MockData().schedules;
    final newStart = _timeToMinutes(_startTime);
    final newEnd = _timeToMinutes(_endTime);

    String? foundConflict;

    const minWorkMinutes = 6 * 60;
    const maxWorkMinutes = 18 * 60;
    if (newStart < minWorkMinutes ||
        newStart > maxWorkMinutes ||
        newEnd < minWorkMinutes ||
        newEnd > maxWorkMinutes) {
      setState(() {
        _conflictMessage = 'Harap masukkan jam yang valid (06.00-18.00)';
      });
      return;
    }

    if (newEnd <= newStart) {
      setState(() {
        _conflictMessage = 'Jam selesai harus lebih besar dari jam mulai.';
      });
      return;
    }

    for (final item in existing) {

      if (widget.scheduleToEdit != null && item.id == widget.scheduleToEdit!.id) {
        continue;
      }
      if (item.day == _selectedDay && item.type == _selectedType) {
        final parts = item.time.replaceAll('–', '-').split('-');
        if (parts.length == 2) {
          final startParts = parts[0].trim().split(':');
          final endParts = parts[1].trim().split(':');
          if (startParts.length == 2 && endParts.length == 2) {
            final existStart = int.tryParse(startParts[0])! * 60 + int.tryParse(startParts[1])!;
            final existEnd = int.tryParse(endParts[0])! * 60 + int.tryParse(endParts[1])!;

            if (newStart < existEnd && newEnd > existStart) {
              foundConflict = 'Bentrok dengan jadwal ${item.title}, ${item.day} ${item.time}';
              break;
            }
          }
        }
      }
    }

    setState(() {
      _conflictMessage = foundConflict;
    });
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
      });
      _checkConflict();
    }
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

  bool get _isLocationFilled {
    if (_isMapLocationSelected) return true;
    final link = _mapsLinkController.text.trim();
    if (link.isEmpty) return false;
    if (widget.isEditing && link == (widget.scheduleToEdit?.locationDetail ?? '').trim()) {
      return true;
    }
    return _isValidGoogleMapsLink(link);
  }

  bool get _canSave {
    final hasCourse = _courseController.text.trim().isNotEmpty;
    final hasRoom = _roomController.text.trim().isNotEmpty;
    final noConflict = _conflictMessage == null;
    return hasCourse && hasRoom && _isLocationFilled && noConflict;
  }

  void _onSavePressed() {
    if (!_canSave) return;

    final formattedTime = '${_formatTime(_startTime)} - ${_formatTime(_endTime)}';
    final coordSuffix = _hasCustomPin
        ? ' (${_pickedLatLng.latitude.toStringAsFixed(5)}, ${_pickedLatLng.longitude.toStringAsFixed(5)})'
        : '';
    final locationDetail = _isMapLocationSelected
        ? 'Titik Peta: $_selectedMapPoint$coordSuffix'
        : _mapsLinkController.text.trim();

    final courseName = _courseController.text.trim();
    final isEdit = widget.isEditing;
    final savedSchedule = isEdit
        ? widget.scheduleToEdit!.copyWith(
            title: courseName,
            subtitle: '${_selectedType == ScheduleType.kuliah ? "Kuliah" : "Kegiatan"} • ${_roomController.text.trim()}',
            time: formattedTime,
            day: _selectedDay,
            room: _roomController.text.trim(),
            locationDetail: locationDetail,
            type: _selectedType,
          )
        : ScheduleItem(
            id: 's_${DateTime.now().millisecondsSinceEpoch}',
            title: courseName,
            subtitle: '${_selectedType == ScheduleType.kuliah ? "Kuliah" : "Kegiatan"} • ${_roomController.text.trim()}',
            time: formattedTime,
            day: _selectedDay,
            room: _roomController.text.trim(),
            locationDetail: locationDetail,
            type: _selectedType,
            isNew: true,
          );

    if (isEdit) {
      MockData().updateSchedule(savedSchedule);
    } else {
      MockData().addSchedule(savedSchedule);
    }
    if (_selectedType == ScheduleType.kuliah) {
      MockData().updateCourseSks(
        courseName,
        _selectedSks,
        room: _roomController.text.trim(),
      );
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppTheme.successLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, color: AppTheme.success, size: 34),
                ),
                const SizedBox(height: 18),
                Text(
                  isEdit ? 'Jadwal berhasil diperbarui!' : 'Jadwal berhasil ditambahkan!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${savedSchedule.title}\n${savedSchedule.day}, ${savedSchedule.time}\n${savedSchedule.room}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.pop(context, savedSchedule);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                    ),
                    child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeleteConfirmationDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Hapus Jadwal',
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: AppTheme.textPrimary,
            ),
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus jadwal "${_courseController.text.trim().isNotEmpty ? _courseController.text.trim() : (widget.scheduleToEdit?.title ?? '')}"?',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Batal',
                style: TextStyle(
                  fontFamily: 'Inter',
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            FilledButton(
              onPressed: () {
                if (widget.scheduleToEdit != null) {
                  MockData().deleteSchedule(widget.scheduleToEdit!.id);
                }
                Navigator.pop(dialogContext);
                Navigator.pop(context, {'deleted': true, 'id': widget.scheduleToEdit?.id});
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text(
                'Ya, Hapus',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {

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
                        child: const Icon(
                          Icons.school_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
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
                          widget.isEditing ? 'Edit Jadwal Kuliah' : 'Tambah Jadwal Kuliah',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF172C46),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  Text(
                    widget.isEditing
                        ? 'Perbarui informasi jadwal kuliahmu.'
                        : 'Isi detail kuliah yang ingin ditambahkan.',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: Color(0xFF52657D),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.cardBorder),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('* Wajib diisi', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                      const SizedBox(height: 16),

                      const Text(
                        'Mata Kuliah *',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _courseController,
                        style: const TextStyle(fontSize: 14),
                        decoration: _buildInputDecoration(
                          hintText: 'Contoh: Pemrograman Web',
                          suffixIcon: const Icon(Icons.menu_book_outlined, size: 20, color: AppTheme.textSecondary),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),

                      const SizedBox(height: 14),

                      const Text(
                        'Hari *',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedDay,
                        isExpanded: true,
                        decoration: _buildInputDecoration(hintText: 'Pilih hari'),
                        icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.textSecondary),
                        items: _dayOptions
                            .map((d) => DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 14))))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedDay = val);
                            _checkConflict();
                          }
                        },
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
                                      hintText: 'Pilih jam',
                                      suffixIcon: const Icon(Icons.access_time_outlined, size: 20, color: AppTheme.textSecondary),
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
                                      hintText: 'Pilih jam',
                                      suffixIcon: const Icon(Icons.access_time_outlined, size: 20, color: AppTheme.textSecondary),
                                    ),
                                    child: Text(_formatTime(_endTime), style: const TextStyle(fontSize: 14)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      if (_conflictMessage != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                                  _conflictMessage!,
                                  style: const TextStyle(
                                    color: AppTheme.danger,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ruang *',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _roomController,
                                  style: const TextStyle(fontSize: 14),
                                  decoration: _buildInputDecoration(
                                    hintText: 'Contoh: Lab Komputer 2',
                                    suffixIcon: const Icon(Icons.meeting_room_outlined, size: 20, color: AppTheme.textSecondary),
                                  ),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'SKS *',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<int>(
                                  initialValue: _selectedSks,
                                  decoration: _buildInputDecoration(),
                                  items: [1, 2, 3, 4, 6]
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text('$s SKS', style: const TextStyle(fontSize: 13)),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedSks = val);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Lokasi *',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                          ),
                          Text(
                            _isLocationFilled ? 'Lokasi terpilih' : 'Belum diisi',
                            style: TextStyle(
                              fontSize: 11,
                              color: _isLocationFilled ? AppTheme.primary : AppTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  setState(() => _isMapLocationSelected = true);
                                  _showMapPointPicker();
                                },
                                borderRadius: BorderRadius.circular(100),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: _isMapLocationSelected ? AppTheme.surface : Colors.transparent,
                                    borderRadius: BorderRadius.circular(100),
                                    boxShadow: _isMapLocationSelected
                                        ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.location_on_outlined, size: 16, color: _isMapLocationSelected ? AppTheme.primary : AppTheme.textSecondary),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Pilih titik di peta',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: _isMapLocationSelected ? FontWeight.w600 : FontWeight.normal,
                                          color: _isMapLocationSelected ? AppTheme.primary : AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() => _isMapLocationSelected = false),
                                borderRadius: BorderRadius.circular(100),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: !_isMapLocationSelected ? AppTheme.surface : Colors.transparent,
                                    borderRadius: BorderRadius.circular(100),
                                    boxShadow: !_isMapLocationSelected
                                        ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_rounded, size: 16, color: !_isMapLocationSelected ? AppTheme.primary : AppTheme.textSecondary),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Tempel link',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: !_isMapLocationSelected ? FontWeight.w600 : FontWeight.normal,
                                          color: !_isMapLocationSelected ? AppTheme.primary : AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      if (!_isMapLocationSelected)
                        TextFormField(
                          controller: _mapsLinkController,
                          style: const TextStyle(fontSize: 14),
                          decoration: _buildInputDecoration(
                            labelText: 'Link Google Maps',
                            hintText: 'Tempel link lokasi kampus',
                            suffixIcon: const Icon(Icons.link_rounded, size: 20, color: AppTheme.textSecondary),
                          ),
                          onChanged: (_) => setState(() {}),
                        )
                      else
                        InkWell(
                          onTap: _showMapPointPicker,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.map_rounded, color: AppTheme.primary, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Titik terpilih: $_selectedMapPoint',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.primaryDark,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Ketuk untuk ubah gedung atau cari di Google Maps',
                                        style: TextStyle(fontSize: 11, color: AppTheme.primary),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _launchGoogleMapsSearch(_selectedMapPoint),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Cari Maps',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      const SizedBox(height: 6),
                      Text(
                        !_isMapLocationSelected &&
                                _mapsLinkController.text.trim().isNotEmpty &&
                                !_isLocationFilled
                            ? 'Gunakan tautan Google Maps yang valid (maps.app.goo.gl atau google.com/maps).'
                            : 'Wajib diisi. Pilih titik di peta atau tempel link.',
                        style: TextStyle(
                          fontSize: 11,
                          color: !_isMapLocationSelected &&
                                  _mapsLinkController.text.trim().isNotEmpty &&
                                  !_isLocationFilled
                              ? AppTheme.danger
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: AppTheme.cardBorder.withValues(alpha: 0.6)),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Text(
                      _conflictMessage != null
                          ? 'Perbaiki isian sebelum menyimpan.'
                          : _canSave
                              ? (widget.isEditing ? 'Perubahan siap disimpan' : 'Lokasi valid • Siap disimpan')
                              : 'Lengkapi isian untuk mengaktifkan Simpan.',
                      style: TextStyle(
                        fontSize: 11,
                        color: _conflictMessage != null ? AppTheme.danger : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: _canSave ? _onSavePressed : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: _canSave ? AppTheme.primary : const Color(0xFFCBD5E1),
                        disabledBackgroundColor: const Color(0xFFE2E8F0),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        widget.isEditing ? 'Simpan Perubahan' : 'Simpan Jadwal',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: _canSave ? Colors.white : const Color(0xFF94A3B8),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),

                  if (widget.isEditing) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: TextButton(
                        onPressed: _showDeleteConfirmationDialog,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          padding: EdgeInsets.zero,
                        ),
                        child: const Text(
                          'Hapus Jadwal',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    String? labelText,
    String? hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: AppTheme.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.cardBorder, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );
  }

  Future<void> _launchGoogleMapsSearch(String place) async {
    final queryText = place.trim().isEmpty
        ? 'Universitas Andalas'
        : 'Universitas Andalas ${place.trim()}';
    final encoded = Uri.encodeComponent(queryText);
    final googleMapsAppUrl = Uri.parse('geo:-0.91444,100.45889?q=$encoded');
    final webUrl = Uri.parse('https://www.google.com/maps/search/?api=1&query=$encoded');

    try {
      if (await canLaunchUrl(googleMapsAppUrl)) {
        await launchUrl(googleMapsAppUrl, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(webUrl, mode: LaunchMode.platformDefault);
      } catch (err) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat membuka Google Maps: $err'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
  }

  void _showMapPointPicker() {
    final controller = TextEditingController(text: _selectedMapPoint);
    LatLng tempLatLng = _pickedLatLng;
    bool tempCustomPin = _hasCustomPin;
    final mapController = MapController();
    const buildings = [
      'Gedung A',
      'Gedung B',
      'Gedung C',
      'Gedung D',
      'Gedung E',
      'Gedung F',
      'Gedung G',
      'Gedung H',
      'Gedung I / FTI',
      'Lab Komputer',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Titik / Gedung Kampus',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ketuk peta untuk menandai titik koordinat sendiri, atau pilih shortcut gedung di bawah.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 210,
                    width: double.infinity,
                    child: FlutterMap(
                      mapController: mapController,
                      options: MapOptions(
                        initialCenter: tempLatLng,
                        initialZoom: 16.5,
                        onTap: (_, point) {
                          setSheetState(() {
                            tempLatLng = point;
                            tempCustomPin = true;
                          });
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.mahastudy',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: tempLatLng,
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.location_pin,
                                color: Color(0xFFDC2626),
                                size: 38,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pin: ${tempLatLng.latitude.toStringAsFixed(5)}, ${tempLatLng.longitude.toStringAsFixed(5)} (ketuk peta untuk pindah pin)',
                  style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: 'Nama Gedung / Lokasi',
                    hintText: 'Contoh: Gedung H',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                  onChanged: (_) => setSheetState(() {}),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: buildings.map((b) {
                    final selected = controller.text.trim().toLowerCase() == b.toLowerCase();
                    return ChoiceChip(
                      label: Text(b, style: const TextStyle(fontSize: 12)),
                      selected: selected,
                      selectedColor: AppTheme.primaryLight,
                      onSelected: (_) {
                        setSheetState(() => controller.text = b);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _launchGoogleMapsSearch(controller.text),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Cari di Maps'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final value = controller.text.trim();
                          if (value.isEmpty) return;
                          setState(() {
                            _selectedMapPoint = value;
                            _pickedLatLng = tempLatLng;
                            _hasCustomPin = tempCustomPin;
                            _isMapLocationSelected = true;
                          });
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Pilih Titik Ini'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
