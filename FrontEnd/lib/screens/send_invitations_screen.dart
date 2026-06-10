import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:provider/provider.dart';
import '../providers/group_provider.dart';
import '../providers/invitation_provider.dart';
import '../providers/event_provider.dart';
import '../services/share_service.dart';

// ─── Data model ───────────────────────────────────────────────────────────────
class _Invitee {
  String name;
  String phone;
  // subEventId -> {gents: int, ladies: int, type: 'all'|'gents'|'ladies'}
  Map<String, Map<String, dynamic>> subEventConfig;

  _Invitee({required this.name, required this.phone})
      : subEventConfig = {};
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class SendInvitationsScreen extends StatefulWidget {
  final String eventId;
  final String eventTitle;
  final String? hostName;

  const SendInvitationsScreen({
    super.key,
    required this.eventId,
    required this.eventTitle,
    this.hostName,
  });

  @override
  State<SendInvitationsScreen> createState() => _SendInvitationsScreenState();
}

class _SendInvitationsScreenState extends State<SendInvitationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  // Sub-events
  List<Map<String, dynamic>> _subEvents = [];
  bool _loadingSubEvents = false;

  // Invitees
  final List<_Invitee> _invitees = [];

  // Add form
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  // Contacts
  List<Contact> _contacts = [];
  bool _loadingContacts = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubEvents();
      context.read<GroupProvider>().fetchGroups();
    });
    _loadContacts();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  // ─── Loading ────────────────────────────────────────────────────────────────
  Future<void> _loadSubEvents() async {
    setState(() => _loadingSubEvents = true);
    final subs = await context.read<EventProvider>().getSubEvents(widget.eventId);
    if (mounted) {
      setState(() {
        _subEvents = subs;
        _loadingSubEvents = false;
        // Init default config for existing invitees
        for (final inv in _invitees) {
          _initInviteeConfig(inv);
        }
      });
    }
  }

  Future<void> _loadContacts() async {
    setState(() => _loadingContacts = true);
    try {
      final status = await FlutterContacts.permissions.request(PermissionType.read);
      if (status == PermissionStatus.granted) {
        final contacts = await FlutterContacts.getAll(
            properties: {ContactProperty.name, ContactProperty.phone});
        if (mounted) setState(() { _contacts = contacts; _loadingContacts = false; });
      } else {
        if (mounted) setState(() => _loadingContacts = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingContacts = false);
    }
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> get _allSubEvents => [
        {'event_id': widget.eventId, 'title': widget.eventTitle, 'event_date': null},
        ..._subEvents,
      ];

  void _initInviteeConfig(_Invitee inv) {
    for (final e in _allSubEvents) {
      final id = e['event_id'] as String;
      inv.subEventConfig[id] ??= {'invited': true, 'type': 'all', 'gents': 1, 'ladies': 1};
    }
  }

  void _addInvitee({String? name, String? phone}) {
    final n = (name ?? _nameCtrl.text).trim();
    final p = (phone ?? _phoneCtrl.text).trim();
    if (n.isEmpty) { _snack('Please enter a name', Colors.red); return; }
    if (p.isEmpty) { _snack('Please enter a mobile number', Colors.red); return; }
    setState(() {
      final inv = _Invitee(name: n, phone: p);
      _initInviteeConfig(inv);
      _invitees.add(inv);
      _nameCtrl.clear();
      _phoneCtrl.clear();
    });
  }

  void _importFromGroup(Map<String, dynamic> group) {
    final members = List<Map<String, dynamic>>.from(group['members'] ?? []);
    int added = 0;
    setState(() {
      for (final m in members) {
        final phone = m['phone'] as String? ?? '';
        if (phone.isEmpty) continue;
        // Skip duplicates
        if (_invitees.any((i) => i.phone == phone)) continue;
        final inv = _Invitee(name: m['name'] ?? '', phone: phone);
        _initInviteeConfig(inv);
        _invitees.add(inv);
        added++;
      }
    });
    _snack('Imported $added members from ${group['name']}', Colors.green);
  }

  int get _totalInvitations {
    int total = 0;
    for (final inv in _invitees) {
      for (final cfg in inv.subEventConfig.values) {
        if (cfg['invited'] == true) total++;
      }
    }
    return total;
  }

  // ─── Build ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Invitations'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: [
            Tab(text: 'Invitees (${_invitees.length})'),
            const Tab(text: 'Preview'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [_buildInviteesTab(), _buildPreviewTab()],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ─── Tab 1: Invitees ──────────────────────────────────────────────────────────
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
                      label: const Text('Contacts'),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _showImportFromGroup,
                      icon: const Icon(Icons.group, size: 16),
                      label: const Text('From Group'),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _addInvitee(),
                      icon: const Icon(Icons.person_add, size: 16),
                      label: const Text('Add'),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // List
        Expanded(
          child: _invitees.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text('No invitees yet',
                          style: TextStyle(color: Colors.grey.shade500)),
                      const SizedBox(height: 8),
                      Text('Add manually, from contacts, or import a group',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                          textAlign: TextAlign.center),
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
    final invitedCount = inv.subEventConfig.values.where((c) => c['invited'] == true).length;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: Text(inv.name[0].toUpperCase(),
              style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold)),
        ),
        title: Text(inv.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text('${inv.phone}  •  $invitedCount event${invitedCount == 1 ? '' : 's'}',
            style: const TextStyle(fontSize: 11)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // WhatsApp quick send
            IconButton(
              icon: const Icon(Icons.send, size: 18, color: Colors.green),
              tooltip: 'Send via WhatsApp',
              onPressed: () => _quickSendWhatsApp(inv),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 18, color: Colors.red),
              onPressed: () => setState(() => _invitees.removeAt(index)),
            ),
          ],
        ),
        children: [
          if (_loadingSubEvents)
            const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                children: _allSubEvents.map((e) {
                  final eventId = e['event_id'] as String;
                  final cfg = inv.subEventConfig[eventId] ??
                      {'invited': true, 'type': 'all', 'gents': 1, 'ladies': 1};
                  inv.subEventConfig[eventId] = cfg;
                  return _buildSubEventRow(inv, eventId, e['title'] ?? '', cfg);
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubEventRow(_Invitee inv, String eventId, String title, Map<String, dynamic> cfg) {
    final invited = cfg['invited'] as bool? ?? true;
    final type = cfg['type'] as String? ?? 'all';
    final gents = cfg['gents'] as int? ?? 1;
    final ladies = cfg['ladies'] as int? ?? 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: invited ? Colors.blue.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: invited ? Colors.blue.shade200 : Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: invited ? Colors.blue.shade800 : Colors.grey)),
              ),
              Switch(
                value: invited,
                onChanged: (v) => setState(() => cfg['invited'] = v),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          if (invited) ...[
            const SizedBox(height: 8),
            // Type selector
            Row(
              children: [
                _typeBtn('All', 'all', type, cfg),
                const SizedBox(width: 6),
                _typeBtn('Gents', 'gents', type, cfg),
                const SizedBox(width: 6),
                _typeBtn('Ladies', 'ladies', type, cfg),
              ],
            ),
            const SizedBox(height: 8),
            // Count row
            Row(
              children: [
                if (type == 'all' || type == 'gents')
                  Expanded(
                    child: _countRow(
                      label: '👨 Gents',
                      value: gents,
                      onDec: gents > 0 ? () => setState(() => cfg['gents'] = gents - 1) : null,
                      onInc: () => setState(() => cfg['gents'] = gents + 1),
                    ),
                  ),
                if (type == 'all') const SizedBox(width: 8),
                if (type == 'all' || type == 'ladies')
                  Expanded(
                    child: _countRow(
                      label: '👩 Ladies',
                      value: ladies,
                      onDec: ladies > 0 ? () => setState(() => cfg['ladies'] = ladies - 1) : null,
                      onInc: () => setState(() => cfg['ladies'] = ladies + 1),
                    ),
                  ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      Text('Total', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                      Text(
                        '${type == 'gents' ? gents : type == 'ladies' ? ladies : gents + ladies}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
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

  Widget _typeBtn(String label, String value, String current, Map<String, dynamic> cfg) {
    final sel = current == value;
    final color = value == 'gents' ? Colors.blue : value == 'ladies' ? Colors.pink : Colors.grey;
    return GestureDetector(
      onTap: () => setState(() => cfg['type'] = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: sel ? color.withValues(alpha: 0.15) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? color : Colors.grey.shade300, width: 1.5),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: sel ? color : Colors.grey.shade600)),
      ),
    );
  }

  Widget _countRow({required String label, required int value, VoidCallback? onDec, required VoidCallback onInc}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                onTap: onDec,
                child: Icon(Icons.remove, size: 16, color: onDec != null ? Colors.blue : Colors.grey.shade300),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('$value', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ),
              InkWell(
                onTap: onInc,
                child: const Icon(Icons.add, size: 16, color: Colors.blue),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Tab 2: Preview ───────────────────────────────────────────────────────────
  Widget _buildPreviewTab() {
    if (_invitees.isEmpty) {
      return const Center(child: Text('Add invitees to see preview'));
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Summary per sub-event
        ..._allSubEvents.map((e) {
          final eventId = e['event_id'] as String;
          final title = e['title'] as String? ?? '';
          final inviteesForEvent = _invitees.where((inv) {
            final cfg = inv.subEventConfig[eventId];
            return cfg != null && cfg['invited'] == true;
          }).toList();
          if (inviteesForEvent.isEmpty) return const SizedBox.shrink();

          int totalGents = 0, totalLadies = 0;
          for (final inv in inviteesForEvent) {
            final cfg = inv.subEventConfig[eventId]!;
            final type = cfg['type'] as String? ?? 'all';
            if (type == 'all' || type == 'gents') totalGents += (cfg['gents'] as int? ?? 1);
            if (type == 'all' || type == 'ladies') totalLadies += (cfg['ladies'] as int? ?? 1);
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ExpansionTile(
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Row(
                children: [
                  Text('${inviteesForEvent.length} invitees  '),
                  if (totalGents > 0) _badge('${totalGents}G', Colors.blue),
                  if (totalLadies > 0) _badge('${totalLadies}L', Colors.pink),
                  _badge('${totalGents + totalLadies} total', Colors.grey),
                ],
              ),
              children: inviteesForEvent.map((inv) {
                final cfg = inv.subEventConfig[eventId]!;
                final type = cfg['type'] as String? ?? 'all';
                final g = cfg['gents'] as int? ?? 1;
                final l = cfg['ladies'] as int? ?? 1;
                return ListTile(
                  dense: true,
                  title: Text(inv.name, style: const TextStyle(fontSize: 13)),
                  subtitle: Text(inv.phone, style: const TextStyle(fontSize: 11)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (type == 'all' || type == 'gents')
                        _badge('${g}G', Colors.blue),
                      if (type == 'all' || type == 'ladies')
                        _badge('${l}L', Colors.pink),
                      const SizedBox(width: 8),
                      // WhatsApp
                      IconButton(
                        icon: const Icon(Icons.send, size: 18, color: Colors.green),
                        onPressed: () => _sendOneWhatsApp(inv, e),
                      ),
                      // SMS
                      IconButton(
                        icon: const Icon(Icons.sms, size: 18, color: Colors.blue),
                        onPressed: () => _sendOneSMS(inv, e),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          );
        }),
      ],
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }

  // ─── Bottom bar ───────────────────────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Consumer<InvitationProvider>(
        builder: (_, provider, __) => Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _totalInvitations == 0 ? null : _sendAllWhatsApp,
                icon: const Icon(Icons.send, color: Colors.green),
                label: const Text('WhatsApp All'),
                style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Colors.green)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: provider.isLoading || _totalInvitations == 0 ? null : _saveToApp,
                icon: provider.isLoading
                    ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: Text('Save ($_totalInvitations)'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Actions ──────────────────────────────────────────────────────────────────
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
              final name = c.displayName ?? 'Unknown';
              final phone = c.phones.isNotEmpty ? c.phones.first.number : '';
              return ListTile(
                leading: CircleAvatar(child: Text(name[0].toUpperCase())),
                title: Text(name),
                subtitle: Text(phone.isEmpty ? 'No phone' : phone),
                onTap: phone.isEmpty ? null : () {
                  Navigator.pop(ctx);
                  _addInvitee(name: name, phone: phone);
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))],
      ),
    );
  }

  void _showImportFromGroup() {
    final groups = context.read<GroupProvider>().groups;
    if (groups.isEmpty) {
      _snack('No groups found. Create groups first.', Colors.orange);
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import from Group'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: groups.length,
            itemBuilder: (_, i) {
              final g = groups[i];
              final count = (g['members'] as List?)?.length ?? 0;
              return ListTile(
                leading: const Icon(Icons.group),
                title: Text(g['name'] ?? ''),
                subtitle: Text('$count members'),
                onTap: () {
                  Navigator.pop(ctx);
                  _importFromGroup(g);
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))],
      ),
    );
  }

  Future<void> _quickSendWhatsApp(_Invitee inv) async {
    final msg = ShareService.buildInvitationMessage(
      eventTitle: widget.eventTitle,
      subEventTitle: widget.eventTitle,
      date: null,
      location: null,
      hostName: widget.hostName ?? 'Host',
    );
    final sent = await ShareService.sendWhatsApp(phone: inv.phone, message: msg);
    if (!sent && mounted) _snack('WhatsApp not available', Colors.orange);
  }

  Future<void> _sendOneWhatsApp(_Invitee inv, Map<String, dynamic> event) async {
    final date = event['event_date'];
    final msg = ShareService.buildInvitationMessage(
      eventTitle: widget.eventTitle,
      subEventTitle: event['title'] ?? widget.eventTitle,
      date: date != null ? _formatDate(date) : null,
      location: null,
      hostName: widget.hostName ?? 'Host',
    );
    await ShareService.sendWhatsApp(phone: inv.phone, message: msg);
  }

  Future<void> _sendOneSMS(_Invitee inv, Map<String, dynamic> event) async {
    final date = event['event_date'];
    final msg = ShareService.buildInvitationMessage(
      eventTitle: widget.eventTitle,
      subEventTitle: event['title'] ?? widget.eventTitle,
      date: date != null ? _formatDate(date) : null,
      location: null,
      hostName: widget.hostName ?? 'Host',
    );
    await ShareService.sendSMS(phone: inv.phone, message: msg);
  }

  Future<void> _sendAllWhatsApp() async {
    int sent = 0;
    for (final inv in _invitees) {
      for (final entry in inv.subEventConfig.entries) {
        if (entry.value['invited'] != true) continue;
        final event = _allSubEvents.firstWhere(
          (e) => e['event_id'] == entry.key,
          orElse: () => {'event_id': entry.key, 'title': widget.eventTitle},
        );
        await _sendOneWhatsApp(inv, event);
        sent++;
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
    if (mounted) _snack('Opened WhatsApp for $sent invitations', Colors.green);
  }

  Future<void> _saveToApp() async {
    final provider = context.read<InvitationProvider>();
    int saved = 0;
    for (final inv in _invitees) {
      for (final entry in inv.subEventConfig.entries) {
        final cfg = entry.value;
        if (cfg['invited'] != true) continue;
        final type = cfg['type'] as String? ?? 'all';
        final gents = cfg['gents'] as int? ?? 1;
        final ladies = cfg['ladies'] as int? ?? 1;
        final total = type == 'gents' ? gents : type == 'ladies' ? ladies : gents + ladies;
        final ok = await provider.createInvitation(
          eventId: entry.key,
          recipientName: inv.name,
          recipientEmail: '',
          recipientPhone: inv.phone,
          audienceType: type == 'gents' ? 'men' : type == 'ladies' ? 'ladies' : 'all',
          guestCount: total,
          templateId: null,
        );
        if (ok) saved++;
      }
    }
    if (!mounted) return;
    _snack('Saved $saved invitations', Colors.green);
    if (saved > 0) Navigator.pop(context);
  }

  void _snack(String msg, Color? color) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: color));
  }

  String _formatDate(dynamic date) {
    try {
      final dt = date is DateTime ? date : DateTime.parse(date.toString());
      return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) { return ''; }
  }
}
