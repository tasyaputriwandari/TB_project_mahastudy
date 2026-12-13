import 'package:flutter/material.dart';
import '../../models/schedule_item.dart';
import 'add_schedule_screen.dart';

class EditScheduleScreen extends StatelessWidget {
  final ScheduleItem scheduleToEdit;
  final List<ScheduleItem>? existingSchedules;

  const EditScheduleScreen({
    super.key,
    required this.scheduleToEdit,
    this.existingSchedules,
  });

  @override
  Widget build(BuildContext context) {
    return AddScheduleScreen(
      scheduleToEdit: scheduleToEdit,
      existingSchedules: existingSchedules,
    );
  }
}
