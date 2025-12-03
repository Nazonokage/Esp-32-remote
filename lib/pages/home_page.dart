import 'package:flutter/material.dart';
import 'package:power_remote/pages/control_page.dart';
import 'package:power_remote/pages/logs_page.dart';
import 'package:power_remote/services/network_scanner.dart';
import 'package:power_remote/services/device_service.dart';
import 'package:power_remote/widgets/connection_indicator.dart';
import 'package:power_remote/widgets/electric_button.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';
import 'package:power_remote/pages/connection_guide_page.dart';
import 'package:qr_flutter/qr_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isConnected = false;
  String _connectionStatus = 'Disconnected';
  bool _isConnecting = false;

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

  Future<void> _pushWithFade(Widget page) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }

  Future<void> _connectToDevice() async {
    if (_isConnecting) return;
    setState(() {
      _isConnecting = true;
    });

    bool success = false;
    try {
      success = await DeviceService.checkConnection();
    } catch (_) {
      success = false;
    }

    if (!mounted) return;

    setState(() {
      _isConnected = success;
      _connectionStatus =
          success ? 'Connected to LightTimerESP' : 'Disconnected';
      _isConnecting = false;
    });

    if (success) {
      await _pushWithFade(const ControlPage());
    } else {
      await _pushWithFade(const ConnectionGuidePage());
    }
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                // Main scrollable content
                SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Status bar with connection indicator
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ConnectionIndicator(isConnected: _isConnected),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _connectionStatus,
                              style: TextStyle(
                                color: _isConnected
                                    ? const Color(0xFFFFD740)
                                    : const Color(0xFF333333),
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // Main content card
                      NeumorphicContainer(
                        padding: const EdgeInsets.all(32),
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
                              text: _isConnecting
                                  ? 'Connecting...'
                                  : _isConnected
                                      ? 'Connected ✓'
                                      : 'Connect Device',
                              onPressed:
                                  _isConnecting ? null : _connectToDevice,
                              isActive: _isConnected && !_isConnecting,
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

                      // Extra space at bottom for the fixed button
                      const SizedBox(height: 48),
                    ],
                  ),
                ),

                // Bottom button - positioned at the bottom
                Positioned(
                  bottom: 24,
                  left: 24,
                  right: 24,
                  child: ElectricButton(
                    text: 'View Logs',
                    onPressed: () {
                      _pushWithFade(const LogsPage());
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
