import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reminder_provider.dart';
import '../widgets/toggle_chips.dart';

class ReminderCreateScreen extends StatefulWidget {
  final String eventId;
  final Map<String, dynamic>? reminder;

  const ReminderCreateScreen({
    super.key,
    required this.eventId,
    this.reminder,
  });

  @override
  State<ReminderCreateScreen> createState() => _ReminderCreateScreenState();
}

class _ReminderCreateScreenState extends State<ReminderCreateScreen> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _reminderType = 'email';

  @override
  void initState() {
    super.initState();
    if (widget.reminder != null) {
      final reminderTime = DateTime.parse(widget.reminder!['reminder_time']);
      _selectedDate = reminderTime;
      _selectedTime = TimeOfDay.fromDateTime(reminderTime);
      _reminderType = widget.reminder!['reminder_type'] ?? 'email';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reminder == null ? 'Schedule Reminder' : 'Edit Reminder'),
        elevation: 0,
      ),
      body: Consumer<ReminderProvider>(
        builder: (context, reminderProvider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reminder Type',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ToggleChips<String>(
                  items: const [
                    ToggleChipItem(value: 'email', label: 'Email'),
                    ToggleChipItem(value: 'sms', label: 'SMS'),
                    ToggleChipItem(value: 'push', label: 'Push'),
                  ],
                  selected: _reminderType,
                  onChanged: (v) => setState(() => _reminderType = v),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Reminder Date & Time',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ListTile(
                  title: Text(
                    _selectedDate == null
                        ? 'Select Date'
                        : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate ?? DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() => _selectedDate = date);
                    }
                  },
                ),
                const SizedBox(height: 12),
                ListTile(
                  title: Text(
                    _selectedTime == null
                        ? 'Select Time'
                        : _selectedTime!.format(context),
                  ),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: _selectedTime ?? TimeOfDay.now(),
                    );
                    if (time != null) {
                      setState(() => _selectedTime = time);
                    }
                  },
                ),
                const SizedBox(height: 32),
                if (reminderProvider.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        reminderProvider.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: reminderProvider.isLoading ? null : _submitForm,
                    child: reminderProvider.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.reminder == null ? 'Schedule' : 'Update'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date and time')),
      );
      return;
    }

    final reminderTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final navigator = Navigator.of(context);
    final reminderProvider = context.read<ReminderProvider>();
    bool success;

    if (widget.reminder == null) {
      success = await reminderProvider.scheduleReminder(
        eventId: widget.eventId,
        reminderTime: reminderTime,
        reminderType: _reminderType,
      );
    } else {
      success = await reminderProvider.updateReminder(
        reminderId: widget.reminder!['reminder_id'],
        reminderTime: reminderTime,
        reminderType: _reminderType,
      );
    }

    if (!mounted) return;
    if (success) {
      navigator.pop();
    }
  }
}
