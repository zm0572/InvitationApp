import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EventProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _events = [];
  Map<String, dynamic>? _selectedEvent;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get events => _events;
  Map<String, dynamic>? get selectedEvent => _selectedEvent;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> createEvent({
    required String title,
    required String description,
    required String location,
    DateTime? eventDate,          // Optional — null for main events
    required String eventType,
    String? cardId,
    String? parentEventId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.createEvent(
      title: title,
      description: description,
      location: location,
      eventDate: eventDate,
      eventType: eventType,
      cardId: cardId,
      parentEventId: parentEventId,
    );

    _isLoading = false;

    if (result['success']) {
      _events.add(result['event']);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchEvents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.listEvents();

    _isLoading = false;

    if (result['success']) {
      _events = List<Map<String, dynamic>>.from(result['events'] ?? []);
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<void> getEvent(String eventId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.getEvent(eventId);

    _isLoading = false;

    if (result['success']) {
      _selectedEvent = result['event'];
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<bool> updateEvent({
    required String eventId,
    required String title,
    required String description,
    required String location,
    DateTime? eventDate,
    required String eventType,
    String? cardId,
    String? parentEventId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.updateEvent(
      eventId: eventId,
      title: title,
      description: description,
      location: location,
      eventDate: eventDate,
      eventType: eventType,
      cardId: cardId,
    );

    _isLoading = false;

    if (result['success']) {
      final index = _events.indexWhere((e) => e['event_id'] == eventId);
      if (index != -1) {
        _events[index] = result['event'];
      }
      _selectedEvent = result['event'];
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getSubEvents(String parentEventId) async {
    final result = await ApiService.getSubEvents(parentEventId);
    
    if (result['success']) {
      return List<Map<String, dynamic>>.from(result['sub_events'] ?? []);
    } else {
      return [];
    }
  }

  Future<bool> deleteEvent(String eventId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.deleteEvent(eventId);

    _isLoading = false;

    if (result['success']) {
      _events.removeWhere((e) => e['event_id'] == eventId);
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

  void clearAll() {
    _events = [];
    _selectedEvent = null;
    _error = null;
    notifyListeners();
  }
}
