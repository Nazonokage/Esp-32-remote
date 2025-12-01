import 'package:flutter/material.dart';
import 'package:power_remote/services/network_scanner.dart';
import 'package:power_remote/services/device_service.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';
import 'package:app_settings/app_settings.dart';

enum ConnectionStep {
  checkingWiFiEnabled,
  checkingSSID,
  checkingESP32Connection,
  completed,
}

class ConnectionChecklist extends StatefulWidget {
  final VoidCallback? onComplete;
  final Function(bool)? onStatusChange;

  const ConnectionChecklist({super.key, this.onComplete, this.onStatusChange});

  @override
  State<ConnectionChecklist> createState() => _ConnectionChecklistState();
}

class _ConnectionChecklistState extends State<ConnectionChecklist> {
  bool _step0Complete = false; // WiFi enabled check
  bool _step0Failed = false;
  bool _step1Complete = false; // WiFi connected to target
  bool _step1Failed = false;
  bool _step2Complete = false; // ESP32 reachable
  bool _step2Failed = false;
  bool _isChecking = false;
  bool _isWiFiEnabled = false;
  String? _currentSSID;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startConnectionCheck();
  }

  Future<void> _startConnectionCheck() async {
    setState(() {
      _isChecking = true;
      _step0Complete = false;
      _step0Failed = false;
      _step1Complete = false;
      _step1Failed = false;
      _step2Complete = false;
      _step2Failed = false;
    });

    // Step 0: Check if WiFi is enabled
    await _checkWiFiEnabled();

    // Step 1: Check current SSID
    if (_step0Complete && !_step0Failed) {
      await _checkCurrentSSID();
    }

    // Step 2: Check ESP32 connection
    if (_step1Complete && !_step1Failed) {
      await _checkESP32Connection();
    }

    setState(() {
      _isChecking = false;
    });

    // Update status callback
    final allComplete = _step0Complete && _step1Complete && _step2Complete;
    final allPassed = !_step0Failed && !_step1Failed && !_step2Failed;
    widget.onStatusChange?.call(allComplete && allPassed);

    // If all steps complete, call onComplete
    if (allComplete && allPassed) {
      widget.onComplete?.call();
    }
  }

  Future<void> _checkWiFiEnabled() async {
    try {
      final isEnabled = await NetworkScanner().isWiFiEnabled();
      if (mounted) {
        setState(() {
          _isWiFiEnabled = isEnabled;
          _step0Complete = true;
          _step0Failed = !isEnabled;
          if (!isEnabled) {
            _errorMessage = 'WiFi is turned off. Please enable WiFi.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _step0Complete = true;
          _step0Failed = true;
          _errorMessage = 'Error checking WiFi status: $e';
        });
      }
    }
  }

  Future<void> _checkCurrentSSID() async {
    try {
      final networkInfo = await NetworkScanner().getCurrentNetworkInfo();
      final ssid = networkInfo['ssid'] as String?;
      final isConnectedToTarget = networkInfo['isConnectedToTarget'] ?? false;

      if (mounted) {
        setState(() {
          _currentSSID = ssid;
          if (isConnectedToTarget) {
            _step1Complete = true;
            _step1Failed = false;
          } else {
            _step1Complete = true;
            _step1Failed = true;
            _errorMessage = 'Not connected to LightTimerESP. Please connect to LightTimerESP network.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _step1Complete = true;
          _step1Failed = true;
          _errorMessage = 'Error checking WiFi: $e';
        });
      }
    }
  }

  Future<void> _checkESP32Connection() async {
    try {
      final canReach = await DeviceService.checkConnection();

      if (mounted) {
        setState(() {
          if (canReach) {
            _step2Complete = true;
            _step2Failed = false;
          } else {
            _step2Complete = true;
            _step2Failed = true;
            _errorMessage = 'Cannot reach ESP32 device';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _step2Complete = true;
          _step2Failed = true;
          _errorMessage = 'Error connecting to ESP32: $e';
        });
      }
    }
  }

  Future<void> _openWiFiSettings() async {
    try {
      await AppSettings.openAppSettings(type: AppSettingsType.wifi);
    } catch (e) {
      try {
        await AppSettings.openAppSettings();
      } catch (e) {
        // Ignore
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalSteps = 3;
    final completedSteps = [
      _step0Complete && !_step0Failed,
      _step1Complete && !_step1Failed,
      _step2Complete && !_step2Failed,
    ].where((e) => e).length;
    final currentStep = _isChecking
        ? (_step0Complete ? (_step1Complete ? 2 : 1) : 0)
        : completedSteps;

    return NeumorphicContainer(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Checking Setup',
            style: TextStyle(
              color: Color(0xFF212121),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          // Breadcrumbs/Progress indicator
          _buildBreadcrumbs(currentStep, totalSteps),
          const SizedBox(height: 24),
          // Step 0: Check WiFi enabled
          _buildChecklistItem(
            title: 'Check WiFi Status',
            subtitle: _isChecking && !_step0Complete
                ? 'Checking if WiFi is enabled...'
                : _step0Failed
                    ? 'WiFi is turned off'
                    : _isWiFiEnabled
                        ? 'WiFi is enabled'
                        : 'Checking...',
            isComplete: _step0Complete,
            isFailed: _step0Failed,
            isLoading: _isChecking && !_step0Complete,
          ),
          const SizedBox(height: 16),
          // Step 1: Check SSID
          _buildChecklistItem(
            title: 'Check WiFi Connection',
            subtitle: _step0Failed
                ? 'Skipped - WiFi not enabled'
                : _currentSSID != null
                    ? 'Current: $_currentSSID${_step1Failed ? '\nSuggest: Connect to LightTimerESP' : ''}'
                    : 'Checking setup...',
            isComplete: _step1Complete,
            isFailed: _step1Failed,
            isLoading: _isChecking && _step0Complete && !_step1Complete,
          ),
          const SizedBox(height: 16),
          // Step 2: Check ESP32
          _buildChecklistItem(
            title: 'Check ESP32 Connection',
            subtitle: _step1Failed
                ? 'Skipped - WiFi not connected'
                : 'Verifying device reachability...',
            isComplete: _step2Complete,
            isFailed: _step2Failed,
            isLoading: _isChecking && _step1Complete && !_step2Complete,
          ),
          if (_step0Failed || _step1Failed || _step2Failed) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _errorMessage ?? 'Connection failed',
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _openWiFiSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD740),
                  foregroundColor: const Color(0xFF212121),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Open WiFi Settings',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _startConnectionCheck,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Color(0xFFFFD740)),
                ),
                child: const Text(
                  'Retry Check',
                  style: TextStyle(
                    color: Color(0xFF212121),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBreadcrumbs(int currentStep, int totalSteps) {
    return Row(
      children: List.generate(totalSteps, (index) {
        final isActive = index == currentStep;
        final isCompleted = index < currentStep;

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: isCompleted || isActive
                        ? const Color(0xFFFFD740)
                        : const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (index < totalSteps - 1)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? Colors.green
                        : isActive
                            ? const Color(0xFFFFD740)
                            : const Color(0xFFE0E0E0),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildChecklistItem({
    required String title,
    required String subtitle,
    required bool isComplete,
    required bool isFailed,
    required bool isLoading,
  }) {
    IconData icon;
    Color iconColor;
    Color textColor;

    if (isLoading) {
      icon = Icons.hourglass_empty;
      iconColor = const Color(0xFF666666);
      textColor = const Color(0xFF666666);
    } else if (isFailed) {
      icon = Icons.close;
      iconColor = Colors.red;
      textColor = Colors.red;
    } else if (isComplete) {
      icon = Icons.check_circle;
      iconColor = Colors.green;
      textColor = const Color(0xFF212121);
    } else {
      icon = Icons.radio_button_unchecked;
      iconColor = const Color(0xFF666666);
      textColor = const Color(0xFF666666);
    }

    return Row(
      children: [
        Icon(icon, color: iconColor, size: 24),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

