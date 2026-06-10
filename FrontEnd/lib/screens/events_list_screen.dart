import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/event_provider.dart';
import 'event_detail_screen.dart';
import 'event_create_screen.dart';

class EventsListScreen extends StatefulWidget {
  final String? selectedEventId;

  const EventsListScreen({super.key, this.selectedEventId});

  @override
  State<EventsListScreen> createState() => _EventsListScreenState();
}

class _EventsListScreenState extends State<EventsListScreen> {
  String _filterType = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EventProvider>().fetchEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Events'),
        elevation: 0,
        backgroundColor: Colors.blue.shade600,
      ),
      body: Consumer<EventProvider>(
        builder: (context, eventProvider, _) {
          if (eventProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // Only show main events (no parent) in the list
          final allEvents = eventProvider.events;
          final mainEvents = allEvents
              .where((e) => e['parent_event_id'] == null)
              .toList();
          final subEvents = allEvents
              .where((e) => e['parent_event_id'] != null)
              .toList();

          final filteredMain = _filterEvents(mainEvents, subEvents);

          if (filteredMain.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () => eventProvider.fetchEvents(),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      _buildFilterChip('All', 'all'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Upcoming', 'upcoming'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Past', 'past'),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: filteredMain.length,
                    itemBuilder: (context, index) {
                      final event = filteredMain[index];
                      final children = subEvents
                          .where((s) => s['parent_event_id'] == event['event_id'])
                          .toList();
                      return _buildEventCard(event, children);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final eventProvider = context.read<EventProvider>();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const EventCreateScreen()),
          ).then((_) {
            if (mounted) eventProvider.fetchEvents();
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('New Event'),
        backgroundColor: Colors.blue.shade600,
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filterType == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _filterType = value),
      backgroundColor: Colors.grey.shade200,
      selectedColor: Colors.blue.shade600,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildEventCard(
    Map<String, dynamic> event,
    List<Map<String, dynamic>> subEvents,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          final eventProvider = context.read<EventProvider>();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EventDetailScreen(eventId: event['event_id']),
            ),
          ).then((_) {
            if (mounted) eventProvider.fetchEvents();
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main event header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.celebration, color: Colors.blue.shade600, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event['title'] ?? 'Untitled',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if ((event['location'] ?? '').isNotEmpty)
                          Row(
                            children: [
                              Icon(Icons.location_on, size: 12, color: Colors.grey.shade500),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  event['location'],
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                ],
              ),

              // Sub-events list
              if (subEvents.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: subEvents.asMap().entries.map((entry) {
                      final i = entry.key;
                      final sub = entry.value;
                      final isLast = i == subEvents.length - 1;
                      final subDate = sub['event_date'] != null
                          ? DateTime.tryParse(sub['event_date'])
                          : null;
                      final isUpcoming = subDate != null &&
                          subDate.isAfter(DateTime.now());

                      return Column(
                        children: [
                          InkWell(
                            onTap: () {
                              final eventProvider = context.read<EventProvider>();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      EventDetailScreen(eventId: sub['event_id']),
                                ),
                              ).then((_) {
                                if (mounted) eventProvider.fetchEvents();
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  // Timeline dot
                                  Column(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: isUpcoming
                                              ? Colors.green.shade400
                                              : Colors.grey.shade400,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sub['title'] ?? 'Sub-Event',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (subDate != null)
                                          Text(
                                            _formatDate(sub['event_date']),
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: isUpcoming
                                                  ? Colors.green.shade700
                                                  : Colors.grey.shade600,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (subDate != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isUpcoming
                                            ? Colors.green.shade50
                                            : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        isUpcoming ? 'Upcoming' : 'Past',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: isUpcoming
                                              ? Colors.green.shade700
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (!isLast)
                            Divider(
                              height: 1,
                              indent: 30,
                              color: Colors.grey.shade200,
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                Text(
                  'No sub-events yet',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text('No events found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(_getEmptyMessage(),
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const EventCreateScreen()),
            ),            icon: const Icon(Icons.add),
            label: const Text('Create Event'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  String _getEmptyMessage() {
    switch (_filterType) {
      case 'upcoming':
        return 'No upcoming events';
      case 'past':
        return 'No past events';
      default:
        return 'Create your first event to get started';
    }
  }

  /// Filter main events based on their sub-events' dates
  List<Map<String, dynamic>> _filterEvents(
    List<Map<String, dynamic>> mainEvents,
    List<Map<String, dynamic>> subEvents,
  ) {
    if (_filterType == 'all') return mainEvents;

    final now = DateTime.now();
    return mainEvents.where((main) {
      // Check if any sub-event matches the filter
      final children = subEvents
          .where((s) => s['parent_event_id'] == main['event_id'])
          .toList();

      if (children.isEmpty) {
        // Main event with no sub-events — check its own date if present
        final d = DateTime.tryParse(main['event_date'] ?? '');
        if (d == null) return _filterType == 'all';
        return _filterType == 'upcoming' ? d.isAfter(now) : d.isBefore(now);
      }

      // Has sub-events — check if any sub-event matches
      return children.any((sub) {
        final d = DateTime.tryParse(sub['event_date'] ?? '');
        if (d == null) return false;
        return _filterType == 'upcoming' ? d.isAfter(now) : d.isBefore(now);
      });
    }).toList();
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = date.difference(now).inDays;
      if (diff == 0) return 'Today';
      if (diff == 1) return 'Tomorrow';
      if (diff < 0) return 'Past';
      return '${date.day}/${date.month}/${date.year}  ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}
