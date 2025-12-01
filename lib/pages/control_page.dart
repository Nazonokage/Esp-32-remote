import 'dart:io';
import 'package:flutter/material.dart';
import 'package:power_remote/services/device_service.dart';
import 'package:power_remote/services/database_service.dart';
import 'package:power_remote/services/network_scanner.dart';
import 'package:power_remote/models/log_model.dart';
import 'package:power_remote/widgets/connection_indicator.dart';
import 'package:power_remote/widgets/electric_button.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';

class ControlPage extends StatefulWidget {
  const ControlPage({super.key});

  @override
  State<ControlPage> createState() => _ControlPageState();
}

class _ControlPageState extends State<ControlPage> {
  bool _lightOn = false;
  int _remainingTime = 0;
  bool _isConnected = true;
  final TextEditingController _timerController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _updateStatus();
    // Poll status every second to keep UI updated
    _startStatusPolling();
  }

  @override
  void dispose() {
    _timerController.dispose();
    super.dispose();
  }

  void _startStatusPolling() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        _checkConnection();
        _updateStatus();
        _startStatusPolling();
      }
    });
  }

  Future<void> _checkConnection() async {
    if (Platform.isAndroid) {
      final connected = await NetworkScanner().isConnectedToEspHotspot();
      if (mounted) {
        setState(() {
          _isConnected = connected;
        });
      }
    }
  }

  Future<void> _sendCommand(String endpoint, {int? duration}) async {
    try {
      final success = await DeviceService.sendCommand(
        endpoint,
        duration: duration,
      );

      if (success) {
        // Log the action
        await DatabaseService().insertLog(
          LogEntry(
            action: endpoint,
            duration: duration,
            timestamp: DateTime.now().millisecondsSinceEpoch,
            status: 'success',
          ),
        );

        // Update status after a short delay to allow ESP32 to process
        await Future.delayed(const Duration(milliseconds: 500));
        _updateStatus();
      }
    } catch (e) {
      // Log error
      await DatabaseService().insertLog(
        LogEntry(
          action: endpoint,
          duration: duration,
          timestamp: DateTime.now().millisecondsSinceEpoch,
          status: 'error: $e',
        ),
      );
      
      if (mounted) {
        setState(() {
          _isConnected = false;
        });
      }
    }
  }

  Future<void> _updateStatus() async {
    try {
      final status = await DeviceService.getStatus();
      if (mounted) {
        setState(() {
          _lightOn = status['relayOn'] ?? false;
          _remainingTime = status['remaining'] ?? 0;
          _isConnected = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isConnected = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with back button and status
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xFF333333),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  ConnectionIndicator(isConnected: _isConnected),
                ],
              ),

              const SizedBox(height: 32),

              // Light status with animation
              NeumorphicContainer(
                child: Column(
                  children: [
                    Icon(
                      _lightOn ? Icons.lightbulb : Icons.lightbulb_outline,
                      size: 100,
                      color: _lightOn
                          ? const Color(0xFFFFD740)
                          : const Color(0xFF666666),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _lightOn ? 'LIGHT IS ON' : 'LIGHT IS OFF',
                      style: TextStyle(
                        color: _lightOn
                            ? const Color(0xFFFFD740)
                            : const Color(0xFF333333),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_remainingTime > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${_remainingTime}s remaining',
                        style: const TextStyle(
                          color: Color(0xFFFFC107),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Control buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElectricButton(
                    text: 'ON',
                    onPressed: () => _sendCommand('/on'),
                    isActive: _lightOn,
                  ),
                  ElectricButton(
                    text: 'OFF',
                    onPressed: () => _sendCommand('/off'),
                    isActive: !_lightOn,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Timer section
              NeumorphicContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Set Timer',
                      style: TextStyle(
                        color: Color(0xFF212121),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _timerController,
                            decoration: const InputDecoration(
                              hintText: 'Seconds',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 16),
                        ElectricButton(
                          text: 'START',
                          onPressed: () {
                            final seconds = int.tryParse(_timerController.text);
                            if (seconds != null && seconds > 0) {
                              _sendCommand('/timer', duration: seconds);
                              _timerController.clear();
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
