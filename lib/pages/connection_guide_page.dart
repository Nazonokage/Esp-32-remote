import 'package:flutter/material.dart';
import 'package:power_remote/pages/control_page.dart';
import 'package:power_remote/services/device_service.dart';
import 'package:power_remote/widgets/electric_button.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';

class ConnectionGuidePage extends StatefulWidget {
  const ConnectionGuidePage({super.key});

  @override
  State<ConnectionGuidePage> createState() => _ConnectionGuidePageState();
}

class _ConnectionGuidePageState extends State<ConnectionGuidePage> {
  bool _isRetrying = false;
  String? _errorMessage;

  Future<void> _retryConnection() async {
    if (_isRetrying) return;

    setState(() {
      _isRetrying = true;
      _errorMessage = null;
    });

    bool success = false;
    try {
      success = await DeviceService.checkConnection();
    } catch (e) {
      success = false;
      _errorMessage = 'Error checking device: $e';
    }

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const ControlPage(),
        ),
      );
    } else {
      setState(() {
        _isRetrying = false;
        _errorMessage ??= 'Cannot reach ESP32 device. Please verify steps.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Connection Guide'),
        backgroundColor: const Color(0xFFF5F7FA),
        elevation: 0,
        foregroundColor: const Color(0xFF212121),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: NeumorphicContainer(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Having trouble connecting?',
                  style: TextStyle(
                    color: Color(0xFF212121),
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Follow these steps to make sure your phone can reach the ESP32 device:',
                  style: TextStyle(
                    color: Color(0xFF666666),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                _buildStep(
                  index: 1,
                  title: 'Enable WiFi',
                  description:
                      'Make sure WiFi is turned on and mobile data / VPN is disabled temporarily.',
                ),
                const SizedBox(height: 16),
                _buildStep(
                  index: 2,
                  title: 'Connect to device network',
                  description:
                      'Open WiFi settings and connect to the ESP32 network (e.g. "LightTimerESP").',
                ),
                const SizedBox(height: 16),
                _buildStep(
                  index: 3,
                  title: 'Stay on this app',
                  description:
                      'Return to this app and wait a few seconds so your phone gets an IP address.',
                ),
                const SizedBox(height: 16),
                _buildStep(
                  index: 4,
                  title: 'Retry connection',
                  description:
                      'Tap the button below to try connecting to the ESP32 again.',
                ),
                const SizedBox(height: 24),
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                ElectricButton(
                  text: _isRetrying ? 'Checking...' : 'Retry Connection',
                  onPressed: _isRetrying ? null : _retryConnection,
                  isActive: !_isRetrying,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep({
    required int index,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD740),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            '$index',
            style: const TextStyle(
              color: Color(0xFF212121),
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF212121),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}


