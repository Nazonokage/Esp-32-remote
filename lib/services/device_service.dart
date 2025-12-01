import 'dart:convert';
import 'package:http/http.dart' as http;

class DeviceService {
  static const String baseUrl = 'http://192.168.4.1';
  static const Duration timeout = Duration(seconds: 5);

  /// Send a command to the ESP32
  /// Note: /on, /off, and /timer return 303 redirects, not JSON
  static Future<bool> sendCommand(
    String endpoint, {
    int? duration,
  }) async {
    try {
      final url = Uri.parse(
        '$baseUrl$endpoint${duration != null ? '?sec=$duration' : ''}',
      );
      final response = await http.get(url).timeout(timeout);

      // ESP32 returns 303 redirect for /on, /off, /timer
      // 200 for /status
      if (response.statusCode == 200 || response.statusCode == 303) {
        return true;
      } else {
        throw Exception('Failed to send command: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Get status from ESP32 - returns JSON with relayOn and remaining
  static Future<Map<String, dynamic>> getStatus() async {
    try {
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
    } catch (e) {
      return false;
    }
  }
}
