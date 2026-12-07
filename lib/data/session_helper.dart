import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class SessionHelper {
  static const String _keyIsLoggedIn = 'session_is_logged_in';
  static const String _keyCurrentUser = 'session_current_user';
  static const String _keyRegisteredAccounts = 'session_registered_accounts';
  static const String _keyWeeklyTargetHours = 'session_weekly_target_hours';

  static Future<void> saveLoginSession(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, true);
      await prefs.setString(_keyCurrentUser, jsonEncode(user.toMap()));
    } catch (e) {
      debugPrint('SessionHelper saveLoginSession error: $e');
    }
  }

  static Future<void> clearLoginSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, false);
      await prefs.remove(_keyCurrentUser);
    } catch (e) {
      debugPrint('SessionHelper clearLoginSession error: $e');
    }
  }

  static Future<({bool isLoggedIn, UserModel? user})> loadLoginSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
      final rawUser = prefs.getString(_keyCurrentUser);
      if (!isLoggedIn || rawUser == null || rawUser.isEmpty) {
        return (isLoggedIn: false, user: null);
      }
      final decoded = jsonDecode(rawUser) as Map<String, dynamic>;
      return (isLoggedIn: true, user: UserModel.fromMap(decoded));
    } catch (e) {
      debugPrint('SessionHelper loadLoginSession error: $e');
      return (isLoggedIn: false, user: null);
    }
  }

  static Future<void> saveRegisteredAccounts(
    List<Map<String, dynamic>> accounts,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyRegisteredAccounts, jsonEncode(accounts));
    } catch (e) {
      debugPrint('SessionHelper saveRegisteredAccounts error: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> loadRegisteredAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyRegisteredAccounts);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (e) {
      debugPrint('SessionHelper loadRegisteredAccounts error: $e');
      return [];
    }
  }

  static Future<void> saveWeeklyTargetHours(double hours) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_keyWeeklyTargetHours, hours);
    } catch (e) {
      debugPrint('SessionHelper saveWeeklyTargetHours error: $e');
    }
  }

  static Future<double?> loadWeeklyTargetHours() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble(_keyWeeklyTargetHours);
    } catch (e) {
      return null;
    }
  }
}
