import 'package:shared_preferences/shared_preferences.dart';

/// Service for persisting user preferences.
class PreferencesService {
  static const String _keyServerIp = 'server_ip';
  static const String _keyServerPort = 'server_port';
  static const String _keyFetchInterval = 'fetch_interval';
  static const String _keyAutoRefresh = 'auto_refresh';

  /// Save server connection info.
  static Future<void> saveConnection(String ip, int port) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyServerIp, ip);
    await prefs.setInt(_keyServerPort, port);
  }

  /// Load saved server IP.
  static Future<String> getServerIp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyServerIp) ?? '';
  }

  /// Load saved server port.
  static Future<int> getServerPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyServerPort) ?? 8765;
  }

  /// Save fetch interval in seconds.
  static Future<void> saveFetchInterval(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyFetchInterval, seconds);
  }

  /// Load saved fetch interval.
  static Future<int> getFetchInterval() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyFetchInterval) ?? 30;
  }

  /// Save auto-refresh preference.
  static Future<void> saveAutoRefresh(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoRefresh, enabled);
  }

  /// Load auto-refresh preference.
  static Future<bool> getAutoRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyAutoRefresh) ?? true;
  }
}
