import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/event_provider.dart';
import 'invitation_card_selection_screen.dart';

// Quick-pick suggestions for sub-event titles
const _subEventSuggestions = [
  'Mehendi', 'Haldi', 'Sangeet', 'Reception',
  'Nikah', 'Pheras', 'Cocktail Party', 'Lunch', 'Dinner', 'Pooja',
];

class EventCreateScreen extends StatefulWidget {
  final Map<String, dynamic>? event;
  final String? parentEventId; // Set when creating a sub-event

  const EventCreateScreen({super.key, this.event, this.parentEventId});

  @override
  State<EventCreateScreen> createState() => _EventCreateScreenState();
}

class _EventCreateScreenState extends State<EventCreateScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  Map<String, dynamic>? _selectedCard;

  bool get _isSubEvent =>
      widget.parentEventId != null ||
      (widget.event != null && widget.event!['parent_event_id'] != null);

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      _titleController.text = widget.event!['title'] ?? '';
      _descriptionController.text = widget.event!['description'] ?? '';
      _locationController.text = widget.event!['location'] ?? '';
      if (widget.event!['event_date'] != null) {
        try {
          final dt = DateTime.parse(widget.event!['event_date']);
          _selectedDate = dt;
          _selectedTime = TimeOfDay.fromDateTime(dt);
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.event != null;
    final screenTitle = _isSubEvent
        ? (isEditing ? 'Edit Sub-Event' : 'Create Sub-Event')
        : (isEditing ? 'Edit Event' : 'Create Event');

    return Scaffold(
      appBar: AppBar(title: Text(screenTitle), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info banner for main events
            if (!_isSubEvent)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'A default sub-event is created automatically. '
                        'Set date & time on each sub-event.',
                        style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
                      ),
                    ),
                  ],
                ),
              ),

            // Title field
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: _isSubEvent ? 'Sub-Event Name *' : 'Event Name *',
                hintText: _isSubEvent ? 'e.g. Mehendi, Sangeet, Reception' : 'e.g. Sharma Wedding',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),

            // Quick-pick chips for sub-event names
            if (_isSubEvent) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _subEventSuggestions.map((s) => ActionChip(
                  label: Text(s, style: const TextStyle(fontSize: 12)),
                  onPressed: () => _titleController.text = s,
                  backgroundColor: Colors.grey.shade100,
                )).toList(),
              ),
            ],

            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _locationController,
              decoration: InputDecoration(
                labelText: 'Location (Optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),

            // Date & Time — only for sub-events
            if (_isSubEvent) ...[
              const Text(
                'Date & Time *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate ??
                              DateTime.now().add(const Duration(days: 1)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (date != null) setState(() => _selectedDate = date);
                      },
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(
                        _selectedDate == null
                            ? 'Select Date'
                            : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: _selectedTime ?? TimeOfDay.now(),
                        );
                        if (time != null) setState(() => _selectedTime = time);
                      },
                      icon: const Icon(Icons.access_time, size: 16),
                      label: Text(
                        _selectedTime == null
                            ? 'Select Time'
                            : _selectedTime!.format(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // Invitation Card Selection
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListTile(
                leading: Icon(
                  Icons.card_giftcard,
                  color: _selectedCard != null
                      ? Theme.of(context).primaryColor
                      : Colors.grey,
                ),
                title: Text(
                  _selectedCard != null
                      ? _selectedCard!['name']
                      : 'Choose Invitation Card (Optional)',
                  style: TextStyle(
                    color: _selectedCard != null ? Colors.black : Colors.grey.shade600,
                  ),
                ),
                subtitle: _selectedCard != null
                    ? Text(
                        _selectedCard!['is_premium'] == true
                            ? 'Premium — billed per invitee'
                            : 'Free',
                        style: TextStyle(
                          color: _selectedCard!['is_premium'] == true
                              ? Colors.amber.shade700
                              : Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
                trailing: _selectedCard != null
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => setState(() => _selectedCard = null),
                      )
                    : const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () async {
                  final card = await Navigator.push<Map<String, dynamic>>(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          InvitationCardSelectionScreen(onCardSelected: (c) {}),
                    ),
                  );
                  if (card != null && mounted) setState(() => _selectedCard = card);
                },
              ),
            ),
            const SizedBox(height: 32),

            // Submit button — only rebuilds on provider change
            Consumer<EventProvider>(
              builder: (context, eventProvider, _) => Column(
                children: [
                  if (eventProvider.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          eventProvider.error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: eventProvider.isLoading ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: eventProvider.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              isEditing
                                  ? (_isSubEvent ? 'Update Sub-Event' : 'Update Event')
                                  : (_isSubEvent ? 'Create Sub-Event' : 'Create Event'),
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isSubEvent && _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a date for this sub-event'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isSubEvent && _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a time for this sub-event'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    DateTime? eventDate;
    if (_selectedDate != null && _selectedTime != null) {
      eventDate = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final eventProvider = context.read<EventProvider>();

    bool success;
    if (widget.event == null) {
      success = await eventProvider.createEvent(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        location: _locationController.text.trim(),
        eventDate: eventDate,
        eventType: 'general',
        cardId: _selectedCard?['card_id'],
        parentEventId: widget.parentEventId,
      );
    } else {
      success = await eventProvider.updateEvent(
        eventId: widget.event!['event_id'],
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        location: _locationController.text.trim(),
        eventDate: eventDate,
        eventType: 'general',
        cardId: _selectedCard?['card_id'],
      );
    }

    if (!mounted) return;

    if (success) {
      messenger.showSnackBar(SnackBar(
        content: Text(
          widget.event == null ? 'Created successfully!' : 'Updated successfully!',
        ),
        backgroundColor: Colors.green,
      ));
      navigator.pop();
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(eventProvider.error ?? 'Failed to save'),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'Retry',
          textColor: Colors.white,
          onPressed: _submitForm,
        ),
      ));
    }
  }
}
