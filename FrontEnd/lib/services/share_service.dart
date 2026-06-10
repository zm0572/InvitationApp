import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';

class ShareService {
  /// Send invitation via WhatsApp
  static Future<bool> sendWhatsApp({
    required String phone,
    required String message,
  }) async {
    // Clean phone number — remove spaces, dashes, brackets
    final cleanPhone = phone.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    final encoded = Uri.encodeComponent(message);
    final url = Uri.parse('https://wa.me/$cleanPhone?text=$encoded');

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        return true;
      }
      // Fallback: try whatsapp:// scheme
      final fallback = Uri.parse('whatsapp://send?phone=$cleanPhone&text=$encoded');
      if (await canLaunchUrl(fallback)) {
        await launchUrl(fallback, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('WhatsApp error: $e');
      return false;
    }
  }

  /// Send invitation via SMS
  static Future<bool> sendSMS({
    required String phone,
    required String message,
  }) async {
    final encoded = Uri.encodeComponent(message);
    final url = Uri.parse('sms:$phone?body=$encoded');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) debugPrint('SMS error: $e');
      return false;
    }
  }

  /// Build invitation message text
  static String buildInvitationMessage({
    required String eventTitle,
    required String subEventTitle,
    required String? date,
    required String? location,
    required String hostName,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('🎉 *You\'re Invited!*');
    buffer.writeln();
    buffer.writeln('*$eventTitle*');
    if (subEventTitle != eventTitle) {
      buffer.writeln('📌 $subEventTitle');
    }
    if (date != null && date.isNotEmpty) {
      buffer.writeln('📅 $date');
    }
    if (location != null && location.isNotEmpty) {
      buffer.writeln('📍 $location');
    }
    buffer.writeln();
    buffer.writeln('Hosted by: $hostName');
    buffer.writeln();
    buffer.writeln('Please confirm your attendance.');
    return buffer.toString();
  }
}
