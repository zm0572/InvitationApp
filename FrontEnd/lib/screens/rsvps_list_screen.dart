import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/rsvp_provider.dart';
import 'rsvp_respond_screen.dart';

class RSVPsListScreen extends StatefulWidget {
  final String? eventId;

  const RSVPsListScreen({super.key, this.eventId});

  @override
  State<RSVPsListScreen> createState() => _RSVPsListScreenState();
}

class _RSVPsListScreenState extends State<RSVPsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.eventId != null) {
        context.read<RSVPProvider>().fetchRSVPs(widget.eventId!);
        context.read<RSVPProvider>().getRSVPSummary(widget.eventId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RSVPs'),
        elevation: 0,
      ),
      body: Consumer<RSVPProvider>(
        builder: (context, rsvpProvider, _) {
          if (rsvpProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: () async {
              if (widget.eventId != null) {
                await rsvpProvider.fetchRSVPs(widget.eventId!);
                await rsvpProvider.getRSVPSummary(widget.eventId!);
              }
            },
            child: SingleChildScrollView(
              child: Column(
                children: [
                  if (rsvpProvider.rsvpSummary != null) ...[
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              'Accepted',
                              (rsvpProvider.rsvpSummary?['accepted'] ?? 0).toString(),
                              Colors.green,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSummaryCard(
                              'Declined',
                              (rsvpProvider.rsvpSummary?['declined'] ?? 0).toString(),
                              Colors.red,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSummaryCard(
                              'Pending',
                              (rsvpProvider.rsvpSummary?['pending'] ?? 0).toString(),
                              Colors.orange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (rsvpProvider.rsvps.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(Icons.check_circle, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text('No RSVPs yet'),
                        ],
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(8),
                      itemCount: rsvpProvider.rsvps.length,
                      itemBuilder: (context, index) {
                        final rsvp = rsvpProvider.rsvps[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: ListTile(
                            title: Text(rsvp['invitation_id'] ?? 'Unknown'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  'Response: ${_getResponseLabel(rsvp['response'])}',
                                  style: TextStyle(
                                    color: _getResponseColor(rsvp['response']),
                                  ),
                                ),
                                Text(
                                  'Guests: ${rsvp['guest_count'] ?? 1}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.arrow_forward),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RSVPRespondScreen(
                                    invitationId: rsvp['invitation_id'],
                                    rsvp: rsvp,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  String _getResponseLabel(String? response) {
    switch (response) {
      case 'accepted':
        return 'Accepted';
      case 'declined':
        return 'Declined';
      case 'maybe':
        return 'Maybe';
      default:
        return 'Unknown';
    }
  }

  Color _getResponseColor(String? response) {
    switch (response) {
      case 'accepted':
        return Colors.green;
      case 'declined':
        return Colors.red;
      case 'maybe':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
