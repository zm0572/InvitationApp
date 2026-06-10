import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/rsvp_provider.dart';

class RSVPRespondScreen extends StatefulWidget {
  final String invitationId;
  final Map<String, dynamic>? rsvp;

  const RSVPRespondScreen({
    super.key,
    required this.invitationId,
    this.rsvp,
  });

  @override
  State<RSVPRespondScreen> createState() => _RSVPRespondScreenState();
}

class _RSVPRespondScreenState extends State<RSVPRespondScreen> {
  late String _selectedResponse;
  late int _guestCount;
  late TextEditingController _dietaryController;
  late TextEditingController _requestsController;

  @override
  void initState() {
    super.initState();
    _selectedResponse = widget.rsvp?['response'] ?? 'pending';
    _guestCount = widget.rsvp?['guest_count'] ?? 1;
    _dietaryController = TextEditingController(
      text: widget.rsvp?['dietary_restrictions'] ?? '',
    );
    _requestsController = TextEditingController(
      text: widget.rsvp?['special_requests'] ?? '',
    );
  }

  @override
  void dispose() {
    _dietaryController.dispose();
    _requestsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RSVP'),
        elevation: 0,
      ),
      body: Consumer<RSVPProvider>(
        builder: (context, rsvpProvider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Response',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildResponseOption('Accepted', 'accepted', Colors.green),
                const SizedBox(height: 12),
                _buildResponseOption('Declined', 'declined', Colors.red),
                const SizedBox(height: 12),
                _buildResponseOption('Maybe', 'maybe', Colors.orange),
                const SizedBox(height: 24),
                const Text(
                  'Number of Guests',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton(
                      onPressed: _guestCount > 1 ? () => setState(() => _guestCount--) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          _guestCount.toString(),
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _guestCount++),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _dietaryController,
                  decoration: InputDecoration(
                    labelText: 'Dietary Restrictions',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _requestsController,
                  decoration: InputDecoration(
                    labelText: 'Special Requests',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 32),
                if (rsvpProvider.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        rsvpProvider.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: rsvpProvider.isLoading ? null : _submitRSVP,
                    child: rsvpProvider.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.rsvp == null ? 'Submit RSVP' : 'Update RSVP'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildResponseOption(String label, String value, Color color) {
    final isSelected = _selectedResponse == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedResponse = value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: isSelected ? color.withValues(alpha: 0.1) : null,
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSelected ? color : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitRSVP() async {
    final rsvpProvider = context.read<RSVPProvider>();
    bool success;

    if (widget.rsvp == null) {
      success = await rsvpProvider.submitRSVP(
        invitationId: widget.invitationId,
        response: _selectedResponse,
        guestCount: _guestCount,
        dietaryRestrictions: _dietaryController.text.isEmpty ? null : _dietaryController.text,
        specialRequests: _requestsController.text.isEmpty ? null : _requestsController.text,
      );
    } else {
      success = await rsvpProvider.updateRSVP(
        invitationId: widget.invitationId,
        response: _selectedResponse,
        guestCount: _guestCount,
        dietaryRestrictions: _dietaryController.text.isEmpty ? null : _dietaryController.text,
        specialRequests: _requestsController.text.isEmpty ? null : _requestsController.text,
      );
    }

    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop();
    }
  }
}
