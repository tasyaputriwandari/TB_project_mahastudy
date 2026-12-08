enum TaskPriority { tinggi, sedang, rendah }
enum TaskStatus { belum, proses, selesai }

class TaskItem {
  final String id;
  final String courseId;
  final String courseName;
  final String title;
  final String deadlineText;
  final DateTime deadline;
  final TaskPriority priority;
  TaskStatus status;
  final String notes;
  final bool isRiskAlert;
  String? proofFileName;
  String? proofFileSize;
  String? proofFilePath;

  TaskItem({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.title,
    required this.deadlineText,
    required this.deadline,
    this.priority = TaskPriority.sedang,
    this.status = TaskStatus.belum,
    this.notes = '',
    this.isRiskAlert = false,
    this.proofFileName,
    this.proofFileSize,
    this.proofFilePath,
  });

  TaskItem copyWith({
    String? id,
    String? courseId,
    String? courseName,
    String? title,
    String? deadlineText,
    DateTime? deadline,
    TaskPriority? priority,
    TaskStatus? status,
    String? notes,
    bool? isRiskAlert,
    String? proofFileName,
    String? proofFileSize,
    String? proofFilePath,
  }) {
    return TaskItem(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      title: title ?? this.title,
      deadlineText: deadlineText ?? this.deadlineText,
      deadline: deadline ?? this.deadline,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      isRiskAlert: isRiskAlert ?? this.isRiskAlert,
      proofFileName: proofFileName ?? this.proofFileName,
      proofFileSize: proofFileSize ?? this.proofFileSize,
      proofFilePath: proofFilePath ?? this.proofFilePath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'courseId': courseId,
      'courseName': courseName,
      'title': title,
      'deadlineText': deadlineText,
      'deadline': deadline.toIso8601String(),
      'priority': priority.name,
      'status': status.name,
      'description': notes,
      'proofFileName': proofFileName,
      'proofFileSize': proofFileSize,
      'proofFilePath': proofFilePath,
    };
  }

  factory TaskItem.fromMap(Map<String, dynamic> map) {
    final parsedDeadline =
        DateTime.tryParse(map['deadline']?.toString() ?? '') ?? DateTime.now();
    final priorityStr = map['priority']?.toString() ?? 'sedang';
    final statusStr = map['status']?.toString() ?? 'belum';

    return TaskItem(
      id: map['id']?.toString() ?? '',
      courseId: map['courseId']?.toString() ?? '',
      courseName: map['courseName']?.toString() ?? 'Mata Kuliah',
      title: map['title']?.toString() ?? '',
      deadlineText: map['deadlineText']?.toString() ??
          '${parsedDeadline.day}/${parsedDeadline.month}, ${parsedDeadline.hour.toString().padLeft(2, '0')}:${parsedDeadline.minute.toString().padLeft(2, '0')}',
      deadline: parsedDeadline,
      priority: TaskPriority.values.firstWhere(
        (p) => p.name == priorityStr,
        orElse: () => TaskPriority.sedang,
      ),
      status: TaskStatus.values.firstWhere(
        (s) => s.name == statusStr,
        orElse: () => TaskStatus.belum,
      ),
      notes: map['description']?.toString() ?? '',
      proofFileName: map['proofFileName']?.toString(),
      proofFileSize: map['proofFileSize']?.toString(),
      proofFilePath: map['proofFilePath']?.toString(),
    );
  }

  String get priorityLabel {
    switch (priority) {
      case TaskPriority.tinggi:
        return 'Prioritas Tinggi';
      case TaskPriority.sedang:
        return 'Prioritas Sedang';
      case TaskPriority.rendah:
        return 'Prioritas Rendah';
    }
  }

  String get statusLabel {
    switch (status) {
      case TaskStatus.belum:
        return 'Belum dikerjakan';
      case TaskStatus.proses:
        return 'Sedang dikerjakan';
      case TaskStatus.selesai:
        return 'Selesai';
    }
  }
}
