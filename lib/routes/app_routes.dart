import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../models/task_item.dart';
import '../screens/main_navigation_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/tugas/detail_tugas_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String home = '/home';
  static const String detailTugas = '/detail-tugas';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute<void>(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
      case home:
        return MaterialPageRoute<void>(
          builder: (_) => const MainNavigationScreen(),
          settings: settings,
        );
      case detailTugas:
        final args = settings.arguments;
        if (args is String) {
          TaskItem? matchedTask;
          for (final task in MockData().tasks) {
            if (task.id == args) {
              matchedTask = task;
              break;
            }
          }
          if (matchedTask != null) {
            return MaterialPageRoute<void>(
              builder: (_) => DetailTugasScreen(task: matchedTask!),
              settings: settings,
            );
          }
          return MaterialPageRoute<void>(
            builder: (_) => NotFoundScreen(
              message: 'Tugas dengan id "$args" tidak ditemukan.',
            ),
            settings: settings,
          );
        }
        return null;
      default:
        return null;
    }
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      builder: (_) => NotFoundScreen(routeName: settings.name),
      settings: settings,
    );
  }
}
