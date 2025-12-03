import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:wifi_scan/wifi_scan.dart';
import 'package:wifi_iot/wifi_iot.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:power_remote/services/device_service.dart';

class NetworkScanner {
  static const String targetSSID = 'LightTimerESP';
  static const String targetPassword = '12345678';

  Future<bool> findAndConnectDevice() async {
    try {
      // Step 1: Check and request permissions
      if (!await _checkPermissions()) {
        return false;
      }

      // Step 2: Check if already connected to target
      if (await _isConnectedToTarget()) {
        return true;
      }

      // Step 3: Scan for WiFi networks to find ESP32 hotspot
      final networks = await _scanNetworks();
      if (networks == null || networks.isEmpty) {
        return false;
      }

      // Step 4: Check if target network is available
      final targetNetwork = networks
          .where((network) => network.ssid == targetSSID)
          .firstOrNull;

      if (targetNetwork == null) {
        return false;
      }

      // Step 5: Connect to target network
      return await _connectToNetwork();

    } catch (e) {
      // Error occurred during scan or connection
      return false;
    }
  }

  /// Check and request permissions
  Future<bool> _checkPermissions() async {
    try {
      // Request location permission (required for WiFi scanning)
      var locationStatus = await Permission.location.request();
      if (!locationStatus.isGranted) {
        return false;
      }

      // Check WiFi permissions
      final canScan = await WiFiScan.instance.canStartScan();
      if (canScan != CanStartScan.yes) {
        return false;
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Network scanning
  Future<List<WiFiAccessPoint>?> _scanNetworks() async {
    try {
      // Start scan
      final result = await WiFiScan.instance.startScan();
      if (result != true) {
        return null;
      }

      // Wait for scan to complete
      await Future.delayed(const Duration(seconds: 2));

      // Get results
      final networks = await WiFiScan.instance.getScannedResults();
      return networks;
    } catch (e) {
      return null;
    }
  }

  /// Check if already connected to target network
  Future<bool> _isConnectedToTarget() async {
    try {
      if (Platform.isAndroid) {
        final currentSSID = await WiFiForIoTPlugin.getSSID();
        final cleanSSID = currentSSID?.replaceAll('"', '');
        return cleanSSID == targetSSID;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Connect to target network
  Future<bool> _connectToNetwork() async {
    try {
      if (Platform.isAndroid) {
        // Disconnect from current WiFi if needed
        await _disconnectCurrentWiFi();

        // Remove existing network configuration if exists
        try {
          await WiFiForIoTPlugin.removeWifiNetwork(targetSSID);
          await Future.delayed(const Duration(milliseconds: 500));
        } catch (e) {
          // Ignore if network doesn't exist
        }

        // Connect to the network
        final result = await WiFiForIoTPlugin.connect(
          targetSSID,
          password: targetPassword,
          security: NetworkSecurity.WPA,
          joinOnce: false,
        );

        if (result) {
          // Wait for connection to establish
          await Future.delayed(const Duration(seconds: 3));
          
          // Verify connection
          final currentSSID = await WiFiForIoTPlugin.getSSID();
          final cleanSSID = currentSSID?.replaceAll('"', '');
          if (cleanSSID == targetSSID) {
            // Verify we can actually reach the ESP32
            return await _verifyConnection();
          }
        }
      } else {
        // For iOS, we can't programmatically connect, so just verify
        return await _verifyConnection();
      }
      
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Disconnect from current WiFi network (Android only)
  /// Only disconnects if not already connected to target network
  Future<void> _disconnectCurrentWiFi() async {
    try {
      if (Platform.isAndroid) {
        final currentSSID = await WiFiForIoTPlugin.getSSID();
        // Remove quotes if present (some Android versions return SSID with quotes)
        final cleanSSID = currentSSID?.replaceAll('"', '');
        
        // Only disconnect if we're connected to a different network
        if (cleanSSID != null && 
            cleanSSID.isNotEmpty && 
            cleanSSID != targetSSID) {
          await WiFiForIoTPlugin.disconnect();
          // Wait for disconnect to complete
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    } catch (e) {
      // Ignore errors during disconnect - continue anyway
    }
  }

  /// Verify connection by actually trying to reach the ESP32
  Future<bool> _verifyConnection() async {
    // Try multiple times with delays
    for (int i = 0; i < 5; i++) {
      final connected = await DeviceService.checkConnection();
      if (connected) {
        return true;
      }
      await Future.delayed(const Duration(seconds: 1));
    }
    return false;
  }

  /// Check if currently connected to ESP32 hotspot
  Future<bool> isConnectedToEspHotspot() async {
    try {
      if (Platform.isAndroid) {
        final currentSSID = await WiFiForIoTPlugin.getSSID();
        final cleanSSID = currentSSID?.replaceAll('"', '');
        return cleanSSID == targetSSID;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get list of available WiFi networks
  Future<List<WiFiAccessPoint>> getAvailableNetworks() async {
    try {
      if (!await _checkPermissions()) {
        return [];
      }
      return await _scanNetworks() ?? [];
    } catch (e) {
      return [];
    }
  }

  /// Check if WiFi is enabled
  Future<bool> isWiFiEnabled() async {
    try {
      // Use connectivity_plus which works broadly across devices/versions
      final status = await Connectivity().checkConnectivity();
      return status == ConnectivityResult.wifi ||
          status == ConnectivityResult.ethernet;
    } catch (e) {
      // If we can't determine, don't block the user – assume enabled
      return true;
    }
  }

  /// Get current network info with detailed information
  Future<Map<String, dynamic>> getCurrentNetworkInfo() async {
    try {
      if (Platform.isAndroid) {
        final ssid = await WiFiForIoTPlugin.getSSID();
        final cleanSSID = ssid?.replaceAll('"', '');
        
        final Map<String, dynamic> info = {
          'ssid': cleanSSID,
          'isConnectedToTarget': cleanSSID == targetSSID,
        };

        try {
          final bssid = await WiFiForIoTPlugin.getBSSID();
          final frequency = await WiFiForIoTPlugin.getFrequency();
          final signalStrength = await WiFiForIoTPlugin.getCurrentSignalStrength();
          
          info['bssid'] = bssid;
          info['frequency'] = frequency;
          info['signalStrength'] = signalStrength;
        } catch (e) {
          // Some devices may not support all methods
        }

        return info;
      }
      return {
        'ssid': null,
        'isConnectedToTarget': false,
      };
    } catch (e) {
      // Always provide the expected keys so callers don't crash
      return {
        'ssid': null,
        'isConnectedToTarget': false,
        'error': e.toString(),
      };
    }
  }
}
