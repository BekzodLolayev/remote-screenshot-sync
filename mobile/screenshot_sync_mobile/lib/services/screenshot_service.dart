import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/server_config.dart';
import '../models/server_status.dart';
import '../models/screenshot_info.dart';

/// Service for communicating with the desktop screenshot server.
class ScreenshotService {
  String _serverIp;
  int _serverPort;
  final Duration _timeout;

  ScreenshotService({
    String serverIp = '',
    int serverPort = 8765,
    Duration timeout = const Duration(seconds: 10),
  })  : _serverIp = serverIp,
        _serverPort = serverPort,
        _timeout = timeout;

  String get serverIp => _serverIp;
  int get serverPort => _serverPort;
  String get baseUrl => 'http://$_serverIp:$_serverPort';

  void updateConnection(String ip, int port) {
    _serverIp = ip;
    _serverPort = port;
  }

  /// Check if the server is reachable.
  Future<bool> isServerReachable() async {
    if (_serverIp.isEmpty) return false;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/discover'))
          .timeout(_timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Get server status information.
  Future<ServerStatus?> getStatus() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/status'))
          .timeout(_timeout);
      if (response.statusCode == 200) {
        return ServerStatus.fromJson(json.decode(response.body));
      }
    } catch (e) {
      // Server unreachable
    }
    return null;
  }

  /// Get the URL for the latest screenshot.
  String get latestScreenshotUrl => '$baseUrl/latest-screenshot';

  /// Get the URL for a specific screenshot.
  String screenshotUrl(String filename) => '$baseUrl/screenshots/$filename';

  /// Get the list of all screenshots.
  Future<List<ScreenshotInfo>> getScreenshots() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/screenshots'))
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> screenshots = data['screenshots'];
        return screenshots
            .map((s) => ScreenshotInfo.fromJson(s as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      // Server unreachable
    }
    return [];
  }

  /// Get current server configuration.
  Future<ServerConfig?> getConfig() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/config'))
          .timeout(_timeout);
      if (response.statusCode == 200) {
        return ServerConfig.fromJson(json.decode(response.body));
      }
    } catch (e) {
      // Server unreachable
    }
    return null;
  }

  /// Update server configuration.
  Future<bool> updateConfig(Map<String, dynamic> updates) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/config'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(updates),
          )
          .timeout(_timeout);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Trigger a manual screenshot capture on the server.
  Future<bool> takeScreenshot() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/take-screenshot'))
          .timeout(_timeout);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Discover servers on the local network by scanning common IPs.
  Future<List<Map<String, dynamic>>> discoverServers({
    int port = 8765,
    Duration scanTimeout = const Duration(seconds: 2),
  }) async {
    final List<Map<String, dynamic>> servers = [];

    // Get the local IP to determine the subnet
    String subnet = '192.168.1';
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (!addr.isLoopback) {
            final parts = addr.address.split('.');
            if (parts.length == 4) {
              subnet = '${parts[0]}.${parts[1]}.${parts[2]}';
              break;
            }
          }
        }
      }
    } catch (_) {
      // Use default subnet
    }

    // Scan the subnet for servers
    final futures = <Future>[];
    for (int i = 1; i < 255; i++) {
      final ip = '$subnet.$i';
      futures.add(_checkServer(ip, port, scanTimeout).then((result) {
        if (result != null) {
          servers.add(result);
        }
      }));
    }

    await Future.wait(futures);
    return servers;
  }

  Future<Map<String, dynamic>?> _checkServer(
    String ip,
    int port,
    Duration timeout,
  ) async {
    try {
      final response = await http
          .get(Uri.parse('http://$ip:$port/discover'))
          .timeout(timeout);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['service'] == 'remote-screenshot-sync') {
          return {
            'ip': ip,
            'port': port,
            'hostname': data['hostname'] ?? 'Unknown',
            'version': data['version'] ?? '1.0.0',
          };
        }
      }
    } catch (_) {
      // Not a server at this IP
    }
    return null;
  }
}
