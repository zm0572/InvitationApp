import 'package:flutter/material.dart';
import '../services/api_service.dart';

class RSVPProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _rsvps = [];
  Map<String, dynamic>? _selectedRSVP;
  Map<String, dynamic>? _rsvpSummary;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get rsvps => _rsvps;
  Map<String, dynamic>? get selectedRSVP => _selectedRSVP;
  Map<String, dynamic>? get rsvpSummary => _rsvpSummary;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> submitRSVP({
    required String invitationId,
    required String response,
    required int guestCount,
    required String? dietaryRestrictions,
    required String? specialRequests,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.submitRSVP(
      invitationId: invitationId,
      response: response,
      guestCount: guestCount,
      dietaryRestrictions: dietaryRestrictions,
      specialRequests: specialRequests,
    );

    _isLoading = false;

    if (result['success']) {
      _selectedRSVP = result['rsvp'];
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchRSVPs(String eventId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.listRSVPs(eventId);

    _isLoading = false;

    if (result['success']) {
      _rsvps = List<Map<String, dynamic>>.from(result['rsvps'] ?? []);
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<void> getRSVP(String invitationId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.getRSVP(invitationId);

    _isLoading = false;

    if (result['success']) {
      _selectedRSVP = result['rsvp'];
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<void> getRSVPSummary(String eventId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.getRSVPSummary(eventId);

    _isLoading = false;

    if (result['success']) {
      _rsvpSummary = result['summary'];
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<bool> updateRSVP({
    required String invitationId,
    required String response,
    required int guestCount,
    required String? dietaryRestrictions,
    required String? specialRequests,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.updateRSVP(
      invitationId: invitationId,
      response: response,
      guestCount: guestCount,
      dietaryRestrictions: dietaryRestrictions,
      specialRequests: specialRequests,
    );

    _isLoading = false;

    if (result['success']) {
      _selectedRSVP = result['rsvp'];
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
