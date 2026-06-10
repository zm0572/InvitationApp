import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../providers/invitation_provider.dart';
import '../providers/event_provider.dart';
import '../providers/template_provider.dart';

// ─── Data model for a single invitee ─────────────────────────────────────────
class _Invitee {
  String name;
  String phone;
  // Per-sub-event audience config: subEventId -> _SubEventAudience
  Map<String, _SubEventAudience> subEventAudience;

  _Invitee({required this.name, required this.phone})
      : subEventAudience = {};
}

class _SubEventAudience {
  bool invited;
  String type;
  int maleCount;
  int femaleCount;

  _SubEventAudience()
      : invited = true,
        type = 'all',
        maleCount = 1,
        femaleCount = 1;

  int get totalCount {
    if (type == 'men') return maleCount;
    if (type == 'ladies') return femaleCount;
    return maleCount + femaleCount;
  }
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class InvitationCreateEnhancedScreen extends StatefulWidget {
  final String eventId;
  final String eventTitle;

  const InvitationCreateEnhancedScreen({
    super.key,
    required this.eventId,
    required this.eventTitle,
  });

  @override
  State<InvitationCreateEnhancedScreen> createState() =>
      _InvitationCreateEnhancedScreenState();
}

class _InvitationCreateEnhancedScreenState
    extends State<InvitationCreateEnhancedScreen>
    with SingleTickerProviderStateMixin {
  // All sub-events (loaded from backend)
  List<Map<String, dynamic>> _subEvents = [];
  bool _loadingSubEvents = false;

  // All invitees added
  final List<_Invitee> _invitees = [];

  // Phone contacts
  List<Contact> _contacts = [];
  bool _loadingContacts = false;

  // Add-invitee form
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  // Template
  String? _selectedTemplateId;

  // Tab controller
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TemplateProvider>().fetchTemplates();
      _loadSubEvents();
    });
    _loadContacts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  // ─── All event IDs (main + sub) ──────────────────────────────────────────
  List<Map<String, dynamic>> get _allEvents => [
        {'event_id': widget.eventId, 'title': widget.eventTitle, 'event_date': null},
        ..._subEvents,
      ];

  // ─── Loading ──────────────────────────────────────────────────────────────
  Future<void> _loadSubEvents() async {
    setState(() => _loadingSubEvents = true);
    try {
      final subs = await context.read<EventProvider>().getSubEvents(widget.eventId);
      if (mounted) {
        setState(() {
          _subEvents = subs;
          _loadingSubEvents = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingSubEvents = false);
    }
  }

  Future<void> _loadContacts() async {
    setState(() => _loadingContacts = true);
    try {
      final status = await FlutterContacts.permissions.request(PermissionType.read);
      if (status == PermissionStatus.granted) {
        final contacts = await FlutterContacts.getAll(
          properties: {ContactProperty.name, ContactProperty.phone},
        );
        if (mounted) setState(() { _contacts = contacts; _loadingContacts = false; });
      } else {
        if (mounted) setState(() => _loadingContacts = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingContacts = false);
    }
  }

  // ─── Add invitee ──────────────────────────────────────────────────────────
  void _addInvitee() {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    if (name.isEmpty) {
      _snack('Please enter a name', Colors.red);
      return;
    }
    if (phone.isEmpty) {
      _snack('Please enter a mobile number', Colors.red);
      return;
    }
    setState(() {
      final inv = _Invitee(name: name, phone: phone);
      // Default: invited to all events with type=all, 1M+1F
      for (final e in _allEvents) {
        inv.subEventAudience[e['event_id'] as String] = _SubEventAudience();
      }
      _invitees.add(inv);
      _nameCtrl.clear();
      _phoneCtrl.clear();
    });
  }

  void _pickContact() {
    if (_contacts.isEmpty) { _snack('No contacts found', null); return; }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Contact'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            itemCount: _contacts.length,
            itemBuilder: (_, i) {
              final c = _contacts[i];
              final name = c.displayName?.isNotEmpty == true ? c.displayName! : 'Unknown';
              final phone = c.phones.isNotEmpty ? c.phones.first.number : '';
              return ListTile(
                leading: CircleAvatar(child: Text(name[0].toUpperCase())),
                title: Text(name),
                subtitle: Text(phone.isEmpty ? 'No phone' : phone),
                onTap: phone.isEmpty ? null : () {
                  _nameCtrl.text = name;
                  _phoneCtrl.text = phone;
                  Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))],
      ),
    );
  }

  // ─── Computed totals ──────────────────────────────────────────────────────
  int _totalForEvent(String eventId) {
    return _invitees.where((inv) {
      final a = inv.subEventAudience[eventId];
      return a != null && a.invited;
    }).length;
  }

  Map<String, int> _audienceForEvent(String eventId) {
    int men = 0, ladies = 0, all = 0;
    for (final inv in _invitees) {
      final a = inv.subEventAudience[eventId];
      if (a == null || !a.invited) continue;
      if (a.type == 'men') {
        men += a.maleCount;
      } else if (a.type == 'ladies') {
        ladies += a.femaleCount;
      } else {
        men += a.maleCount;
        ladies += a.femaleCount;
        all++;
      }
    }
    return {'men': men, 'ladies': ladies, 'all': all};
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Invitations'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Invitees (${_invitees.length})'),
            Tab(text: 'Sub-Events (${_allEvents.length})'),
          ],
        ),
      ),
      body: _loadingSubEvents
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildInviteesTab(),
                _buildSubEventsTab(),
              ],
            ),
      bottomNavigationBar: _buildSendBar(),
    );
  }

  // ─── Tab 1: Invitees ──────────────────────────────────────────────────────
  Widget _buildInviteesTab() {
    return Column(
      children: [
        // Add form
        Container(
          color: Colors.grey.shade50,
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'Name *',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _phoneCtrl,
                      decoration: InputDecoration(
                        labelText: 'Mobile *',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addInvitee(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _loadingContacts ? null : _pickContact,
                      icon: const Icon(Icons.contacts, size: 16),
                      label: Text(_loadingContacts ? 'Loading...' : 'From Contacts'),
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _addInvitee,
                      icon: const Icon(Icons.person_add, size: 16),
                      label: const Text('Add Invitee'),
                      style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Invitees list
        Expanded(
          child: _invitees.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text('No invitees added yet',
                          style: TextStyle(color: Colors.grey.shade500)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _invitees.length,
                  itemBuilder: (_, i) => _buildInviteeCard(i),
                ),
        ),
      ],
    );
  }

  Widget _buildInviteeCard(int index) {
    final inv = _invitees[index];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: Text(inv.name[0].toUpperCase(),
              style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold)),
        ),
        title: Text(inv.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(inv.phone, style: const TextStyle(fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Quick summary badges
            ..._allEvents.map((e) {
              final a = inv.subEventAudience[e['event_id'] as String];
              if (a == null || !a.invited) return const SizedBox.shrink();
              return _miniTypeBadge(a.type);
            }),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
              onPressed: () => setState(() => _invitees.removeAt(index)),
            ),
          ],
        ),
        children: [
          // Per-sub-event audience config
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Configure per sub-event:',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                ..._allEvents.map((e) => _buildInviteeEventRow(inv, e)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInviteeEventRow(_Invitee inv, Map<String, dynamic> event) {
    final eventId = event['event_id'] as String;
    final audience = inv.subEventAudience[eventId] ??
        _SubEventAudience();
    inv.subEventAudience[eventId] = audience;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: audience.invited ? Colors.blue.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: audience.invited ? Colors.blue.shade200 : Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event name + invite toggle
          Row(
            children: [
              Expanded(
                child: Text(
                  event['title'] ?? 'Event',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: audience.invited ? Colors.blue.shade800 : Colors.grey,
                  ),
                ),
              ),
              Switch(
                value: audience.invited,
                onChanged: (v) => setState(() => audience.invited = v),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          if (audience.invited) ...[
            const SizedBox(height: 8),
            // Type selector
            Row(
              children: [
                _typeChip('All', 'all', Colors.grey, audience, eventId, inv),
                const SizedBox(width: 6),
                _typeChip('Gents', 'men', Colors.blue, audience, eventId, inv),
                const SizedBox(width: 6),
                _typeChip('Ladies', 'ladies', Colors.pink, audience, eventId, inv),
              ],
            ),
            const SizedBox(height: 8),
            // Count inputs — always show both for tracking
            Row(
              children: [
                Expanded(
                  child: _countField(
                    label: '👨 Gents',
                    value: audience.maleCount,
                    enabled: audience.type == 'men' || audience.type == 'all',
                    onChanged: (v) => setState(() => audience.maleCount = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _countField(
                    label: '👩 Ladies',
                    value: audience.femaleCount,
                    enabled: audience.type == 'ladies' || audience.type == 'all',
                    onChanged: (v) => setState(() => audience.femaleCount = v),
                  ),
                ),
                const SizedBox(width: 8),
                // Total
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      Text('Total',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                      Text('${audience.totalCount}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _typeChip(String label, String value, Color color,
      _SubEventAudience audience, String eventId, _Invitee inv) {
    final selected = audience.type == value;
    return GestureDetector(
      onTap: () => setState(() => audience.type = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected ? color : Colors.grey.shade300, width: 1.5),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? color : Colors.grey.shade600)),
      ),
    );
  }

  Widget _countField({
    required String label,
    required int value,
    required bool enabled,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: enabled ? Colors.white : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  color: enabled ? Colors.grey.shade700 : Colors.grey.shade400)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                onTap: enabled && value > 0
                    ? () => onChanged(value - 1)
                    : null,
                child: Icon(Icons.remove,
                    size: 16,
                    color: enabled && value > 0 ? Colors.blue : Colors.grey.shade300),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text('$value',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: enabled ? Colors.black87 : Colors.grey.shade400)),
              ),
              InkWell(
                onTap: enabled ? () => onChanged(value + 1) : null,
                child: Icon(Icons.add,
                    size: 16,
                    color: enabled ? Colors.blue : Colors.grey.shade300),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniTypeBadge(String type) {
    final map = {
      'men': ('G', Colors.blue),
      'ladies': ('L', Colors.pink),
      'all': ('A', Colors.grey),
    };
    final (label, color) = map[type] ?? ('A', Colors.grey);
    return Container(
      margin: const EdgeInsets.only(right: 2),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(label,
            style: TextStyle(
                fontSize: 10, fontWeight: FontWeight.bold, color: color)),
      ),
    );
  }

  // ─── Tab 2: Sub-events summary ────────────────────────────────────────────
  Widget _buildSubEventsTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'This shows the total invitees per sub-event. '
            'Invitees added to any sub-event are visible here and in the main event.',
            style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
          ),
        ),
        const SizedBox(height: 12),
        ..._allEvents.map((e) => _buildSubEventSummaryCard(e)),
      ],
    );
  }

  Widget _buildSubEventSummaryCard(Map<String, dynamic> event) {
    final eventId = event['event_id'] as String;
    final total = _totalForEvent(eventId);
    final audience = _audienceForEvent(eventId);
    final isMain = eventId == widget.eventId;

    // Invitees for this event
    final inviteesForEvent = _invitees.where((inv) {
      final a = inv.subEventAudience[eventId];
      return a != null && a.invited;
    }).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: isMain ? Colors.purple.shade50 : Colors.blue.shade50,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            isMain ? Icons.celebration : Icons.event,
            color: isMain ? Colors.purple : Colors.blue,
            size: 20,
          ),
        ),
        title: Text(
          event['title'] ?? 'Event',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: event['event_date'] != null
            ? Text(_formatDate(event['event_date']),
                style: const TextStyle(fontSize: 11))
            : isMain
                ? const Text('Main Event', style: TextStyle(fontSize: 11))
                : null,
        trailing: total == 0
            ? Text('No invitees',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if ((audience['men'] ?? 0) > 0)
                    _summaryBadge('${audience['men']}G', Colors.blue),
                  if ((audience['ladies'] ?? 0) > 0)
                    _summaryBadge('${audience['ladies']}L', Colors.pink),
                  Text(' $total total',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
        children: inviteesForEvent.isEmpty
            ? [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('No invitees for this event',
                      style: TextStyle(color: Colors.grey.shade500)),
                )
              ]
            : inviteesForEvent.map((inv) {
                final a = inv.subEventAudience[eventId]!;
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.grey.shade100,
                    child: Text(inv.name[0].toUpperCase(),
                        style: const TextStyle(fontSize: 12)),
                  ),
                  title: Text(inv.name,
                      style: const TextStyle(fontSize: 13)),
                  subtitle: Text(inv.phone,
                      style: const TextStyle(fontSize: 11)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (a.type == 'men' || a.type == 'all')
                        Text('${a.maleCount}G ',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold)),
                      if (a.type == 'ladies' || a.type == 'all')
                        Text('${a.femaleCount}L',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.pink,
                                fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }).toList(),
      ),
    );
  }

  Widget _summaryBadge(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.bold, color: color)),
    );
  }

  // ─── Send bar ─────────────────────────────────────────────────────────────
  Widget _buildSendBar() {
    final totalInvitations = _invitees.fold<int>(0, (sum, inv) {
      return sum +
          inv.subEventAudience.values.where((a) => a.invited).length;
    });

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Consumer<InvitationProvider>(
        builder: (_, provider, __) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (provider.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(provider.error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12)),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: provider.isLoading || totalInvitations == 0
                    ? null
                    : _submit,
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                child: provider.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(
                        totalInvitations == 0
                            ? 'Add invitees to send'
                            : 'Send $totalInvitations Invitation${totalInvitations == 1 ? '' : 's'}',
                        style: const TextStyle(fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Submit ───────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (_invitees.isEmpty) {
      _snack('Please add at least one invitee', Colors.red);
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<InvitationProvider>();

    int sent = 0;
    int total = 0;

    for (final inv in _invitees) {
      for (final entry in inv.subEventAudience.entries) {
        final eventId = entry.key;
        final audience = entry.value;
        if (!audience.invited) continue;
        total++;

        final ok = await provider.createInvitation(
          eventId: eventId,
          recipientName: inv.name,
          recipientEmail: '',
          recipientPhone: inv.phone,
          audienceType: audience.type,
          guestCount: audience.totalCount,
          templateId: _selectedTemplateId,
        );
        if (ok) sent++;
      }
    }

    if (!mounted) return;

    if (sent == total) {
      messenger.showSnackBar(SnackBar(
        content: Text('$sent invitation${sent == 1 ? '' : 's'} sent!'),
        backgroundColor: Colors.green,
      ));
      navigator.pop();
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text('Sent $sent of $total invitations'),
        backgroundColor: Colors.orange,
      ));
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────
  void _snack(String msg, Color? color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
    ));
  }

  String _formatDate(dynamic date) {
    if (date == null) return '';
    try {
      final dt = date is DateTime ? date : DateTime.parse(date.toString());
      return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}
