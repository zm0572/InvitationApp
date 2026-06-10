import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../providers/invitation_provider.dart';
import '../providers/template_provider.dart';
import '../widgets/toggle_chips.dart';

class InvitationCreateScreenImproved extends StatefulWidget {
  final String eventId;

  const InvitationCreateScreenImproved({super.key, required this.eventId});

  @override
  State<InvitationCreateScreenImproved> createState() => _InvitationCreateScreenImprovedState();
}

class _InvitationCreateScreenImprovedState extends State<InvitationCreateScreenImproved> {
  // Controllers — never rebuilt, stable references
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bulkPhonesController = TextEditingController();

  String? _selectedTemplateId;
  String _selectedAudienceType = 'all';
  bool _isBulkMode = false;
  final List<Map<String, String>> _selectedRecipients = [];
  List<Contact> _contacts = [];
  bool _loadingContacts = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TemplateProvider>().fetchTemplates();
    });
    _loadContacts();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _nameController.dispose();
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
        if (mounted) setState(() => _loadingContacts = false);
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
    final name = _nameController.text.trim();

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
        'name': name.isEmpty ? phone : name,
        'audience_type': _selectedAudienceType,
      });
      _phoneController.clear();
      _emailController.clear();
      _nameController.clear();
    });
  }

  void _removeRecipient(int index) {
    setState(() => _selectedRecipients.removeAt(index));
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
                        _nameController.text = displayName;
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

  void _importAllContacts() {
    final filtered = _contacts.where((c) => c.phones.isNotEmpty).toList();
    if (filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contacts to import')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Contacts'),
        content: Text('Import ${filtered.length} contact(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                for (final contact in filtered) {
                  final displayName = contact.displayName?.isNotEmpty == true
                      ? contact.displayName!
                      : 'Unknown';
                  _selectedRecipients.add({
                    'phone': contact.phones.first.number,
                    'email': contact.emails.isNotEmpty ? contact.emails.first.address : '',
                    'name': displayName,
                    'audience_type': _selectedAudienceType,
                  });
                }
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Imported ${filtered.length} contact(s)')),
              );
            },
            child: const Text('Import'),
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
      // Use RepaintBoundary to isolate repaints
      body: RepaintBoundary(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mode toggle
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
                // Contact buttons — only depend on _loadingContacts and _contacts.length
                _ContactButtons(
                  loadingContacts: _loadingContacts,
                  contactCount: _contacts.length,
                  phoneContactCount: _contacts.where((c) => c.phones.isNotEmpty).length,
                  onSelectFromPhoneBook: _selectContactFromPhoneBook,
                  onImportAll: _importAllContacts,
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                const Text(
                  'Add Recipient:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 12),
                // TextFields — isolated, no setState on typing
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Name (Optional)',
                    hintText: 'John Doe',
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone Number *',
                    hintText: '+1234567890',
                    prefixIcon: const Icon(Icons.phone),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: 'Email (Optional)',
                    hintText: 'recipient@example.com',
                    prefixIcon: const Icon(Icons.email),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Audience Type:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                ToggleChips<String>(
                  items: const [
                    ToggleChipItem(value: 'all', label: 'All', icon: Icons.people),
                    ToggleChipItem(value: 'men', label: 'Men', icon: Icons.man),
                    ToggleChipItem(value: 'ladies', label: 'Ladies', icon: Icons.woman),
                    ToggleChipItem(value: 'children', label: 'Children', icon: Icons.child_care),
                  ],
                  selected: _selectedAudienceType,
                  onChanged: (v) => setState(() => _selectedAudienceType = v),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _addRecipient,
                    child: const Text('Add Recipient'),
                  ),
                ),
                const SizedBox(height: 20),
                if (_selectedRecipients.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recipients (${_selectedRecipients.length}):',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _selectedRecipients.clear()),
                        icon: const Icon(Icons.clear_all, size: 16),
                        label: const Text('Clear All'),
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Recipients list — isolated widget
                  _RecipientsList(
                    recipients: _selectedRecipients,
                    onRemove: _removeRecipient,
                  ),
                ],
              ] else ...[
                TextField(
                  controller: _bulkPhonesController,
                  decoration: InputDecoration(
                    labelText: 'Phone Numbers (one per line)',
                    hintText: '+1234567890\n+0987654321',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  maxLines: 6,
                  keyboardType: TextInputType.phone,
                ),
              ],
              const SizedBox(height: 16),
              // Template selector — only rebuilds when templates change
              _TemplateSelector(
                selectedTemplateId: _selectedTemplateId,
                onChanged: (value) => setState(() => _selectedTemplateId = value),
              ),
              const SizedBox(height: 32),
              // Error + submit — only rebuilds when provider changes
              _SubmitSection(
                isBulkMode: _isBulkMode,
                recipientCount: _selectedRecipients.length,
                onSubmit: _submitForm,
              ),
            ],
          ),
        ),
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
      if (allSuccess) navigator.pop();
    } else {
      if (_selectedRecipients.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one recipient')),
        );
        return;
      }

      bool allSuccess = true;
      for (final recipient in _selectedRecipients) {
        final success = await invitationProvider.createInvitation(
          eventId: widget.eventId,
          recipientName: recipient['name']!,
          recipientEmail: recipient['email']!.isEmpty ? '' : recipient['email']!,
          recipientPhone: recipient['phone']!,
          audienceType: recipient['audience_type'] ?? 'all',
          templateId: _selectedTemplateId,
        );
        if (!success) allSuccess = false;
      }

      if (!mounted) return;
      if (allSuccess) navigator.pop();
    }
  }
}

// ─── Extracted sub-widgets to prevent full-screen rebuilds ───────────────────

class _ContactButtons extends StatelessWidget {
  final bool loadingContacts;
  final int contactCount;
  final int phoneContactCount;
  final VoidCallback onSelectFromPhoneBook;
  final VoidCallback onImportAll;

  const _ContactButtons({
    required this.loadingContacts,
    required this.contactCount,
    required this.phoneContactCount,
    required this.onSelectFromPhoneBook,
    required this.onImportAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: loadingContacts ? null : onSelectFromPhoneBook,
            icon: const Icon(Icons.contacts),
            label: Text(loadingContacts
                ? 'Loading Contacts...'
                : 'Select from Phone Book ($contactCount)'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade600),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: loadingContacts ? null : onImportAll,
            icon: const Icon(Icons.group_add),
            label: Text('Import All Contacts ($phoneContactCount)'),
          ),
        ),
      ],
    );
  }
}

class _RecipientsList extends StatelessWidget {
  final List<Map<String, String>> recipients;
  final void Function(int) onRemove;

  const _RecipientsList({required this.recipients, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: recipients.length,
        separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade300),
        itemBuilder: (context, index) {
          final recipient = recipients[index];
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipient['name']!,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(recipient['phone']!, style: const TextStyle(fontSize: 13)),
                      if (recipient['email']!.isNotEmpty)
                        Text(
                          recipient['email']!,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => onRemove(index),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TemplateSelector extends StatelessWidget {
  final String? selectedTemplateId;
  final ValueChanged<String?> onChanged;

  const _TemplateSelector({required this.selectedTemplateId, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Consumer<TemplateProvider>(
      builder: (context, templateProvider, _) {
        if (templateProvider.templates.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Template (Optional)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButton<String>(
              isExpanded: true,
              value: selectedTemplateId,
              hint: const Text('Select a template'),
              items: templateProvider.templates.map<DropdownMenuItem<String>>((template) {
                return DropdownMenuItem<String>(
                  value: template['template_id'] as String,
                  child: Text(template['name'] ?? 'Unnamed'),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ],
        );
      },
    );
  }
}

class _SubmitSection extends StatelessWidget {
  final bool isBulkMode;
  final int recipientCount;
  final VoidCallback onSubmit;

  const _SubmitSection({
    required this.isBulkMode,
    required this.recipientCount,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<InvitationProvider>(
      builder: (context, invitationProvider, _) {
        return Column(
          children: [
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
                onPressed: invitationProvider.isLoading ? null : onSubmit,
                child: invitationProvider.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isBulkMode
                        ? 'Send Bulk'
                        : 'Send Invitations ($recipientCount)'),
              ),
            ),
          ],
        );
      },
    );
  }
}
