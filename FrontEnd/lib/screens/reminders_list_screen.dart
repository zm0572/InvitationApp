import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reminder_provider.dart';
import 'reminder_create_screen.dart';

class RemindersListScreen extends StatefulWidget {
  final String? eventId;

  const RemindersListScreen({super.key, this.eventId});

  @override
  State<RemindersListScreen> createState() => _RemindersListScreenState();
}

class _RemindersListScreenState extends State<RemindersListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.eventId != null) {
        context.read<ReminderProvider>().fetchReminders(widget.eventId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        elevation: 0,
      ),
      body: Consumer<ReminderProvider>(
        builder: (context, reminderProvider, _) {
          if (reminderProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (reminderProvider.reminders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.notifications, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No reminders set'),
                  const SizedBox(height: 24),
                  if (widget.eventId != null)
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ReminderCreateScreen(
                              eventId: widget.eventId!,
                            ),
                          ),
                        );
                      },
                      child: const Text('Schedule Reminder'),
                    ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              if (widget.eventId != null) {
                await reminderProvider.fetchReminders(widget.eventId!);
              }
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: reminderProvider.reminders.length,
              itemBuilder: (context, index) {
                final reminder = reminderProvider.reminders[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    title: Text(_getReminderTypeLabel(reminder['reminder_type'])),
                    subtitle: Text(_formatDateTime(reminder['reminder_time'])),
                    trailing: PopupMenuButton(
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          child: const Text('Edit'),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ReminderCreateScreen(
                                  eventId: widget.eventId!,
                                  reminder: reminder,
                                ),
                              ),
                            );
                          },
                        ),
                        PopupMenuItem(
                          child: const Text('Cancel'),
                          onTap: () async {
                            await reminderProvider.cancelReminder(
                              reminder['reminder_id'],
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
        },
      ),
      floatingActionButton: widget.eventId != null
          ? FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ReminderCreateScreen(
                      eventId: widget.eventId!,
                    ),
                  ),
                );
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  String _getReminderTypeLabel(String? type) {
    switch (type) {
      case 'email':
        return 'Email Reminder';
      case 'sms':
        return 'SMS Reminder';
      case 'push':
        return 'Push Notification';
      default:
        return 'Reminder';
    }
  }

  String _formatDateTime(String? dateStr) {
    if (dateStr == null) return 'No date';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid date';
    }
  }
}
