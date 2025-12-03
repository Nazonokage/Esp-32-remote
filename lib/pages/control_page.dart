import 'dart:io';
import 'package:flutter/material.dart';
import 'package:power_remote/models/log_model.dart';
import 'package:power_remote/pages/settings_page.dart';
import 'package:power_remote/services/database_service.dart';
import 'package:power_remote/services/device_service.dart';
import 'package:power_remote/services/network_scanner.dart';
import 'package:power_remote/widgets/connection_indicator.dart';
import 'package:power_remote/widgets/electric_button.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';

enum TimerMode {
  seconds,
  minutes,
  hours,
  schedule,
}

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
  TimerMode _timerMode = TimerMode.seconds;
  TimeOfDay? _scheduledTime;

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

  Widget _buildQuickTimerButton(int seconds) {
    final label = seconds >= 3600
        ? '${(seconds / 3600).round()}h'
        : seconds >= 60
            ? '${(seconds / 60).round()}m'
            : '${seconds}s';
    return GestureDetector(
      onTap: () => _sendCommand('/timer', duration: seconds),
      child: NeumorphicContainer(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF333333),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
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

  int _secondsFromInput() {
    final value = int.tryParse(_timerController.text);
    if (value == null || value <= 0) return 0;
    switch (_timerMode) {
      case TimerMode.seconds:
        return value;
      case TimerMode.minutes:
        return value * 60;
      case TimerMode.hours:
        return value * 3600;
      case TimerMode.schedule:
        if (_scheduledTime == null) return 0;
        return _calculateSecondsFromScheduledTime(_scheduledTime!);
    }
  }

  int _calculateSecondsFromScheduledTime(TimeOfDay scheduledTime) {
    final now = DateTime.now();
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      scheduledTime.hour,
      scheduledTime.minute,
    );

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    return scheduled.difference(now).inSeconds;
  }

  Future<void> _pickScheduleTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _scheduledTime = picked;
        _timerMode = TimerMode.schedule;
      });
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
              // Header with back button, title, settings and status
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xFF333333),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Controls',
                    style: TextStyle(
                      color: Color(0xFF212121),
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(
                      Icons.settings_outlined,
                      color: Color(0xFF333333),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 4),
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

              // Quick timers
              NeumorphicContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Timers',
                      style: TextStyle(
                        color: Color(0xFF212121),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildQuickTimerButton(30),
                        _buildQuickTimerButton(60),
                        _buildQuickTimerButton(300),
                        _buildQuickTimerButton(600),
                        _buildQuickTimerButton(1800),
                        _buildQuickTimerButton(3600),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Timer section (custom)
              NeumorphicContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Custom Timer',
                          style: TextStyle(
                            color: Color(0xFF212121),
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        DropdownButton<TimerMode>(
                          value: _timerMode,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(
                              value: TimerMode.seconds,
                              child: Text('Seconds'),
                            ),
                            DropdownMenuItem(
                              value: TimerMode.minutes,
                              child: Text('Minutes'),
                            ),
                            DropdownMenuItem(
                              value: TimerMode.hours,
                              child: Text('Hours'),
                            ),
                            DropdownMenuItem(
                              value: TimerMode.schedule,
                              child: Text('Schedule Time'),
                            ),
                          ],
                          onChanged: (mode) {
                            if (mode == null) return;
                            setState(() {
                              _timerMode = mode;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_timerMode == TimerMode.schedule) ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _pickScheduleTime,
                              child: Text(
                                _scheduledTime == null
                                    ? 'Pick time'
                                    : 'Turn OFF at: ${_scheduledTime!.format(context)}',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _timerController,
                              decoration: const InputDecoration(
                                hintText: 'Value',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    ElectricButton(
                      text: 'Start Timer',
                      onPressed: () {
                        final seconds = _secondsFromInput();
                        if (seconds > 0) {
                          _sendCommand('/timer', duration: seconds);
                          _timerController.clear();
                        }
                      },
                    ),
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
