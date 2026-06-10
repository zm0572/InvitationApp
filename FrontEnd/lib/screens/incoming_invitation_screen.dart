import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/rsvp_provider.dart';

class IncomingInvitationScreen extends StatefulWidget {
  final String invitationId;
  final Map<String, dynamic> invitation;

  const IncomingInvitationScreen({
    super.key,
    required this.invitationId,
    required this.invitation,
  });

  @override
  State<IncomingInvitationScreen> createState() =>
      _IncomingInvitationScreenState();
}

class _IncomingInvitationScreenState extends State<IncomingInvitationScreen> {
  String _selectedResponse = 'accepted';
  int _guestCount = 1;
  final _dietaryController = TextEditingController();
  final _requestsController = TextEditingController();
  bool _hasResponded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkExistingRSVP());
  }

  @override
  void dispose() {
    _dietaryController.dispose();
    _requestsController.dispose();
    super.dispose();
  }

  Future<void> _checkExistingRSVP() async {
    final rsvpProvider = context.read<RSVPProvider>();
    await rsvpProvider.getRSVP(widget.invitationId);
    
    if (rsvpProvider.selectedRSVP != null) {
      setState(() {
        _hasResponded = true;
        _selectedResponse = rsvpProvider.selectedRSVP!['response'];
        _guestCount = rsvpProvider.selectedRSVP!['guest_count'] ?? 1;
        _dietaryController.text = rsvpProvider.selectedRSVP!['dietary_restrictions'] ?? '';
        _requestsController.text = rsvpProvider.selectedRSVP!['special_requests'] ?? '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.invitation['event'] ?? {};
    final card = widget.invitation['card'] ?? {};
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App bar with card design
          _buildSliverAppBar(event, card),
          
          // Content
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Event details card
                _buildEventDetailsCard(event),
                
                // RSVP form
                _buildRSVPForm(),
                
                const SizedBox(height: 80),
              ],
            ),
          ),
        ],
      ),
      // Floating action button for RSVP
      floatingActionButton: _buildRSVPButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildSliverAppBar(Map<String, dynamic> event, Map<String, dynamic> card) {
    final backgroundColor = _parseColor(card['background_color'] ?? '#FFFFFF');
    final textColor = _parseColor(card['text_color'] ?? '#333333');
    
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: backgroundColor,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'You\'re Invited!',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                backgroundColor,
                backgroundColor.withValues(alpha: 0.8),
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.celebration,
                  size: 80,
                  color: textColor.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 16),
                Text(
                  event['title'] ?? 'Special Event',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEventDetailsCard(Map<String, dynamic> event) {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Event Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Event type
            if (event['event_type'] != null)
              _buildDetailRow(
                Icons.category,
                'Type',
                event['event_type'],
              ),
            
            // Date and time
            if (event['event_date'] != null)
              _buildDetailRow(
                Icons.calendar_today,
                'Date & Time',
                _formatDateTime(event['event_date']),
              ),
            
            // Location
            if (event['location'] != null)
              _buildDetailRow(
                Icons.location_on,
                'Location',
                event['location'],
              ),
            
            // Description
            if (event['description'] != null && event['description'].toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.description, size: 20, color: Colors.blue),
                        SizedBox(width: 12),
                        Text(
                          'Description',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 32),
                      child: Text(
                        event['description'],
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            
            // Host info
            if (event['host'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _buildDetailRow(
                  Icons.person,
                  'Hosted by',
                  event['host']['name'] ?? 'Unknown',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRSVPForm() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Your Response',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_hasResponded) ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Responded',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            
            // Response options
            _buildResponseOption('Accepted', 'accepted', Colors.green, Icons.check_circle),
            const SizedBox(height: 12),
            _buildResponseOption('Declined', 'declined', Colors.red, Icons.cancel),
            const SizedBox(height: 12),
            _buildResponseOption('Maybe', 'maybe', Colors.orange, Icons.help),
            
            const SizedBox(height: 24),
            
            // Guest count
            const Text(
              'Number of Guests',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  onPressed: _guestCount > 1
                      ? () => setState(() => _guestCount--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                  color: Colors.blue,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _guestCount.toString(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _guestCount++),
                  icon: const Icon(Icons.add_circle_outline),
                  color: Colors.blue,
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Dietary restrictions
            TextField(
              controller: _dietaryController,
              decoration: InputDecoration(
                labelText: 'Dietary Restrictions (Optional)',
                hintText: 'e.g., Vegetarian, Gluten-free',
                prefixIcon: const Icon(Icons.restaurant),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 2,
            ),
            
            const SizedBox(height: 16),
            
            // Special requests
            TextField(
              controller: _requestsController,
              decoration: InputDecoration(
                labelText: 'Special Requests (Optional)',
                hintText: 'Any special requirements or notes',
                prefixIcon: const Icon(Icons.note),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponseOption(String label, String value, Color color, IconData icon) {
    final isSelected = _selectedResponse == value;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedResponse = value),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.grey.shade100,
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSelected ? color : Colors.grey,
            ),
            const SizedBox(width: 12),
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRSVPButton() {
    return Consumer<RSVPProvider>(
      builder: (context, rsvpProvider, _) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ElevatedButton(
            onPressed: rsvpProvider.isLoading ? null : _submitRSVP,
            style: ElevatedButton.styleFrom(
              backgroundColor: _getResponseColor(_selectedResponse),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 4,
            ),
            child: rsvpProvider.isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _hasResponded ? 'Update RSVP' : 'Submit RSVP',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        );
      },
    );
  }

  Color _getResponseColor(String response) {
    switch (response) {
      case 'accepted':
        return Colors.green;
      case 'declined':
        return Colors.red;
      case 'maybe':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  Color _parseColor(String colorString) {
    try {
      return Color(int.parse(colorString.substring(1), radix: 16) + 0xFF000000);
    } catch (e) {
      return Colors.white;
    }
  }

  String _formatDateTime(String? dateStr) {
    if (dateStr == null) return 'TBA';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('EEEE, MMMM d, y \'at\' h:mm a').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  Future<void> _submitRSVP() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final rsvpProvider = context.read<RSVPProvider>();

    bool success;
    if (_hasResponded) {
      success = await rsvpProvider.updateRSVP(
        invitationId: widget.invitationId,
        response: _selectedResponse,
        guestCount: _guestCount,
        dietaryRestrictions: _dietaryController.text.isEmpty ? null : _dietaryController.text,
        specialRequests: _requestsController.text.isEmpty ? null : _requestsController.text,
      );
    } else {
      success = await rsvpProvider.submitRSVP(
        invitationId: widget.invitationId,
        response: _selectedResponse,
        guestCount: _guestCount,
        dietaryRestrictions: _dietaryController.text.isEmpty ? null : _dietaryController.text,
        specialRequests: _requestsController.text.isEmpty ? null : _requestsController.text,
      );
    }

    if (!mounted) return;

    if (success) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_hasResponded ? 'RSVP updated successfully!' : 'RSVP submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      navigator.pop();
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(rsvpProvider.error ?? 'Failed to submit RSVP'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
