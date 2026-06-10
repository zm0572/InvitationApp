import 'package:flutter/material.dart';
import '../services/api_service.dart';

class MessageProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _messages = [];
  Map<String, dynamic>? _selectedMessage;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get messages => _messages;
  Map<String, dynamic>? get selectedMessage => _selectedMessage;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> sendMessage({
    required String invitationId,
    required String content,
    required String? recipientId,
    String messageType = 'text',
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.sendMessage(
      invitationId: invitationId,
      content: content,
      recipientId: recipientId,
      messageType: messageType,
    );

    _isLoading = false;

    if (result['success']) {
      _messages.insert(0, result['message']);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchMessages(String invitationId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.listMessages(invitationId);

    _isLoading = false;

    if (result['success']) {
      _messages = List<Map<String, dynamic>>.from(result['messages'] ?? []);
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<bool> markAsRead(String messageId) async {
    final result = await ApiService.markMessageAsRead(messageId);

    if (result['success']) {
      final index = _messages.indexWhere((m) => m['message_id'] == messageId);
      if (index != -1) {
        _messages[index]['status'] = 'read';
        _messages[index]['read_at'] = DateTime.now().toIso8601String();
      }
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> markConversationAsRead(String invitationId) async {
    final result = await ApiService.markConversationAsRead(invitationId);

    if (result['success']) {
      for (var message in _messages) {
        if (message['status'] != 'read') {
          message['status'] = 'read';
          message['read_at'] = DateTime.now().toIso8601String();
        }
      }
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> editMessage(String messageId, String newContent) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.editMessage(messageId, newContent);

    _isLoading = false;

    if (result['success']) {
      final index = _messages.indexWhere((m) => m['message_id'] == messageId);
      if (index != -1) {
        _messages[index]['content'] = newContent;
        _messages[index]['is_edited'] = true;
        _messages[index]['edited_at'] = DateTime.now().toIso8601String();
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

  Future<bool> deleteMessage(String messageId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.deleteMessage(messageId);

    _isLoading = false;

    if (result['success']) {
      _messages.removeWhere((m) => m['message_id'] == messageId);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<int> getUnreadCount(String invitationId) async {
    final result = await ApiService.getUnreadMessageCount(invitationId);
    if (result['success']) {
      return result['unread_count'] ?? 0;
    }
    return 0;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
