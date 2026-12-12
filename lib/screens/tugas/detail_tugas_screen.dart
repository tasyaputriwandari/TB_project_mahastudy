import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/mock_data.dart';
import '../../models/task_item.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';
import 'form_tambah_tugas_screen.dart';

class DetailTugasScreen extends StatefulWidget {
  final TaskItem task;

  const DetailTugasScreen({
    super.key,
    required this.task,
  });

  @override
  State<DetailTugasScreen> createState() => _DetailTugasScreenState();
}

class _DetailTugasScreenState extends State<DetailTugasScreen> {
  final MockData _mockData = MockData();
  final ImagePicker _picker = ImagePicker();
  late TaskItem _task;
  String? _uploadedFileName;
  String? _uploadedFileSize;
  String? _uploadedFilePath;
  bool _isUploading = false;

  static const int _maxFileBytes = 5 * 1024 * 1024; // Maks 5 MB (NFR-08)

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _uploadedFileName = _task.proofFileName;
    _uploadedFileSize = _task.proofFileSize;
    _uploadedFilePath = _task.proofFilePath;
  }

  void _showPickSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Sumber Bukti Tugas',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.primaryLight,
                    child: Icon(Icons.camera_alt_outlined, color: AppTheme.primary),
                  ),
                  title: const Text('Ambil Foto (Kamera)'),
                  subtitle: const Text('Foto langsung hasil pengerjaan tugas'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.primaryLight,
                    child: Icon(Icons.photo_library_outlined, color: AppTheme.primary),
                  ),
                  title: const Text('Pilih dari Galeri'),
                  subtitle: const Text('Pilih foto atau screenshot (Maks. 5 MB)'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _isUploading = true);
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (picked == null) {
        setState(() => _isUploading = false);
        return;
      }

      final int bytes = await picked.length();
      if (bytes > _maxFileBytes) {
        setState(() => _isUploading = false);
        if (!mounted) return;
        if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran file melebihi batas maksimal 5 MB!'),
            backgroundColor: AppTheme.danger,
          ),
        );
        return;
      }

      final String sizeLabel = bytes >= 1024 * 1024
          ? '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB'
          : '${(bytes / 1024).toStringAsFixed(0)} KB';
      final String sourceLabel =
          source == ImageSource.camera ? 'Foto kamera' : 'Foto galeri';

      setState(() {
        _isUploading = false;
        _uploadedFileName = picked.name;
        _uploadedFileSize = '$sizeLabel • $sourceLabel';
        _uploadedFilePath = picked.path;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bukti "${picked.name}" berhasil dipilih ($sizeLabel)'),
          backgroundColor: AppTheme.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tidak dapat mengakses kamera/galeri. Pastikan izin akses diberikan.',
          ),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  void _submitProof() {
    if (_uploadedFileName == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap unggah bukti pengerjaan terlebih dahulu!'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    _mockData.markTaskComplete(
      _task.id,
      _uploadedFileName!,
      _uploadedFileSize ?? '',
      filePath: _uploadedFilePath,
    );
    setState(() {
      _task = _task.copyWith(
        status: TaskStatus.selesai,
        proofFileName: _uploadedFileName,
        proofFileSize: _uploadedFileSize,
        proofFilePath: _uploadedFilePath,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tugas berhasil diselesaikan dengan bukti pengerjaan!'),
        backgroundColor: AppTheme.success,
      ),
    );

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _editTask() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FormTambahTugasScreen(existingTask: _task),
      ),
    );
    if (!mounted) return;
    final refreshed = _mockData.tasks.where((t) => t.id == _task.id);
    if (refreshed.isNotEmpty) {
      setState(() => _task = refreshed.first);
    }
  }

  Future<void> _confirmDeleteTask() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Tugas?'),
        content: Text('Tugas "${_task.title}" akan dihapus secara permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      _mockData.deleteTask(_task.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tugas berhasil dihapus'),
          backgroundColor: AppTheme.danger,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDone = _task.status == TaskStatus.selesai;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Detail Tugas'),
        actions: [
          if (!isDone)
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppTheme.textPrimary),
              tooltip: 'Edit Tugas',
              onPressed: _editTask,
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
            tooltip: 'Hapus Tugas',
            onPressed: _confirmDeleteTask,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _task.courseName.length > 2
                                ? _task.courseName.substring(0, 2).toUpperCase()
                                : _task.courseName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _task.courseName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _task.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.access_time, size: 14, color: AppTheme.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              _task.deadlineText,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _task.priority == TaskPriority.tinggi
                                ? AppTheme.dangerLight
                                : AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _task.priorityLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: _task.priority == TaskPriority.tinggi
                                  ? AppTheme.danger
                                  : AppTheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_task.notes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Divider(color: AppTheme.cardBorder),
                      const SizedBox(height: 8),
                      Text(
                        _task.notes,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!isDone) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Status Pengerjaan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatusChip(
                              label: 'Belum dikerjakan',
                              status: TaskStatus.belum,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatusChip(
                              label: 'Sedang dikerjakan',
                              status: TaskStatus.proses,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              // Upload Section Title
              const Text(
                'Unggah Bukti Pengerjaan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Foto dokumen atau screenshot hasil tugas (Maks. 5 MB)',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              // Upload Button / Card
              InkWell(
                onTap: isDone || _isUploading ? null : _showPickSourceSheet,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.5),
                      style: BorderStyle.solid,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: _isUploading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(
                                Icons.camera_alt_outlined,
                                size: 28,
                                color: AppTheme.primary,
                              ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _isUploading
                            ? 'Memproses file...'
                            : 'Unggah foto / screenshot bukti selesai (Maks. 5 MB)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // File Preview Card (clickable to view full-screen proof photo)
              if (_uploadedFileName != null) ...[
                const SizedBox(height: 14),
                InkWell(
                  onTap: (_uploadedFilePath != null && _uploadedFilePath!.isNotEmpty)
                      ? _showFullProofPreview
                      : null,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_uploadedFilePath != null && _uploadedFilePath!.isNotEmpty) ...[
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: kIsWeb
                                    ? Image.network(
                                        _uploadedFilePath!,
                                        height: 160,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                      )
                                    : Image.file(
                                        File(_uploadedFilePath!),
                                        height: 160,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                      ),
                              ),
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.zoom_in_rounded, color: Colors.white, size: 14),
                                      SizedBox(width: 4),
                                      Text(
                                        'Ketuk untuk lihat',
                                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.image_outlined, color: AppTheme.primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _uploadedFileName!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _uploadedFileSize ?? '',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isDone)
                            IconButton(
                              icon: const Icon(Icons.close, size: 18, color: AppTheme.textMuted),
                              onPressed: () {
                                setState(() {
                                  _uploadedFileName = null;
                                  _uploadedFileSize = null;
                                  _uploadedFilePath = null;
                                });
                              },
                            )
                          else
                            const Icon(Icons.check_circle, size: 20, color: AppTheme.success),
                        ],
                      ),
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pastikan bukti terlihat jelas sebelum dikirim.',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
              const SizedBox(height: 32),
              // Submit Button (FR-04: hanya aktif jika bukti foto sudah dipilih)
              PrimaryButton(
                text: isDone ? 'Tugas Selesai Dikumpulkan' : 'Kirim Bukti & Tandai Selesai',
                icon: isDone ? Icons.check_circle : Icons.send_rounded,
                onPressed: (isDone || _uploadedFileName == null) ? null : _submitProof,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullProofPreview() {
    final path = _uploadedFilePath;
    if (path == null || path.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: kIsWeb
                    ? Image.network(path, fit: BoxFit.contain)
                    : Image.file(File(path), fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(dialogCtx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip({
    required String label,
    required TaskStatus status,
  }) {
    final isSelected = _task.status == status;
    return InkWell(
      onTap: () {
        _mockData.updateTaskStatus(_task.id, status);
        setState(() {
          _task = _task.copyWith(status: status);
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryLight : AppTheme.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
