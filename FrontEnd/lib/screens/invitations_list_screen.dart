import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/invitation_provider.dart';
import '../providers/rsvp_provider.dart';
import '../services/api_service.dart';
import 'invitation_create_enhanced_screen.dart';

class InvitationsListScreen extends StatefulWidget {
  final String? eventId;

  const InvitationsListScreen({super.key, this.eventId});

  @override
  State<InvitationsListScreen> createState() => _InvitationsListScreenState();
}

class _InvitationsListScreenState extends State<InvitationsListScreen> {
  String _filterStatus = 'all'; // all, sent, opened, pending
  final Set<String> _selectedInvitations = {};
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.eventId != null) {
        context.read<InvitationProvider>().fetchInvitations(widget.eventId!);
        context.read<RSVPProvider>().fetchRSVPs(widget.eventId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSelectionMode 
            ? '${_selectedInvitations.length} selected' 
            : 'Invitations'),
        elevation: 0,
        backgroundColor: Colors.blue.shade600,
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteSelectedInvitations,
              tooltip: 'Delete selected',
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isSelectionMode = false;
                  _selectedInvitations.clear();
                });
              },
              tooltip: 'Cancel',
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.checklist),
              onPressed: () {
                setState(() {
                  _isSelectionMode = true;
                });
              },
              tooltip: 'Select multiple',
            ),
          ],
        ],
      ),
      body: Consumer2<InvitationProvider, RSVPProvider>(
        builder: (context, invitationProvider, rsvpProvider, _) {
          if (invitationProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final filteredInvitations = _filterInvitations(
            invitationProvider.invitations,
          );

          if (filteredInvitations.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              if (widget.eventId != null) {
                await invitationProvider.fetchInvitations(widget.eventId!);
                await rsvpProvider.fetchRSVPs(widget.eventId!);
              }
            },
            child: Column(
              children: [
                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      _buildStatusChip('All', 'all'),
                      const SizedBox(width: 8),
                      _buildStatusChip('Sent', 'sent'),
                      const SizedBox(width: 8),
                      _buildStatusChip('Opened', 'opened'),
                      const SizedBox(width: 8),
                      _buildStatusChip('Pending', 'pending'),
                    ],
                  ),
                ),
                // Invitations list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: filteredInvitations.length,
                    itemBuilder: (context, index) {
                      final invitation = filteredInvitations[index];
                      final invitationId = invitation['invitation_id'];
                      final isSelected = _selectedInvitations.contains(invitationId);
                      
                      // Get RSVP status for this invitation
                      final rsvp = rsvpProvider.rsvps.firstWhere(
                        (r) => r['invitation_id'] == invitationId,
                        orElse: () => <String, dynamic>{},
                      );
                      
                      return _buildInvitationCard(
                        invitation, 
                        rsvp,
                        isSelected,
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: !_isSelectionMode && widget.eventId != null
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => InvitationCreateEnhancedScreen(eventTitle: widget.eventId ?? "",
                      eventId: widget.eventId!,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Send'),
              backgroundColor: Colors.blue.shade600,
            )
          : null,
    );
  }

  Widget _buildStatusChip(String label, String value) {
    final isSelected = _filterStatus == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterStatus = value;
        });
      },
      backgroundColor: Colors.grey.shade200,
      selectedColor: Colors.blue.shade600,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildInvitationCard(
    Map<String, dynamic> invitation,
    Map<String, dynamic> rsvp,
    bool isSelected,
  ) {
    final status = invitation['status'] ?? 'pending';
    final statusColor = _getStatusColor(status);
    final statusLabel = _getStatusLabel(status);
    final invitationId = invitation['invitation_id'];

    final recipientName = invitation['recipient_name']?.toString().isNotEmpty == true
        ? invitation['recipient_name']
        : null;
    final recipientPhone = invitation['recipient_phone']?.toString().isNotEmpty == true
        ? invitation['recipient_phone']
        : null;
    final recipientEmail = invitation['recipient_email']?.toString().isNotEmpty == true
        ? invitation['recipient_email']
        : null;
    final displayName = recipientName ?? recipientPhone ?? recipientEmail ?? 'Unknown';
    final displaySub = recipientName != null ? (recipientPhone ?? recipientEmail ?? '') : (recipientEmail ?? '');

    final audienceType = invitation['audience_type'] ?? 'all';
    final guestCount = invitation['guest_count'] ?? 1;

    final rsvpStatus = rsvp.isNotEmpty ? (rsvp['response'] ?? 'no_response') : 'no_response';
    final rsvpColor = _getRSVPColor(rsvpStatus);
    final rsvpLabel = _getRSVPLabel(rsvpStatus);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: isSelected ? 4 : 1,
      color: isSelected ? Colors.blue.shade50 : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _isSelectionMode ? () => _toggleSelection(invitationId) : null,
        onLongPress: !_isSelectionMode ? () {
          setState(() {
            _isSelectionMode = true;
            _selectedInvitations.add(invitationId);
          });
        } : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (_isSelectionMode)
                    Checkbox(
                      value: isSelected,
                      onChanged: (_) => _toggleSelection(invitationId),
                    ),
                  // Avatar
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.blue.shade50,
                    child: Text(
                      displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                      style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        if (displaySub.isNotEmpty)
                          Text(displaySub,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        // Audience + guest count
                        Row(
                          children: [
                            _audienceBadge(audienceType),
                            const SizedBox(width: 4),
                            Text('$guestCount guest${guestCount == 1 ? '' : 's'}',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Status badges
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _statusBadge(statusLabel, statusColor),
                      const SizedBox(height: 4),
                      _statusBadge(rsvpLabel, rsvpColor),
                    ],
                  ),
                ],
              ),
              if (!_isSelectionMode) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    // Mark as Sent
                    if (status == 'pending')
                      _actionBtn('Mark Sent', Icons.send, Colors.blue, () async {
                        await _markStatus(invitationId, 'sent');
                      }),
                    // Mark as Opened
                    if (status == 'sent')
                      _actionBtn('Mark Opened', Icons.mark_email_read, Colors.green, () async {
                        await _markStatus(invitationId, 'opened');
                      }),
                    const Spacer(),
                    // Resend
                    _actionBtn('Resend', Icons.refresh, Colors.orange, () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final provider = context.read<InvitationProvider>();
                      await provider.resendInvitation(invitationId);
                      if (mounted) {
                        messenger.showSnackBar(
                        const SnackBar(content: Text('Invitation resent')));
                      }
                    }),
                    const SizedBox(width: 4),
                    // Delete
                    _actionBtn('Delete', Icons.delete_outline, Colors.red,
                        () => _deleteInvitation(invitationId)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _audienceBadge(String type) {
    final map = {'men': ('Gents', Colors.blue), 'ladies': ('Ladies', Colors.pink),
                 'children': ('Children', Colors.orange), 'all': ('All', Colors.grey)};
    final (label, color) = map[type] ?? ('All', Colors.grey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 14, color: color),
      label: Text(label, style: TextStyle(fontSize: 11, color: color)),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Future<void> _markStatus(String invitationId, String newStatus) async {
    // Capture context-dependent objects before the async gap
    final provider = context.read<InvitationProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final eventId = widget.eventId;

    final result = await ApiService.updateInvitationStatus(invitationId, newStatus);
    if (result['success'] && mounted) {
      if (eventId != null) {
        await provider.fetchInvitations(eventId);
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Marked as $newStatus'), backgroundColor: Colors.green));
    }
  }

  void _toggleSelection(String invitationId) {
    setState(() {
      if (_selectedInvitations.contains(invitationId)) {
        _selectedInvitations.remove(invitationId);
        if (_selectedInvitations.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedInvitations.add(invitationId);
      }
    });
  }

  Future<void> _deleteInvitation(String invitationId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Invitation'),
        content: const Text('Are you sure you want to delete this invitation?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await context.read<InvitationProvider>().deleteInvitation(invitationId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Invitation deleted' : 'Failed to delete invitation'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteSelectedInvitations() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Invitations'),
        content: Text('Are you sure you want to delete ${_selectedInvitations.length} invitation(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await context.read<InvitationProvider>()
          .deleteMultipleInvitations(_selectedInvitations.toList());
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success 
                ? '${_selectedInvitations.length} invitation(s) deleted' 
                : 'Failed to delete some invitations'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
        setState(() {
          _isSelectionMode = false;
          _selectedInvitations.clear();
        });
      }
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.mail,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          const Text(
            'No invitations',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            _getEmptyMessage(),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          if (widget.eventId != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => InvitationCreateEnhancedScreen(eventTitle: widget.eventId ?? "",
                      eventId: widget.eventId!,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Send Invitation'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getEmptyMessage() {
    switch (_filterStatus) {
      case 'sent':
        return 'No sent invitations';
      case 'opened':
        return 'No opened invitations';
      case 'pending':
        return 'No pending invitations';
      default:
        return 'Send your first invitation to get started';
    }
  }

  List<Map<String, dynamic>> _filterInvitations(
    List<Map<String, dynamic>> invitations,
  ) {
    if (_filterStatus == 'all') {
      return invitations;
    }
    return invitations.where((i) => i['status'] == _filterStatus).toList();
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'sent':
        return 'Sent';
      case 'opened':
        return 'Opened';
      case 'pending':
        return 'Pending';
      default:
        return 'Unknown';
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'sent':
        return Colors.blue;
      case 'opened':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _getRSVPLabel(String status) {
    switch (status) {
      case 'accepted':
        return 'Accepted';
      case 'declined':
        return 'Declined';
      case 'maybe':
        return 'Maybe';
      case 'no_response':
        return 'No RSVP';
      default:
        return 'No RSVP';
    }
  }

  Color _getRSVPColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'declined':
        return Colors.red;
      case 'maybe':
        return Colors.orange;
      case 'no_response':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}

