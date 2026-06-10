import 'package:flutter/foundation.dart';
import '../services/payment_service.dart';

class PaymentProvider with ChangeNotifier {
  bool _isProcessing = false;
  String? _error;
  List<Map<String, dynamic>> _paymentHistory = [];
  List<Map<String, dynamic>> _purchasedCards = [];

  bool get isProcessing => _isProcessing;
  String? get error => _error;
  List<Map<String, dynamic>> get paymentHistory => _paymentHistory;
  List<Map<String, dynamic>> get purchasedCards => _purchasedCards;

  /// Process payment for premium card
  Future<bool> processPremiumCardPayment({
    required String cardId,
    required String cardName,
    required int amount,
    required String paymentMethod,
    Map<String, dynamic>? paymentDetails,
  }) async {
    _isProcessing = true;
    _error = null;
    notifyListeners();

    try {
      // For now, use mock payment processing
      // Replace this with actual payment gateway integration
      final result = await PaymentService.mockProcessPayment(
        cardId: cardId,
        amount: amount,
        paymentMethod: paymentMethod,
      );

      if (result['success'] == true) {
        // Add to purchased cards
        _purchasedCards.add({
          'card_id': cardId,
          'card_name': cardName,
          'amount': amount,
          'payment_id': result['payment_id'],
          'purchased_at': DateTime.now().toIso8601String(),
        });

        _isProcessing = false;
        notifyListeners();
        return true;
      } else {
        _error = result['error'] ?? 'Payment failed';
        _isProcessing = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Payment processing error: $e';
      _isProcessing = false;
      notifyListeners();
      return false;
    }
  }

  /// Check if a card is already purchased
  bool isCardPurchased(String cardId) {
    return _purchasedCards.any((card) => card['card_id'] == cardId);
  }

  /// Fetch payment history from backend
  Future<void> fetchPaymentHistory() async {
    try {
      _paymentHistory = await PaymentService.getPaymentHistory();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch payment history: $e';
      notifyListeners();
    }
  }

  /// Fetch purchased cards from backend
  Future<void> fetchPurchasedCards() async {
    try {
      _purchasedCards = await PaymentService.getPurchasedCards();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch purchased cards: $e';
      notifyListeners();
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
