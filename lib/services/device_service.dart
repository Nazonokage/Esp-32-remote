import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:power_remote/services/settings_service.dart';

class DeviceService {
  static const Duration timeout = Duration(seconds: 5);

  /// Send a command to the ESP (matches esp32code.ino: /on, /off, /timer?sec=X)
  static Future<bool> sendCommand(
    String endpoint, {
    int? duration,
  }) async {
    try {
      final baseUrl = await SettingsService.getBaseUrl();
      final url = Uri.parse(
        '$baseUrl$endpoint${duration != null ? '?sec=$duration' : ''}',
      );
      final response = await http.get(url).timeout(timeout);

      // ESP returns 303 redirect for /on, /off, /timer and 200 for /status
      if (response.statusCode == 200 || response.statusCode == 303) {
        return true;
      } else {
        throw Exception('Failed to send command: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Get status from ESP - /status returns JSON { relayOn, remaining }
  static Future<Map<String, dynamic>> getStatus() async {
    try {
      final baseUrl = await SettingsService.getBaseUrl();
      final url = Uri.parse('$baseUrl/status');
      final response = await http.get(url).timeout(timeout);

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to get status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Check if device is reachable by trying to get status
  static Future<bool> checkConnection() async {
    try {
      await getStatus();
      return true;
    } catch (_) {
      return false;
    }
  }
}
