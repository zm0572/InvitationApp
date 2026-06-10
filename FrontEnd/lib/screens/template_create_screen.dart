import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/template_provider.dart';

class TemplateCreateScreen extends StatefulWidget {
  final Map<String, dynamic>? template;

  const TemplateCreateScreen({super.key, this.template});

  @override
  State<TemplateCreateScreen> createState() => _TemplateCreateScreenState();
}

class _TemplateCreateScreenState extends State<TemplateCreateScreen> {
  late TextEditingController _nameController;
  late TextEditingController _subjectController;
  late TextEditingController _bodyController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.template?['name'] ?? '');
    _subjectController = TextEditingController(text: widget.template?['subject'] ?? '');
    _bodyController = TextEditingController(text: widget.template?['body'] ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.template == null ? 'Create Template' : 'Edit Template'),
        elevation: 0,
      ),
      body: Consumer<TemplateProvider>(
        builder: (context, templateProvider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Template Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _subjectController,
                  decoration: InputDecoration(
                    labelText: 'Subject',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _bodyController,
                  decoration: InputDecoration(
                    labelText: 'Body',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    hintText: 'Use {event_name}, {date}, {location} for placeholders',
                  ),
                  maxLines: 6,
                ),
                const SizedBox(height: 32),
                if (templateProvider.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        templateProvider.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: templateProvider.isLoading ? null : _submitForm,
                    child: templateProvider.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.template == null ? 'Create' : 'Update'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_nameController.text.isEmpty ||
        _subjectController.text.isEmpty ||
        _bodyController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    final navigator = Navigator.of(context);
    final templateProvider = context.read<TemplateProvider>();
    bool success;

    if (widget.template == null) {
      success = await templateProvider.createTemplate(
        name: _nameController.text,
        subject: _subjectController.text,
        body: _bodyController.text,
      );
    } else {
      success = await templateProvider.updateTemplate(
        templateId: widget.template!['template_id'],
        name: _nameController.text,
        subject: _subjectController.text,
        body: _bodyController.text,
      );
    }

    if (!mounted) return;
    if (success) {
      navigator.pop();
    }
  }
}
