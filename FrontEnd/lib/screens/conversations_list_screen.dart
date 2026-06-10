import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/invitation_provider.dart';
import 'chat_screen.dart';

class ConversationsListScreen extends StatefulWidget {
  final String? eventId;

  const ConversationsListScreen({super.key, this.eventId});

  @override
  State<ConversationsListScreen> createState() => _ConversationsListScreenState();
}

class _ConversationsListScreenState extends State<ConversationsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.eventId != null) {
        context.read<InvitationProvider>().fetchInvitations(widget.eventId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversations'),
        elevation: 0,
      ),
      body: Consumer<InvitationProvider>(
        builder: (context, invitationProvider, _) {
          if (invitationProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (invitationProvider.invitations.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No conversations yet'),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              if (widget.eventId != null) {
                await invitationProvider.fetchInvitations(widget.eventId!);
              }
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: invitationProvider.invitations.length,
              itemBuilder: (context, index) {
                final invitation = invitationProvider.invitations[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        (invitation['recipient_email'] ?? 'U')[0].toUpperCase(),
                      ),
                    ),
                    title: Text(invitation['recipient_email'] ?? 'Unknown'),
                    subtitle: Text(
                      _getStatusLabel(invitation['status']),
                      style: TextStyle(
                        color: _getStatusColor(invitation['status']),
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            invitationId: invitation['invitation_id'],
                            recipientName: invitation['recipient_email'] ?? 'Guest',
                            recipientId: invitation['recipient_id'],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _getStatusLabel(String? status) {
    switch (status) {
      case 'sent':
        return 'Sent';
      case 'opened':
        return 'Opened';
      case 'pending':
        return 'Pending';
      case 'accepted':
        return 'Accepted';
      case 'declined':
        return 'Declined';
      default:
        return 'Unknown';
    }
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'sent':
        return Colors.blue;
      case 'opened':
        return Colors.green;
      case 'accepted':
        return Colors.green;
      case 'declined':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
