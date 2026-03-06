import 'package:flutter/material.dart';
import '../services/screenshot_service.dart';
import '../services/preferences_service.dart';
import '../models/server_config.dart';

/// Settings screen for configuring the mobile app and desktop server.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ScreenshotService _service = ScreenshotService();
  bool _isLoading = true;
  bool _autoRefresh = true;
  int _fetchInterval = 30;
  ServerConfig? _serverConfig;
  String _serverIp = '';
  int _serverPort = 8765;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    _serverIp = await PreferencesService.getServerIp();
    _serverPort = await PreferencesService.getServerPort();
    _fetchInterval = await PreferencesService.getFetchInterval();
    _autoRefresh = await PreferencesService.getAutoRefresh();

    _service.updateConnection(_serverIp, _serverPort);
    _serverConfig = await _service.getConfig();

    setState(() => _isLoading = false);
  }

  Future<void> _showIntervalPicker() async {
    final intervals = [5, 10, 15, 30, 60, 120, 300];
    final labels = ['5 sec', '10 sec', '15 sec', '30 sec', '1 min', '2 min', '5 min'];

    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Fetch Interval'),
        children: List.generate(intervals.length, (i) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, intervals[i]),
            child: Row(
              children: [
                if (intervals[i] == _fetchInterval)
                  const Icon(Icons.check, color: Color(0xFF2196F3), size: 20)
                else
                  const SizedBox(width: 20),
                const SizedBox(width: 12),
                Text(labels[i]),
              ],
            ),
          );
        }),
      ),
    );

    if (selected != null) {
      setState(() => _fetchInterval = selected);
      await PreferencesService.saveFetchInterval(selected);
    }
  }

  Future<void> _showServerIntervalPicker() async {
    if (_serverConfig == null) return;

    final intervals = [30, 60, 120, 300, 600, 1800, 3600];
    final labels = [
      '30 sec', '1 min', '2 min', '5 min', '10 min', '30 min', '1 hour'
    ];

    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Server Capture Interval'),
        children: List.generate(intervals.length, (i) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, intervals[i]),
            child: Row(
              children: [
                if (intervals[i] == _serverConfig!.screenshotInterval)
                  const Icon(Icons.check, color: Color(0xFF2196F3), size: 20)
                else
                  const SizedBox(width: 20),
                const SizedBox(width: 12),
                Text(labels[i]),
              ],
            ),
          );
        }),
      ),
    );

    if (selected != null) {
      final success = await _service.updateConfig({
        'screenshot_interval': selected,
      });
      if (success) {
        _serverConfig = await _service.getConfig();
        setState(() {});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Server interval updated')),
          );
        }
      }
    }
  }

  String _formatInterval(int seconds) {
    if (seconds < 60) return '$seconds sec';
    if (seconds < 3600) return '${seconds ~/ 60} min';
    return '${seconds ~/ 3600} hour';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Connection Info
                _buildSectionHeader('Connection'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('Server IP', _serverIp),
                        const Divider(),
                        _buildInfoRow('Port', _serverPort.toString()),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Mobile App Settings
                _buildSectionHeader('Mobile App'),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Auto-Refresh'),
                        subtitle: const Text(
                            'Automatically fetch new screenshots'),
                        value: _autoRefresh,
                        onChanged: (value) async {
                          setState(() => _autoRefresh = value);
                          await PreferencesService.saveAutoRefresh(value);
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Fetch Interval'),
                        subtitle: Text(_formatInterval(_fetchInterval)),
                        trailing:
                            const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: _showIntervalPicker,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Server Settings
                if (_serverConfig != null) ...[
                  _buildSectionHeader('Desktop Server'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          title: const Text('Capture Interval'),
                          subtitle: Text(_formatInterval(
                              _serverConfig!.screenshotInterval)),
                          trailing:
                              const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: _showServerIntervalPicker,
                        ),
                        const Divider(height: 1),
                        _buildInfoTile(
                            'Image Quality',
                            '${_serverConfig!.imageQuality}%'),
                        const Divider(height: 1),
                        _buildInfoTile(
                            'Max Screenshots',
                            '${_serverConfig!.maxScreenshots}'),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // About
                _buildSectionHeader('About'),
                Card(
                  child: Column(
                    children: [
                      _buildInfoTile('App Version', '1.0.0'),
                      const Divider(height: 1),
                      _buildInfoTile('Protocol', 'HTTP (Local Wi-Fi)'),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey[400],
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildInfoTile(String title, String value) {
    return ListTile(
      title: Text(title),
      trailing: Text(
        value,
        style: TextStyle(color: Colors.grey[400]),
      ),
    );
  }
}
