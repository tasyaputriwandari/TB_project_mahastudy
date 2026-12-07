class StudySessionLog {
  final String id;
  final String? planId;
  final String courseCode;
  final String courseName;
  final String topic;
  final int durationMinutes;
  final DateTime completedAt;

  const StudySessionLog({
    required this.id,
    this.planId,
    required this.courseCode,
    required this.courseName,
    required this.topic,
    required this.durationMinutes,
    required this.completedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'planId': planId,
        'courseCode': courseCode,
        'courseName': courseName,
        'topic': topic,
        'durationMinutes': durationMinutes,
        'completedAt': completedAt.toIso8601String(),
      };

  factory StudySessionLog.fromMap(Map<String, dynamic> map) {
    return StudySessionLog(
      id: map['id']?.toString() ?? '',
      planId: map['planId']?.toString(),
      courseCode: map['courseCode']?.toString() ?? 'MK',
      courseName: map['courseName']?.toString() ?? '',
      topic: map['topic']?.toString() ?? '',
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 0,
      completedAt:
          DateTime.tryParse(map['completedAt']?.toString() ?? '') ??
              DateTime.now(),
    );
  }
}
