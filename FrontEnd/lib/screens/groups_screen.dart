import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:provider/provider.dart';
import '../providers/group_provider.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GroupProvider>().fetchGroups();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invitee Groups'),
        elevation: 0,
        backgroundColor: Colors.blue.shade600,
      ),
      body: Consumer<GroupProvider>(
        builder: (_, provider, __) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.groups.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.group_outlined, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  const Text('No groups yet',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Create groups like Family, Friends, Office',
                      style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateGroupDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Create Group'),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => provider.fetchGroups(),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: provider.groups.length,
              itemBuilder: (_, i) => _buildGroupCard(context, provider.groups[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateGroupDialog(context),
        icon: const Icon(Icons.group_add),
        label: const Text('New Group'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, Map<String, dynamic> group) {
    final members = List<Map<String, dynamic>>.from(group['members'] ?? []);
    final maleCount = members.where((m) => m['gender'] == 'male').length;
    final femaleCount = members.where((m) => m['gender'] == 'female').length;
    final allCount = members.where((m) => m['gender'] == 'all').length;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: Icon(Icons.group, color: Colors.blue.shade600),
        ),
        title: Text(group['name'] ?? '',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Row(
          children: [
            Text('${members.length} members  ',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            if (maleCount > 0)
              _badge('${maleCount}M', Colors.blue),
            if (femaleCount > 0)
              _badge('${femaleCount}F', Colors.pink),
            if (allCount > 0)
              _badge('${allCount}A', Colors.grey),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'add') {
              _showAddMemberDialog(context, group['group_id']);
            } else if (value == 'delete') {
              _confirmDeleteGroup(context, group['group_id'], group['name']);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'add',
              child: Text('Add Member'),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete Group', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
        children: [
          if (members.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('No members yet. Add some!',
                  style: TextStyle(color: Colors.grey.shade500)),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              itemBuilder: (_, i) {
                final m = members[i];
                return ListTile(
                  dense: true,
                  leading: _genderAvatar(m['gender'] ?? 'all'),
                  title: Text(m['name'] ?? '',
                      style: const TextStyle(fontSize: 13)),
                  subtitle: Text(m['phone'] ?? '',
                      style: const TextStyle(fontSize: 11)),
                  trailing: IconButton(
                    icon: const Icon(Icons.remove_circle_outline,
                        color: Colors.red, size: 18),
                    onPressed: () => context
                        .read<GroupProvider>()
                        .removeMember(group['group_id'], m['member_id']),
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: OutlinedButton.icon(
              onPressed: () =>
                  _showAddMemberDialog(context, group['group_id']),
              icon: const Icon(Icons.person_add, size: 16),
              label: const Text('Add Member'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }

  Widget _genderAvatar(String gender) {
    final map = {
      'male': (Icons.man, Colors.blue),
      'female': (Icons.woman, Colors.pink),
      'all': (Icons.people, Colors.grey),
    };
    final (icon, color) = map[gender] ?? (Icons.people, Colors.grey);
    return CircleAvatar(
      radius: 14,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Icon(icon, size: 16, color: color),
    );
  }

  void _showCreateGroupDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Group Name *',
                hintText: 'e.g. Family, Friends, Office',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              autofocus: true,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              await context.read<GroupProvider>().createGroup(
                    name: nameCtrl.text.trim(),
                    description: descCtrl.text.trim().isEmpty
                        ? null
                        : descCtrl.text.trim(),
                  );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddMemberDialog(BuildContext context, String groupId) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String gender = 'all';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Member'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pick from contacts
              OutlinedButton.icon(
                onPressed: () async {
                  final status = await FlutterContacts.permissions
                      .request(PermissionType.read);
                  if (status == PermissionStatus.granted) {
                    final contacts = await FlutterContacts.getAll(
                        properties: {ContactProperty.name, ContactProperty.phone});
                    if (!ctx.mounted) return;
                    showDialog(
                      context: ctx,
                      builder: (_) => AlertDialog(
                        title: const Text('Select Contact'),
                        content: SizedBox(
                          width: double.maxFinite,
                          child: ListView.builder(
                            itemCount: contacts.length,
                            itemBuilder: (_, i) {
                              final c = contacts[i];
                              final name = c.displayName ?? 'Unknown';
                              final phone = c.phones.isNotEmpty
                                  ? c.phones.first.number
                                  : '';
                              return ListTile(
                                title: Text(name),
                                subtitle: Text(phone),
                                onTap: phone.isEmpty
                                    ? null
                                    : () {
                                        nameCtrl.text = name;
                                        phoneCtrl.text = phone;
                                        Navigator.pop(ctx);
                                      },
                              );
                            },
                          ),
                        ),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'))
                        ],
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.contacts, size: 16),
                label: const Text('From Contacts'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Name *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: InputDecoration(
                  labelText: 'Mobile *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Gender: ',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(width: 8),
                  _genderChip('All', 'all', gender, (v) => setDialogState(() => gender = v)),
                  const SizedBox(width: 6),
                  _genderChip('Male', 'male', gender, (v) => setDialogState(() => gender = v)),
                  const SizedBox(width: 6),
                  _genderChip('Female', 'female', gender, (v) => setDialogState(() => gender = v)),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await context.read<GroupProvider>().addMember(
                      groupId,
                      name: nameCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                      gender: gender,
                    );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _genderChip(String label, String value, String selected, ValueChanged<String> onTap) {
    final isSelected = selected == value;
    final color = value == 'male' ? Colors.blue : value == 'female' ? Colors.pink : Colors.grey;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? color : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : Colors.grey.shade600)),
      ),
    );
  }

  void _confirmDeleteGroup(BuildContext context, String groupId, String name) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text('Delete "$name" and all its members?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<GroupProvider>().deleteGroup(groupId);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
