import 'package:flutter/material.dart';
import '../services/api_service.dart';

class InvitationProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _invitations = [];
  Map<String, dynamic>? _selectedInvitation;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get invitations => _invitations;
  Map<String, dynamic>? get selectedInvitation => _selectedInvitation;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> createInvitation({
    required String eventId,
    String? recipientName,
    required String recipientEmail,
    required String? recipientPhone,
    String? audienceType,
    int guestCount = 1,
    String? cardId,
    required String? templateId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.createInvitation(
      eventId: eventId,
      recipientName: recipientName,
      recipientEmail: recipientEmail,
      recipientPhone: recipientPhone,
      audienceType: audienceType,
      guestCount: guestCount,
      cardId: cardId,
      templateId: templateId,
    );

    _isLoading = false;

    if (result['success']) {
      _invitations.add(result['invitation']);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<bool> bulkSendInvitations({
    required String eventId,
    required List<String> emails,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.bulkSendInvitations(
      eventId: eventId,
      emails: emails,
    );

    _isLoading = false;

    if (result['success']) {
      await fetchInvitations(eventId);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchInvitations(String eventId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.listInvitations(eventId);

    _isLoading = false;

    if (result['success']) {
      _invitations = List<Map<String, dynamic>>.from(result['invitations'] ?? []);
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<void> getInvitation(String invitationId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.getInvitation(invitationId);

    _isLoading = false;

    if (result['success']) {
      _selectedInvitation = result['invitation'];
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<bool> resendInvitation(String invitationId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.resendInvitation(invitationId);

    _isLoading = false;

    if (result['success']) {
      final index = _invitations.indexWhere((i) => i['invitation_id'] == invitationId);
      if (index != -1) {
        _invitations[index] = result['invitation'];
      }
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteInvitation(String invitationId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.deleteInvitation(invitationId);

    _isLoading = false;

    if (result['success']) {
      _invitations.removeWhere((i) => i['invitation_id'] == invitationId);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteMultipleInvitations(List<String> invitationIds) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    bool allSuccess = true;
    for (final invitationId in invitationIds) {
      final result = await ApiService.deleteInvitation(invitationId);
      if (!result['success']) {
        allSuccess = false;
      }
    }

    _isLoading = false;

    if (allSuccess) {
      _invitations.removeWhere((i) => invitationIds.contains(i['invitation_id']));
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = 'Some invitations could not be deleted';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
