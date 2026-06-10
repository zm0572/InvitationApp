import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ReminderProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _reminders = [];
  Map<String, dynamic>? _selectedReminder;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get reminders => _reminders;
  Map<String, dynamic>? get selectedReminder => _selectedReminder;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> scheduleReminder({
    required String eventId,
    required DateTime reminderTime,
    required String reminderType,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.scheduleReminder(
      eventId: eventId,
      reminderTime: reminderTime,
      reminderType: reminderType,
    );

    _isLoading = false;

    if (result['success']) {
      _reminders.add(result['reminder']);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchReminders(String eventId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.listReminders(eventId);

    _isLoading = false;

    if (result['success']) {
      _reminders = List<Map<String, dynamic>>.from(result['reminders'] ?? []);
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<void> getReminder(String reminderId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.getReminder(reminderId);

    _isLoading = false;

    if (result['success']) {
      _selectedReminder = result['reminder'];
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<bool> updateReminder({
    required String reminderId,
    required DateTime reminderTime,
    required String reminderType,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.updateReminder(
      reminderId: reminderId,
      reminderTime: reminderTime,
      reminderType: reminderType,
    );

    _isLoading = false;

    if (result['success']) {
      final index = _reminders.indexWhere((r) => r['reminder_id'] == reminderId);
      if (index != -1) {
        _reminders[index] = result['reminder'];
      }
      _selectedReminder = result['reminder'];
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelReminder(String reminderId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.cancelReminder(reminderId);

    _isLoading = false;

    if (result['success']) {
      _reminders.removeWhere((r) => r['reminder_id'] == reminderId);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
