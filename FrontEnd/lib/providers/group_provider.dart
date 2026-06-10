import 'package:flutter/material.dart';
import '../services/api_service.dart';

class GroupProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _groups = [];
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get groups => _groups;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchGroups() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    final result = await ApiService.listGroups();
    _isLoading = false;
    if (result['success']) {
      _groups = List<Map<String, dynamic>>.from(result['groups'] ?? []);
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>?> createGroup({
    required String name,
    String? description,
    List<Map<String, String>>? members,
  }) async {
    final result = await ApiService.createGroup(name: name, description: description, members: members);
    if (result['success']) {
      _groups.add(result['group']);
      notifyListeners();
      return result['group'];
    }
    _error = result['error'];
    notifyListeners();
    return null;
  }

  Future<bool> deleteGroup(String groupId) async {
    final result = await ApiService.deleteGroup(groupId);
    if (result['success']) {
      _groups.removeWhere((g) => g['group_id'] == groupId);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> addMember(String groupId, {required String name, required String phone, required String gender}) async {
    final result = await ApiService.addGroupMember(groupId, name: name, phone: phone, gender: gender);
    if (result['success']) {
      final idx = _groups.indexWhere((g) => g['group_id'] == groupId);
      if (idx != -1) {
        final members = List<Map<String, dynamic>>.from(_groups[idx]['members'] ?? []);
        members.add(result['member']);
        _groups[idx] = {..._groups[idx], 'members': members};
        notifyListeners();
      }
      return true;
    }
    return false;
  }

  Future<bool> removeMember(String groupId, String memberId) async {
    final result = await ApiService.removeGroupMember(groupId, memberId);
    if (result['success']) {
      final idx = _groups.indexWhere((g) => g['group_id'] == groupId);
      if (idx != -1) {
        final members = List<Map<String, dynamic>>.from(_groups[idx]['members'] ?? [])
          ..removeWhere((m) => m['member_id'] == memberId);
        _groups[idx] = {..._groups[idx], 'members': members};
        notifyListeners();
      }
      return true;
    }
    return false;
  }

  void clearAll() {
    _groups = [];
    _error = null;
    notifyListeners();
  }
}
