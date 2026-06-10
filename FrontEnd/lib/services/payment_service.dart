import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class PaymentService {
  static const String baseUrl = 'https://unpaid-stipulate-dumpling.ngrok-free.dev/api/v1';
  static final http.Client _client = http.Client();

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  /// Create a payment intent for premium card purchase
  static Future<Map<String, dynamic>?> createPaymentIntent({
    required String cardId,
    required int amount,
    required String currency,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return null;

      final response = await _client.post(
        Uri.parse('$baseUrl/payments/create-intent'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'card_id': cardId,
          'amount': amount,
          'currency': currency,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error creating payment intent: $e');
      }
      return null;
    }
  }

  /// Process payment (mock implementation - replace with actual payment gateway)
  static Future<Map<String, dynamic>?> processPayment({
    required String paymentIntentId,
    required String paymentMethod,
    required Map<String, dynamic> paymentDetails,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) return null;

      final response = await _client.post(
        Uri.parse('$baseUrl/payments/process'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'payment_intent_id': paymentIntentId,
          'payment_method': paymentMethod,
          'payment_details': paymentDetails,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error processing payment: $e');
      }
      return null;
    }
  }

  /// Verify payment status
  static Future<Map<String, dynamic>?> verifyPayment(String paymentId) async {
    try {
      final token = await _getToken();
      if (token == null) return null;

      final response = await _client.get(
        Uri.parse('$baseUrl/payments/$paymentId/verify'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error verifying payment: $e');
      }
      return null;
    }
  }

  /// Get user's payment history
  static Future<List<Map<String, dynamic>>> getPaymentHistory() async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final response = await _client.get(
        Uri.parse('$baseUrl/payments/history'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['payments'] ?? []);
      }
      return [];
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error fetching payment history: $e');
      }
      return [];
    }
  }

  /// Get purchased cards
  static Future<List<Map<String, dynamic>>> getPurchasedCards() async {
    try {
      final token = await _getToken();
      if (token == null) return [];

      final response = await _client.get(
        Uri.parse('$baseUrl/payments/purchased-cards'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['cards'] ?? []);
      }
      return [];
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error fetching purchased cards: $e');
      }
      return [];
    }
  }

  /// Mock payment processing (for testing without backend)
  static Future<Map<String, dynamic>> mockProcessPayment({
    required String cardId,
    required int amount,
    required String paymentMethod,
  }) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 2));

    // Simulate 90% success rate
    final isSuccess = DateTime.now().millisecond % 10 != 0;

    if (isSuccess) {
      return {
        'success': true,
        'payment_id': 'pay_${DateTime.now().millisecondsSinceEpoch}',
        'card_id': cardId,
        'amount': amount,
        'currency': 'USD',
        'status': 'completed',
        'timestamp': DateTime.now().toIso8601String(),
      };
    } else {
      return {
        'success': false,
        'error': 'Payment failed. Please try again.',
      };
    }
  }
}

