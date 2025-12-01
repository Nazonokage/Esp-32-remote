import 'package:flutter/material.dart';
import 'package:power_remote/pages/control_page.dart';
import 'package:power_remote/pages/logs_page.dart';
import 'package:power_remote/services/network_scanner.dart';
import 'package:power_remote/widgets/connection_indicator.dart';
import 'package:power_remote/widgets/electric_button.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';
import 'package:power_remote/widgets/connection_checklist.dart';
import 'package:qr_flutter/qr_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isConnected = false;
  String _connectionStatus = 'Disconnected';
  bool _showChecklist = false;

  @override
  void initState() {
    super.initState();
    _checkConnectionStatus();
    // Check connection status periodically
    _startConnectionCheck();
  }

  void _startConnectionCheck() {
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _checkConnectionStatus();
        _startConnectionCheck();
      }
    });
  }

  Future<void> _checkConnectionStatus() async {
    if (!mounted) return;
    final networkInfo = await NetworkScanner().getCurrentNetworkInfo();
    if (mounted) {
      setState(() {
        _isConnected = networkInfo['isConnectedToTarget'] ?? false;
        _connectionStatus = _isConnected
            ? 'Connected to LightTimerESP'
            : 'Disconnected';
      });
    }
  }

  void _connectToDevice() {
    setState(() {
      _showChecklist = true;
    });
  }

  void _onConnectionComplete() {
    setState(() {
      _isConnected = true;
      _connectionStatus = 'Connected to LightTimerESP';
      _showChecklist = false;
    });
    // Navigate to control page
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ControlPage()),
    );
  }

  void _showQRCode() {
    // WiFi QR code format: WIFI:T:WPA;S:SSID;P:Password;;
    final wifiData =
        'WIFI:T:WPA;S:${NetworkScanner.targetSSID};P:${NetworkScanner.targetPassword};;';

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: NeumorphicContainer(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Scan to Connect',
                style: TextStyle(
                  color: Color(0xFF212121),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Scan this QR code with your phone\nto connect to ESP32',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: QrImageView(
                  data: wifiData,
                  version: QrVersions.auto,
                  size: 250.0,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Network: ${NetworkScanner.targetSSID}',
                      style: const TextStyle(
                        color: Color(0xFF333333),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Password: ${NetworkScanner.targetPassword}',
                      style: const TextStyle(
                        color: Color(0xFF666666),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElectricButton(
                text: 'Close',
                onPressed: () => Navigator.pop(context),
                isActive: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Status bar with connection indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ConnectionIndicator(isConnected: _isConnected),
                  const SizedBox(width: 8),
                  Text(
                    _connectionStatus,
                    style: TextStyle(
                      color: _isConnected
                          ? const Color(0xFFFFD740)
                          : const Color(0xFF333333),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // Main content
              NeumorphicContainer(
                padding: const EdgeInsets.all(40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isConnected ? Icons.wifi : Icons.wifi_off,
                      size: 120,
                      color: _isConnected
                          ? const Color(0xFFFFD740)
                          : const Color(0xFF666666),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Power Remote',
                      style: TextStyle(
                        color: Color(0xFF212121),
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isConnected
                          ? 'Connected to ESP32'
                          : 'Tap to check and connect to your power controller',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF666666),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 32),
                    ElectricButton(
                      text: _isConnected ? 'Connected ✓' : 'Connect Device',
                      onPressed: _isConnected ? null : _connectToDevice,
                      isActive: _isConnected,
                    ),
                    const SizedBox(height: 12),
                    ElectricButton(
                      text: 'Show QR Code',
                      onPressed: _showQRCode,
                      isActive: false,
                    ),
                  ],
                ),
              ),

              // Connection Checklist
              if (_showChecklist) ...[
                const SizedBox(height: 24),
                ConnectionChecklist(
                  onComplete: _onConnectionComplete,
                  onStatusChange: (isAllPassed) {
                    setState(() {
                      if (isAllPassed) {
                        _isConnected = true;
                        _connectionStatus = 'Connected to LightTimerESP';
                      }
                    });
                  },
                ),
              ],

              const Spacer(),

              // Navigation to logs
              ElectricButton(
                text: 'View Logs',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LogsPage()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
