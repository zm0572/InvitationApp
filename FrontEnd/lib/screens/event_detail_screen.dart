import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/event_provider.dart';
import '../providers/invitation_provider.dart';
import '../providers/rsvp_provider.dart';
import 'event_create_screen.dart';
import 'invitations_list_screen.dart';
import 'send_invitations_screen.dart';
import 'rsvps_list_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final String eventId;

  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  List<Map<String, dynamic>> _subEvents = [];
  bool _loadingSubEvents = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EventProvider>().getEvent(widget.eventId);
      context.read<InvitationProvider>().fetchInvitations(widget.eventId);
      context.read<RSVPProvider>().getRSVPSummary(widget.eventId);
      _loadSubEvents();
    });
  }

  Future<void> _loadSubEvents() async {
    if (!mounted) return;
    setState(() => _loadingSubEvents = true);
    final subEvents = await context.read<EventProvider>().getSubEvents(widget.eventId);
    if (!mounted) return;
    setState(() {
      _subEvents = subEvents;
      _loadingSubEvents = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Details'),
        elevation: 0,
        actions: [
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Text('Edit'),
                onTap: () {
                  final event = context.read<EventProvider>().selectedEvent;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EventCreateScreen(event: event),
                    ),
                  );
                },
              ),
              PopupMenuItem(
                child: const Text('Delete'),
                onTap: () => _showDeleteDialog(context),
              ),
            ],
          ),
        ],
      ),
      body: Consumer3<EventProvider, InvitationProvider, RSVPProvider>(
        builder: (context, eventProvider, invitationProvider, rsvpProvider, _) {
          if (eventProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final event = eventProvider.selectedEvent;
          if (event == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  const Text(
                    'Event not found',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This event may have been deleted.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event['title'] ?? 'Untitled',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                _buildInfoCard('Location', event['location'] ?? 'No location'),
                const SizedBox(height: 12),
                _buildInfoCard('Description', event['description'] ?? 'No description'),
                const SizedBox(height: 24),
                // Sub-Events Section
                _buildSubEventsSection(context, event),
                const SizedBox(height: 24),
                const Text(
                  'Statistics',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatTile(
                        'Invitations',
                        invitationProvider.invitations.length.toString(),
                        Icons.mail,
                        Colors.blue,
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => InvitationsListScreen(eventId: widget.eventId),
                        )).then((_) => setState(() {})),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatTile(
                        'Accepted',
                        (rsvpProvider.rsvpSummary?['accepted'] ?? 0).toString(),
                        Icons.check_circle,
                        Colors.green,
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => RSVPsListScreen(eventId: widget.eventId),
                        )),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatTile(
                        'Declined',
                        (rsvpProvider.rsvpSummary?['declined'] ?? 0).toString(),
                        Icons.cancel,
                        Colors.red,
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => RSVPsListScreen(eventId: widget.eventId),
                        )),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatTile(
                        'Pending',
                        (rsvpProvider.rsvpSummary?['pending'] ?? 0).toString(),
                        Icons.hourglass_empty,
                        Colors.orange,
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => RSVPsListScreen(eventId: widget.eventId),
                        )),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SendInvitationsScreen(
                            eventId: widget.eventId,
                            eventTitle: event['title'] ?? 'Event',
                            hostName: context.read<EventProvider>().selectedEvent?['host_name'],
                          ),
                        ),
                      ).then((_) => setState(() {}));
                    },
                    icon: const Icon(Icons.send),
                    label: const Text('Send Invitations'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.green,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => InvitationsListScreen(
                            eventId: widget.eventId,
                          ),
                        ),
                      );
                    },
                    child: const Text('Manage Invitations'),
                  ),
                ),                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RSVPsListScreen(
                            eventId: widget.eventId,
                          ),
                        ),
                      );
                    },
                    child: const Text('View RSVPs'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              if (onTap != null)
                Icon(Icons.arrow_forward_ios, size: 10, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'No date';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  Widget _buildSubEventsSection(BuildContext context, Map<String, dynamic> event) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Sub-Events',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EventCreateScreen(
                      parentEventId: widget.eventId,
                    ),
                  ),
                ).then((_) => _loadSubEvents());
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Sub-Event'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loadingSubEvents)
          const Center(child: CircularProgressIndicator())
        else if (_subEvents.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: const Center(
              child: Text(
                'No sub-events yet. Tap "Add Sub-Event" to organize your event.',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _subEvents.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final subEvent = _subEvents[index];
              return Card(
                elevation: 2,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    child: Icon(
                      Icons.event,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    subEvent['title'] ?? 'Untitled',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _formatDate(subEvent['event_date']?.toString()),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EventDetailScreen(
                          eventId: subEvent['event_id'],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text('Are you sure you want to delete this event?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (!mounted) return;
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              final eventProvider = context.read<EventProvider>();
              final success = await eventProvider.deleteEvent(widget.eventId);
              if (!mounted) return;
              if (success) {
                navigator.pop(); // close dialog
                navigator.pop(); // go back to events list
              } else {
                navigator.pop(); // close dialog
                final error = eventProvider.error ?? 'Failed to delete event';
                messenger.showSnackBar(
                  SnackBar(content: Text(error), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
