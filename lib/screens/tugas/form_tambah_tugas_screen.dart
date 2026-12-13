import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/task_item.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_text_field.dart';

class FormTambahTugasScreen extends StatefulWidget {
  final TaskItem? existingTask;

  const FormTambahTugasScreen({super.key, this.existingTask});

  @override
  State<FormTambahTugasScreen> createState() => _FormTambahTugasScreenState();
}

class _FormTambahTugasScreenState extends State<FormTambahTugasScreen> {
  final MockData _mockData = MockData();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 2));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 23, minute: 59);
  TaskPriority _selectedPriority = TaskPriority.sedang;

  String? _titleError;
  String? _courseError;
  String? _deadlineError;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTask;
    if (existing != null) {
      _titleController.text = existing.title;
      _courseController.text = existing.courseName;
      _notesController.text = existing.notes;
      _selectedDate = existing.deadline;
      _selectedTime = TimeOfDay.fromDateTime(existing.deadline);
      _selectedPriority = existing.priority;
    }
    _titleController.addListener(_onTitleChanged);
    _courseController.addListener(_onCourseChanged);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _courseController.removeListener(_onCourseChanged);
    _titleController.dispose();
    _courseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onTitleChanged() {
    if (_titleError != null && _titleController.text.trim().isNotEmpty) {
      setState(() => _titleError = null);
    } else {
      if (mounted) setState(() {});
    }
  }

  void _onCourseChanged() {
    if (_courseError != null && _courseController.text.trim().isNotEmpty) {
      setState(() => _courseError = null);
    } else {
      if (mounted) setState(() {});
    }
  }

  void _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: _selectedTime,
      );
      if (pickedTime != null && mounted) {
        final combined = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
        setState(() {
          _selectedDate = pickedDate;
          _selectedTime = pickedTime;
          if (combined.isBefore(DateTime.now())) {
            _deadlineError = 'Deadline tidak boleh di masa lalu!';
          } else {
            _deadlineError = null;
          }
        });
      }
    }
  }

  void _saveTask() {
    setState(() {
      _titleError = null;
      _courseError = null;
      _deadlineError = null;
    });

    bool isValid = true;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _titleError = 'Judul tugas wajib diisi!');
      isValid = false;
    }

    if (_courseController.text.trim().isEmpty) {
      setState(() => _courseError = 'Mata kuliah wajib diisi!');
      isValid = false;
    }

    final deadlineDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    if (deadlineDateTime.isBefore(DateTime.now()) && !_isEditing) {
      setState(() => _deadlineError = 'Deadline tidak boleh di masa lalu!');
      isValid = false;
    }

    if (!isValid) return;

    final enteredCourseName = _courseController.text.trim();
    final matchedCourses = _mockData.courses.where(
      (c) => c.name.trim().toLowerCase() == enteredCourseName.toLowerCase(),
    );
    final courseId = matchedCourses.isNotEmpty
        ? matchedCourses.first.id
        : 'custom_${enteredCourseName.toLowerCase().replaceAll(' ', '_')}';
    final deadlineText =
        '${_selectedDate.day}/${_selectedDate.month}, ${_selectedTime.format(context)}';

    if (_isEditing) {
      final updatedTask = widget.existingTask!.copyWith(
        courseId: courseId,
        courseName: enteredCourseName,
        title: _titleController.text.trim(),
        deadlineText: deadlineText,
        deadline: deadlineDateTime,
        priority: _selectedPriority,
        notes: _notesController.text.trim(),
      );
      _mockData.updateTask(updatedTask);
      _showSuccessDialog(updatedTask);
      return;
    }

    final newTask = TaskItem(
      id: 't_${DateTime.now().millisecondsSinceEpoch}',
      courseId: courseId,
      courseName: enteredCourseName,
      title: _titleController.text.trim(),
      deadlineText: deadlineText,
      deadline: deadlineDateTime,
      priority: _selectedPriority,
      status: TaskStatus.belum,
      notes: _notesController.text.trim(),
    );

    _mockData.addTask(newTask);

    _showSuccessDialog(newTask);
  }

  void _showSuccessDialog(TaskItem task) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          backgroundColor: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF16A34A),
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isEditing
                        ? 'Perubahan Tugas Tersimpan!'
                        : 'Tugas Berhasil Ditambahkan!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172B4D),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isEditing
                        ? 'Data tugas telah diperbarui di daftar tugasmu.'
                        : 'Tugas telah tersimpan ke dalam daftar tugas aktifmu.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64758D),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSummaryRow(
                          icon: Icons.assignment_outlined,
                          label: 'Judul',
                          value: task.title,
                          isBold: true,
                        ),
                        const Divider(height: 14, thickness: 0.8, color: Color(0xFFE2E8F0)),
                        _buildSummaryRow(
                          icon: Icons.school_outlined,
                          label: 'Mata Kuliah',
                          value: task.courseName,
                        ),
                        const Divider(height: 14, thickness: 0.8, color: Color(0xFFE2E8F0)),
                        _buildSummaryRow(
                          icon: Icons.access_time_rounded,
                          label: 'Deadline',
                          value: '${task.deadlineText} WIB',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2867E8),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        if (mounted) {
                          Navigator.pop(context);
                        }
                      },
                      child: const Text(
                        'Lihat Daftar Tugas',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required String label,
    required String value,
    bool isBold = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF2867E8)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: Color(0xFF64758D)),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isBold ? FontWeight.w600 : FontWeight.w500,
                  color: const Color(0xFF172B4D),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isFormValid = _titleController.text.trim().isNotEmpty &&
        _courseController.text.trim().isNotEmpty &&
        _deadlineError == null &&
        _titleError == null &&
        _courseError == null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isEditing ? 'Edit Tugas' : 'Tambah Tugas'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Isi data tugas yang ingin dicatat.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              // Judul Tugas
              CustomTextField(
                label: 'Judul Tugas *',
                hint: 'Contoh: Laporan Praktikum Basis Data',
                controller: _titleController,
                errorText: _titleError != null ? '⚠️ $_titleError' : null,
              ),
              const SizedBox(height: 16),
              // Mata Kuliah Dropdown (tersinkronisasi dengan Jadwal Kuliah)
              const Text(
                'Mata Kuliah *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              ListenableBuilder(
                listenable: _mockData,
                builder: (context, _) {
                  final courseNames = _mockData.availableCourseNames;
                  final currentText = _courseController.text.trim();
                  if (currentText.isNotEmpty && !courseNames.contains(currentText)) {
                    courseNames.add(currentText);
                  }
                  final selectedValue = currentText.isNotEmpty
                      ? currentText
                      : (courseNames.isNotEmpty ? courseNames.first : null);
                  if (selectedValue != null && currentText.isEmpty) {
                    _courseController.text = selectedValue;
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: selectedValue,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.textSecondary),
                    decoration: InputDecoration(
                      errorText: _courseError,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.cardBorder, width: 1.2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
                      ),
                    ),
                    items: courseNames.map((name) {
                      return DropdownMenuItem(
                        value: name,
                        child: Text(name, style: const TextStyle(fontSize: 14)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _courseController.text = val);
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 16),
              // Batas Waktu Picker
              const Text(
                'Batas Waktu (Deadline) *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickDateTime,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _deadlineError != null ? AppTheme.danger : AppTheme.cardBorder,
                      width: _deadlineError != null ? 1.5 : 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year} pukul ${_selectedTime.format(context)}',
                        style: TextStyle(
                          fontSize: 14,
                          color: _deadlineError != null ? AppTheme.danger : AppTheme.textPrimary,
                        ),
                      ),
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: _deadlineError != null ? AppTheme.danger : AppTheme.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              if (_deadlineError != null) ...[
                const SizedBox(height: 4),
                Text(
                  '⚠️ $_deadlineError',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.danger,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              // Prioritas Selector
              const Text(
                'Prioritas',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildPriorityChip('Tinggi', TaskPriority.tinggi),
                  const SizedBox(width: 10),
                  _buildPriorityChip('Sedang', TaskPriority.sedang),
                  const SizedBox(width: 10),
                  _buildPriorityChip('Rendah', TaskPriority.rendah),
                ],
              ),
              const SizedBox(height: 18),
              // Catatan Tambahan
              CustomTextField(
                label: 'Catatan Tambahan (Opsional)',
                hint: 'Tuliskan detail atau instruksi tugas...',
                controller: _notesController,
                maxLines: 3,
              ),
              const SizedBox(height: 10),
              const Text(
                '* Kolom bertanda * wajib diisi.',
                style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isFormValid
                        ? AppTheme.primary
                        : const Color(0xFFCBD5E1),
                    foregroundColor: isFormValid
                        ? Colors.white
                        : const Color(0xFF94A3B8),
                    elevation: isFormValid ? 2 : 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _saveTask,
                  child: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan Tugas',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isFormValid ? Colors.white : const Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityChip(String label, TaskPriority priority) {
    final isSelected = _selectedPriority == priority;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedPriority = priority),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryLight : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppTheme.primary : AppTheme.cardBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isSelected) ...[
                const Icon(Icons.check, size: 14, color: AppTheme.primary),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
