import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TemplateProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _templates = [];
  List<Map<String, dynamic>> _userTemplates = [];
  Map<String, dynamic>? _selectedTemplate;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get templates => _templates;
  List<Map<String, dynamic>> get userTemplates => _userTemplates;
  Map<String, dynamic>? get selectedTemplate => _selectedTemplate;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchTemplates() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.listTemplates();

    _isLoading = false;

    if (result['success']) {
      _templates = List<Map<String, dynamic>>.from(result['templates'] ?? []);
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<void> fetchUserTemplates() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.getUserTemplates();

    _isLoading = false;

    if (result['success']) {
      _userTemplates = List<Map<String, dynamic>>.from(result['templates'] ?? []);
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<void> getTemplate(String templateId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.getTemplate(templateId);

    _isLoading = false;

    if (result['success']) {
      _selectedTemplate = result['template'];
      _error = null;
    } else {
      _error = result['error'];
    }
    notifyListeners();
  }

  Future<bool> createTemplate({
    required String name,
    required String subject,
    required String body,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.createTemplate(
      name: name,
      subject: subject,
      body: body,
    );

    _isLoading = false;

    if (result['success']) {
      _userTemplates.add(result['template']);
      _error = null;
      notifyListeners();
      return true;
    } else {
      _error = result['error'];
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTemplate({
    required String templateId,
    required String name,
    required String subject,
    required String body,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final result = await ApiService.updateTemplate(
      templateId: templateId,
      name: name,
      subject: subject,
      body: body,
    );

    _isLoading = false;

    if (result['success']) {
      final index = _userTemplates.indexWhere((t) => t['template_id'] == templateId);
      if (index != -1) {
        _userTemplates[index] = result['template'];
      }
      _selectedTemplate = result['template'];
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
