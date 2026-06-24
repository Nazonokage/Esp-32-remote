import 'package:flutter/material.dart';
import 'package:power_remote/services/database_service.dart';
import 'package:power_remote/services/settings_service.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _useTestServer = false;
  bool _notificationsEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final useTest = await SettingsService.getUseTestServer();
    final notifications = await SettingsService.getNotificationsEnabled();
    if (!mounted) return;
    setState(() {
      _useTestServer = useTest;
      _notificationsEnabled = notifications;
      _isLoading = false;
    });
  }

  Future<void> _toggleUseTestServer(bool value) async {
    setState(() {
      _useTestServer = value;
    });
    await SettingsService.setUseTestServer(value);
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() {
      _notificationsEnabled = value;
    });
    await SettingsService.setNotificationsEnabled(value);
  }

  Future<void> _clearLogs() async {
    await DatabaseService().clearLogs();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All logs cleared')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F7FA),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Color(0xFF212121),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NeumorphicContainer(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'API Configuration',
                            style: TextStyle(
                              color: Color(0xFF212121),
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Use Test Server',
                              style: TextStyle(
                                color: Color(0xFF333333),
                                fontSize: 16,
                              ),
                            ),
                            subtitle: const Text(
                              'Test: 192.168.1.35  •  ESP: 192.168.4.1',
                              style: TextStyle(
                                color: Color(0xFF777777),
                                fontSize: 13,
                              ),
                            ),
                            value: _useTestServer,
                            onChanged: _toggleUseTestServer,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    NeumorphicContainer(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Notifications',
                            style: TextStyle(
                              color: Color(0xFF212121),
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Timer Complete Alert',
                              style: TextStyle(
                                color: Color(0xFF333333),
                                fontSize: 16,
                              ),
                            ),
                            value: _notificationsEnabled,
                            onChanged: _toggleNotifications,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _clearLogs,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD740),
                          foregroundColor: const Color(0xFF212121),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          'Clear All Logs',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}




