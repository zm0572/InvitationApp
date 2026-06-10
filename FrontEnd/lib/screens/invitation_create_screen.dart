import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../providers/invitation_provider.dart';
import '../providers/template_provider.dart';
import '../widgets/toggle_chips.dart';

class InvitationCreateScreen extends StatefulWidget {
  final String eventId;

  const InvitationCreateScreen({super.key, required this.eventId});

  @override
  State<InvitationCreateScreen> createState() => _InvitationCreateScreenState();
}

class _InvitationCreateScreenState extends State<InvitationCreateScreen> {
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _bulkPhonesController;
  String? _selectedTemplateId;
  bool _isBulkMode = false;
  final List<Map<String, String>> _selectedRecipients = [];
  List<Contact> _contacts = [];
  bool _loadingContacts = false;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _bulkPhonesController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TemplateProvider>().fetchTemplates();
    });
    _loadContacts();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _bulkPhonesController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _loadingContacts = true);
    try {
      final status = await FlutterContacts.permissions.request(PermissionType.read);
      if (status == PermissionStatus.granted) {
        final contacts = await FlutterContacts.getAll(
          properties: {ContactProperty.name, ContactProperty.phone, ContactProperty.email},
        );
        if (mounted) {
          setState(() {
            _contacts = contacts;
            _loadingContacts = false;
          });
        }
      } else {
        if (mounted) {
          setState(() => _loadingContacts = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingContacts = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading contacts: $e')),
        );
      }
    }
  }

  void _addRecipient() {
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();

    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phone number')),
      );
      return;
    }

    setState(() {
      _selectedRecipients.add({
        'phone': phone,
        'email': email,
      });
      _phoneController.clear();
      _emailController.clear();
    });
  }

  void _removeRecipient(int index) {
    setState(() {
      _selectedRecipients.removeAt(index);
    });
  }

  void _selectContactFromPhoneBook() {
    if (_contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contacts found')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Contact'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            itemCount: _contacts.length,
            itemBuilder: (context, index) {
              final contact = _contacts[index];
              final phones = contact.phones;
              final emails = contact.emails;
              final displayName = contact.displayName?.isNotEmpty == true
                  ? contact.displayName!
                  : 'Unknown';

              return ListTile(
                title: Text(displayName),
                subtitle: phones.isNotEmpty
                    ? Text(phones.first.number)
                    : const Text('No phone number'),
                onTap: phones.isNotEmpty
                    ? () {
                        _phoneController.text = phones.first.number;
                        if (emails.isNotEmpty) {
                          _emailController.text = emails.first.address;
                        }
                        Navigator.pop(context);
                      }
                    : null,
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Invitation'),
        elevation: 0,
      ),
      resizeToAvoidBottomInset: true,
      body: Consumer2<InvitationProvider, TemplateProvider>(
        builder: (context, invitationProvider, templateProvider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ToggleChips<bool>(
                  items: const [
                    ToggleChipItem(value: false, label: 'Single'),
                    ToggleChipItem(value: true, label: 'Bulk'),
                  ],
                  selected: _isBulkMode,
                  onChanged: (v) => setState(() => _isBulkMode = v),
                ),
                const SizedBox(height: 24),
                if (!_isBulkMode) ...[
                  // Phone book button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loadingContacts ? null : _selectContactFromPhoneBook,
                      icon: const Icon(Icons.contacts),
                      label: Text(_loadingContacts
                          ? 'Loading Contacts...'
                          : 'Select from Phone Book (${_contacts.length})'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text(
                    'Add Recipient:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  // Phone number field (required)
                  TextField(
                    controller: _phoneController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Phone Number *',
                      hintText: '+1234567890',
                      prefixIcon: const Icon(Icons.phone),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  // Email field (optional)
                  TextField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: 'Email (Optional)',
                      hintText: 'recipient@example.com',
                      prefixIcon: const Icon(Icons.email),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 16),
                  // Add button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _addRecipient,
                      child: const Text('Add Recipient'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Selected recipients list
                  if (_selectedRecipients.isNotEmpty) ...[
                    const Text(
                      'Recipients:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _selectedRecipients.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: Colors.grey.shade300,
                        ),
                        itemBuilder: (context, index) {
                          final recipient = _selectedRecipients[index];
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        recipient['phone']!,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (recipient['email']!.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text(
                                            recipient['email']!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _removeRecipient(index),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ] else ...[
                  // Bulk mode
                  TextField(
                    controller: _bulkPhonesController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Phone Numbers (one per line)',
                      hintText: '+1234567890\n+0987654321',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    maxLines: 6,
                    keyboardType: TextInputType.phone,
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Template (Optional)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (templateProvider.templates.isEmpty)
                  const Text('No templates available')
                else
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedTemplateId,
                    hint: const Text('Select a template'),
                    items: templateProvider.templates.map<DropdownMenuItem<String>>((template) {
                      return DropdownMenuItem<String>(
                        value: template['template_id'] as String,
                        child: Text(template['name'] ?? 'Unnamed'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedTemplateId = value);
                    },
                  ),
                const SizedBox(height: 32),
                if (invitationProvider.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        invitationProvider.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: invitationProvider.isLoading ? null : _submitForm,
                    child: invitationProvider.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isBulkMode ? 'Send Bulk' : 'Send Invitations'),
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
    final navigator = Navigator.of(context);
    final invitationProvider = context.read<InvitationProvider>();

    if (_isBulkMode) {
      if (_bulkPhonesController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter at least one phone number')),
        );
        return;
      }

      final phones = _bulkPhonesController.text
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      // For bulk mode, send invitations for each phone
      bool allSuccess = true;
      for (final phone in phones) {
        final success = await invitationProvider.createInvitation(
          eventId: widget.eventId,
          recipientEmail: '',
          recipientPhone: phone,
          templateId: _selectedTemplateId,
        );
        if (!success) allSuccess = false;
      }

      if (!mounted) return;
      if (allSuccess) {
        navigator.pop();
      }
    } else {
      if (_selectedRecipients.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one recipient')),
        );
        return;
      }

      // Send invitations for each recipient
      bool allSuccess = true;
      for (final recipient in _selectedRecipients) {
        final success = await invitationProvider.createInvitation(
          eventId: widget.eventId,
          recipientEmail: recipient['email']!.isEmpty ? '' : recipient['email']!,
          recipientPhone: recipient['phone']!,
          templateId: _selectedTemplateId,
        );
        if (!success) allSuccess = false;
      }

      if (!mounted) return;
      if (allSuccess) {
        navigator.pop();
      }
    }
  }
}
