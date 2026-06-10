import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  // ── Server host — update this when switching networks ──────────────────────
  // ngrok tunnel (current):
  static const String _ngrokUrl = 'https://unpaid-stipulate-dumpling.ngrok-free.dev';
  // Home WiFi:    192.168.1.34
  // Office WiFi:  (run 'ipconfig' to find your IP when at office)
  // Emulator:     10.0.2.2

  static String get baseUrl => '$_ngrokUrl/api/v1';

  // Cached SharedPreferences instance — avoids re-initializing on every API call
  static SharedPreferences? _prefs;
  static Future<SharedPreferences> get _sharedPrefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // HTTP client with timeout — recreated if connection fails
  static http.Client _client = http.Client();

  static void _resetClient() {
    try { _client.close(); } catch (_) {}
    _client = http.Client();
  }

  // Token storage
  static Future<void> _saveTokens(String accessToken, String refreshToken) async {
    final prefs = await _sharedPrefs;
    await prefs.setString('access_token', accessToken);
    await prefs.setString('refresh_token', refreshToken);
  }

  static Future<void> _clearTokens() async {
    final prefs = await _sharedPrefs;
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }

  static Future<String?> getAccessToken() async {
    final prefs = await _sharedPrefs;
    return prefs.getString('access_token');
  }

  static Future<String?> _getRefreshToken() async {
    final prefs = await _sharedPrefs;
    return prefs.getString('refresh_token');
  }

  static Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null;
  }

  // Login with email and password
  static Future<Map<String, dynamic>> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _saveTokens(data['access_token'], data['refresh_token']);
        return {'success': true, 'user': data['user']};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['detail'] ?? 'Login failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Request OTP
  static Future<Map<String, dynamic>> requestOTP({
    required String phone,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/request-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data['message']};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['detail'] ?? 'Failed to request OTP'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Login with OTP
  static Future<Map<String, dynamic>> loginWithOTP({
    required String phone,
    required String otp,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/login-with-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phone,
          'otp': otp,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _saveTokens(data['access_token'], data['refresh_token']);
        return {'success': true, 'user': data['user']};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['detail'] ?? 'OTP verification failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Register user
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        await _saveTokens(data['access_token'], data['refresh_token']);
        return {'success': true, 'user': data['user']};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'error': error['detail'] ?? 'Registration failed'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Refresh token
  static Future<bool> refreshToken() async {
    try {
      final refreshToken = await _getRefreshToken();
      if (refreshToken == null) return false;

      final response = await _client.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', data['access_token']);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Makes an authenticated request. If 401 received, refreshes token and retries once.
  static Future<http.Response> _authRequest(
    Future<http.Response> Function(String token) requestFn,
  ) async {
    var token = await getAccessToken() ?? '';
    var response = await requestFn(token);

    if (response.statusCode == 401) {
      // Token expired — try to refresh
      final refreshed = await refreshToken();
      if (refreshed) {
        token = await getAccessToken() ?? '';
        response = await requestFn(token); // Retry with new token
      }
    }
    return response;
  }

  // Get user profile
  static Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/auth/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'user': data};
      } else if (response.statusCode == 401) {
        // Token expired, try to refresh
        if (await refreshToken()) {
          return getUserProfile(); // Retry with new token
        }
        return {'success': false, 'error': 'Unauthorized'};
      }
      return {'success': false, 'error': 'Failed to fetch profile'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Logout
  static Future<void> logout() async {
    try {
      final token = await getAccessToken();
      if (token != null) {
        await _client.post(
          Uri.parse('$baseUrl/auth/logout'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );
      }
    } catch (e) {
      // Ignore errors during logout
    }
    await _clearTokens();
  }

  // Event endpoints
  static Future<Map<String, dynamic>> createEvent({
    required String title,
    required String description,
    required String location,
    DateTime? eventDate,
    required String eventType,
    String? cardId,
    String? parentEventId,
  }) async {
    try {
      final body = <String, dynamic>{
        'title': title,
        'description': description,
        'location': location,
        'event_type': eventType,
      };

      if (eventDate != null) {
        body['event_date'] = eventDate.toIso8601String();
      }
      if (cardId != null && cardId.isNotEmpty) {
        body['card_id'] = cardId;
      }
      if (parentEventId != null && parentEventId.isNotEmpty) {
        body['parent_event_id'] = parentEventId;
      }

      if (kDebugMode) {
        debugPrint('Creating event: $baseUrl/events');
        debugPrint('Body: ${body.toString()}');
      }

      http.Response response;
      try {
        response = await _authRequest(
          (token) => _client.post(
            Uri.parse('$baseUrl/events'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          ).timeout(const Duration(seconds: 15)),
        );
      } catch (connErr) {
        // Connection closed — reset client and retry once
        if (kDebugMode) debugPrint('Connection error, retrying: $connErr');
        _resetClient();
        response = await _authRequest(
          (token) => _client.post(
            Uri.parse('$baseUrl/events'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          ).timeout(const Duration(seconds: 15)),
        );
      }

      if (kDebugMode) {
        debugPrint('Response ${response.statusCode}: ${response.body}');
      }

      if (response.statusCode == 201) {
        return {'success': true, 'event': jsonDecode(response.body)};
      }
      try {
        final err = jsonDecode(response.body);
        return {'success': false, 'error': err['detail'] ?? 'Failed to create event'};
      } catch (_) {
        return {'success': false, 'error': 'Failed to create event (${response.statusCode})'};
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error creating event: $e');
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> listEvents() async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/events'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'events': data};
      }
      return {'success': false, 'error': 'Failed to fetch events'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getEvent(String eventId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/events/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'event': data};
      }
      return {'success': false, 'error': 'Failed to fetch event'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateEvent({
    required String eventId,
    required String title,
    required String description,
    required String location,
    DateTime? eventDate,
    required String eventType,
    String? cardId,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final body = <String, dynamic>{
        'title': title,
        'description': description,
        'location': location,
        'event_type': eventType,
      };

      if (eventDate != null) {
        body['event_date'] = eventDate.toIso8601String();
      }
      if (cardId != null) {
        body['card_id'] = cardId;
      }

      final response = await _client.put(
        Uri.parse('$baseUrl/events/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'event': jsonDecode(response.body)};
      }
      return {'success': false, 'error': 'Failed to update event'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteEvent(String eventId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.delete(
        Uri.parse('$baseUrl/events/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      // 204 = success (no content), 200 = success with body
      if (response.statusCode == 204 || response.statusCode == 200) {
        return {'success': true};
      }
      // Parse error message from response body
      try {
        final errorData = jsonDecode(response.body);
        return {'success': false, 'error': errorData['detail'] ?? 'Failed to delete event'};
      } catch (_) {
        return {'success': false, 'error': 'Failed to delete event (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSubEvents(String eventId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/events/$eventId/sub-events'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'sub_events': data};
      }
      return {'success': false, 'error': 'Failed to fetch sub-events'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Invitation endpoints
  static Future<Map<String, dynamic>> createInvitation({
    required String eventId,
    String? recipientName,
    required String recipientEmail,
    required String? recipientPhone,
    String? audienceType,
    int guestCount = 1,
    String? cardId,
    required String? templateId,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/invitations'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'event_id': eventId,
          if (recipientName != null && recipientName.isNotEmpty) 'recipient_name': recipientName,
          'recipient_email': recipientEmail,
          'recipient_phone': recipientPhone,
          'audience_type': audienceType ?? 'all',
          'guest_count': guestCount,
          if (cardId != null && cardId.isNotEmpty) 'card_id': cardId,
          'template_id': templateId,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {'success': true, 'invitation': data};
      }
      try {
        final err = jsonDecode(response.body);
        return {'success': false, 'error': err['detail'] ?? 'Failed to create invitation'};
      } catch (_) {
        return {'success': false, 'error': 'Failed to create invitation (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<void> updateUserName({required String name}) async {
    try {
      final token = await getAccessToken();
      if (token == null) return;
      await _client.put(
        Uri.parse('$baseUrl/auth/profile/name?name=${Uri.encodeComponent(name)}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> updateCurrency(String currency) async {    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};
      final response = await _client.put(
        Uri.parse('$baseUrl/auth/profile/currency?currency=$currency'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'user': jsonDecode(response.body)};
      }
      return {'success': false, 'error': 'Failed to update currency'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> bulkSendInvitations({
    required String eventId,
    required List<String> emails,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/invitations/bulk-send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'event_id': eventId,
          'emails': emails,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'result': data};
      }
      return {'success': false, 'error': 'Failed to send invitations'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> listInvitations(String eventId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/invitations/event/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'invitations': data};
      }
      return {'success': false, 'error': 'Failed to fetch invitations'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getInvitation(String invitationId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/invitations/$invitationId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'invitation': data};
      }
      return {'success': false, 'error': 'Failed to fetch invitation'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> resendInvitation(String invitationId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/invitations/$invitationId/resend'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'invitation': data};
      }
      return {'success': false, 'error': 'Failed to resend invitation'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateInvitationStatus(
      String invitationId, String newStatus) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};
      final response = await _client.patch(
        Uri.parse('$baseUrl/invitations/$invitationId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': newStatus}),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'invitation': jsonDecode(response.body)};
      }
      return {'success': false, 'error': 'Failed to update status'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteInvitation(String invitationId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.delete(
        Uri.parse('$baseUrl/invitations/$invitationId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'error': 'Failed to delete invitation'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // RSVP endpoints
  static Future<Map<String, dynamic>> submitRSVP({
    required String invitationId,
    required String response,
    required int guestCount,
    required String? dietaryRestrictions,
    required String? specialRequests,
  }) async {
    try {
      final token = await getAccessToken();

      final responseData = await _client.post(
        Uri.parse('$baseUrl/rsvps'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'invitation_id': invitationId,
          'response': response,
          'guest_count': guestCount,
          'dietary_restrictions': dietaryRestrictions,
          'special_requests': specialRequests,
        }),
      );

      if (responseData.statusCode == 201) {
        final data = jsonDecode(responseData.body);
        return {'success': true, 'rsvp': data};
      }
      return {'success': false, 'error': 'Failed to submit RSVP'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getRSVP(String invitationId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/rsvps/$invitationId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'rsvp': data};
      }
      return {'success': false, 'error': 'Failed to fetch RSVP'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateRSVP({
    required String invitationId,
    required String response,
    required int guestCount,
    required String? dietaryRestrictions,
    required String? specialRequests,
  }) async {
    try {
      final token = await getAccessToken();

      final responseData = await _client.put(
        Uri.parse('$baseUrl/rsvps/$invitationId'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'response': response,
          'guest_count': guestCount,
          'dietary_restrictions': dietaryRestrictions,
          'special_requests': specialRequests,
        }),
      );

      if (responseData.statusCode == 200) {
        final data = jsonDecode(responseData.body);
        return {'success': true, 'rsvp': data};
      }
      return {'success': false, 'error': 'Failed to update RSVP'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> listRSVPs(String eventId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/rsvps/event/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'rsvps': data};
      }
      return {'success': false, 'error': 'Failed to fetch RSVPs'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getRSVPSummary(String eventId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/rsvps/event/$eventId/summary'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'summary': data};
      }
      return {'success': false, 'error': 'Failed to fetch RSVP summary'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Reminder endpoints
  static Future<Map<String, dynamic>> scheduleReminder({
    required String eventId,
    required DateTime reminderTime,
    required String reminderType,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/reminders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'event_id': eventId,
          'reminder_time': reminderTime.toIso8601String(),
          'reminder_type': reminderType,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {'success': true, 'reminder': data};
      }
      return {'success': false, 'error': 'Failed to schedule reminder'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> listReminders(String eventId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/reminders/event/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'reminders': data};
      }
      return {'success': false, 'error': 'Failed to fetch reminders'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getReminder(String reminderId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/reminders/$reminderId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'reminder': data};
      }
      return {'success': false, 'error': 'Failed to fetch reminder'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateReminder({
    required String reminderId,
    required DateTime reminderTime,
    required String reminderType,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.put(
        Uri.parse('$baseUrl/reminders/$reminderId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'reminder_time': reminderTime.toIso8601String(),
          'reminder_type': reminderType,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'reminder': data};
      }
      return {'success': false, 'error': 'Failed to update reminder'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> cancelReminder(String reminderId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.delete(
        Uri.parse('$baseUrl/reminders/$reminderId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'error': 'Failed to cancel reminder'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Template endpoints
  static Future<Map<String, dynamic>> listTemplates() async {
    try {
      final token = await getAccessToken();

      final response = await _client.get(
        Uri.parse('$baseUrl/templates'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'templates': data};
      }
      return {'success': false, 'error': 'Failed to fetch templates'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getTemplate(String templateId) async {
    try {
      final token = await getAccessToken();

      final response = await _client.get(
        Uri.parse('$baseUrl/templates/$templateId'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'template': data};
      }
      return {'success': false, 'error': 'Failed to fetch template'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> createTemplate({
    required String name,
    required String subject,
    required String body,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/templates'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'subject': subject,
          'body': body,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {'success': true, 'template': data};
      }
      return {'success': false, 'error': 'Failed to create template'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getUserTemplates() async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/templates/user/purchased'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'templates': data};
      }
      return {'success': false, 'error': 'Failed to fetch user templates'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateTemplate({
    required String templateId,
    required String name,
    required String subject,
    required String body,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.put(
        Uri.parse('$baseUrl/templates/$templateId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'subject': subject,
          'body': body,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'template': data};
      }
      return {'success': false, 'error': 'Failed to update template'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Message endpoints
  static Future<Map<String, dynamic>> sendMessage({
    required String invitationId,
    required String content,
    required String? recipientId,
    String messageType = 'text',
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/messages'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'invitation_id': invitationId,
          'recipient_id': recipientId,
          'content': content,
          'message_type': messageType,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data};
      }
      return {'success': false, 'error': 'Failed to send message'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> listMessages(String invitationId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/messages/invitation/$invitationId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'messages': data};
      }
      return {'success': false, 'error': 'Failed to fetch messages'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> markMessageAsRead(String messageId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/messages/$messageId/read'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data};
      }
      return {'success': false, 'error': 'Failed to mark as read'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> markConversationAsRead(String invitationId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.post(
        Uri.parse('$baseUrl/messages/invitation/$invitationId/read-all'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'error': 'Failed to mark conversation as read'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> editMessage(String messageId, String newContent) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.put(
        Uri.parse('$baseUrl/messages/$messageId?new_content=$newContent'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'message': data};
      }
      return {'success': false, 'error': 'Failed to edit message'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteMessage(String messageId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.delete(
        Uri.parse('$baseUrl/messages/$messageId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 204) {
        return {'success': true};
      }
      return {'success': false, 'error': 'Failed to delete message'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getUnreadMessageCount(String invitationId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token found'};

      final response = await _client.get(
        Uri.parse('$baseUrl/messages/invitation/$invitationId/unread-count'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'unread_count': data['unread_count']};
      }
      return {'success': false, 'error': 'Failed to fetch unread count'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // Invitation Card endpoints
  static Future<Map<String, dynamic>> getInvitationCards({
    String? category,
    bool? isPremium,
  }) async {
    try {
      final token = await getAccessToken();
      
      var url = '$baseUrl/invitation-cards';
      final params = <String, String>{};
      if (category != null) params['category'] = category;
      if (isPremium != null) params['is_premium'] = isPremium.toString();
      
      if (params.isNotEmpty) {
        url += '?${params.entries.map((e) => '${e.key}=${e.value}').join('&')}';
      }

      if (kDebugMode) {
        debugPrint('Fetching invitation cards from: $url');
      }
      
      final response = await _client.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (kDebugMode) {
        debugPrint('Cards response status: ${response.statusCode}');
        debugPrint('Cards response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'cards': data};
      }
      return {'success': false, 'error': 'Failed to fetch cards (${response.statusCode})'};
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error fetching cards: $e');
      }
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getInvitationCard(String cardId) async {
    try {
      final token = await getAccessToken();
      
      final response = await _client.get(
        Uri.parse('$baseUrl/invitation-cards/$cardId'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'card': data};
      }
      return {'success': false, 'error': 'Failed to fetch card'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getCardCategories() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/invitation-cards/categories/list'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'categories': data};
      }
      return {'success': false, 'error': 'Failed to fetch categories'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  // ─── Group endpoints ──────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> listGroups() async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token'};
      final response = await _client.get(
        Uri.parse('$baseUrl/groups'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        return {'success': true, 'groups': jsonDecode(response.body)};
      }
      return {'success': false, 'error': 'Failed to fetch groups'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> createGroup({
    required String name,
    String? description,
    List<Map<String, String>>? members,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token'};
      final response = await _client.post(
        Uri.parse('$baseUrl/groups'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({'name': name, 'description': description, 'members': members ?? []}),
      );
      if (response.statusCode == 201) {
        return {'success': true, 'group': jsonDecode(response.body)};
      }
      try {
        final err = jsonDecode(response.body);
        return {'success': false, 'error': err['detail'] ?? 'Failed to create group'};
      } catch (_) {
        return {'success': false, 'error': 'Failed to create group'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteGroup(String groupId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token'};
      final response = await _client.delete(
        Uri.parse('$baseUrl/groups/$groupId'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 204 || response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'error': 'Failed to delete group'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> addGroupMember(
    String groupId, {
    required String name,
    required String phone,
    required String gender,
  }) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token'};
      final response = await _client.post(
        Uri.parse('$baseUrl/groups/$groupId/members'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({'name': name, 'phone': phone, 'gender': gender}),
      );
      if (response.statusCode == 201) {
        return {'success': true, 'member': jsonDecode(response.body)};
      }
      return {'success': false, 'error': 'Failed to add member'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> removeGroupMember(String groupId, String memberId) async {
    try {
      final token = await getAccessToken();
      if (token == null) return {'success': false, 'error': 'No token'};
      final response = await _client.delete(
        Uri.parse('$baseUrl/groups/$groupId/members/$memberId'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 204 || response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'error': 'Failed to remove member'};
    } catch (e) {
      return {'success': false, 'error': 'Network error: $e'};
    }
  }
}

