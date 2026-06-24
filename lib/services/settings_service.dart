import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _keyUseTestServer = 'use_test_server';
  static const _keyNotificationsEnabled = 'notifications_enabled';

  static const String testServerBaseUrl = 'http://192.168.1.35:80';
  static const String esp32ServerBaseUrl = 'http://192.168.4.1';

  static Future<SharedPreferences> _prefs() {
    return SharedPreferences.getInstance();
  }

  static Future<bool> getUseTestServer() async {
    final prefs = await _prefs();
    return prefs.getBool(_keyUseTestServer) ?? false;
  }

  static Future<void> setUseTestServer(bool value) async {
    final prefs = await _prefs();
    await prefs.setBool(_keyUseTestServer, value);
  }

  static Future<bool> getNotificationsEnabled() async {
    final prefs = await _prefs();
    return prefs.getBool(_keyNotificationsEnabled) ?? true;
  }

  static Future<void> setNotificationsEnabled(bool value) async {
    final prefs = await _prefs();
    await prefs.setBool(_keyNotificationsEnabled, value);
  }

  static Future<String> getBaseUrl() async {
    final useTest = await getUseTestServer();
    return useTest ? testServerBaseUrl : esp32ServerBaseUrl;
  }
}




