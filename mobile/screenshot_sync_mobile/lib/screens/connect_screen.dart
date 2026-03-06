import 'package:flutter/material.dart';
import '../services/screenshot_service.dart';
import '../services/preferences_service.dart';

/// Screen for connecting to the desktop server.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final _ipController = TextEditingController();
  final _portController = TextEditingController(text: '8765');
  final _service = ScreenshotService();
  bool _isConnecting = false;
  bool _isScanning = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _discoveredServers = [];

  @override
  void initState() {
    super.initState();
    _loadSavedConnection();
  }

  Future<void> _loadSavedConnection() async {
    final ip = await PreferencesService.getServerIp();
    final port = await PreferencesService.getServerPort();
    if (ip.isNotEmpty) {
      setState(() {
        _ipController.text = ip;
        _portController.text = port.toString();
      });
    }
  }

  Future<void> _connect() async {
    final ip = _ipController.text.trim();
    final portText = _portController.text.trim();

    if (ip.isEmpty) {
      setState(() => _errorMessage = 'Please enter an IP address');
      return;
    }

    final port = int.tryParse(portText);
    if (port == null || port < 1024 || port > 65535) {
      setState(() => _errorMessage = 'Please enter a valid port (1024-65535)');
      return;
    }

    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    _service.updateConnection(ip, port);
    final reachable = await _service.isServerReachable();

    if (reachable) {
      await PreferencesService.saveConnection(ip, port);
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      }
    } else {
      setState(() {
        _isConnecting = false;
        _errorMessage =
            'Could not connect to server at $ip:$port.\nMake sure the desktop app is running and both devices are on the same Wi-Fi network.';
      });
    }
  }

  Future<void> _scanNetwork() async {
    setState(() {
      _isScanning = true;
      _discoveredServers = [];
      _errorMessage = null;
    });

    final port = int.tryParse(_portController.text.trim()) ?? 8765;
    final servers = await _service.discoverServers(port: port);

    setState(() {
      _isScanning = false;
      _discoveredServers = servers;
      if (servers.isEmpty) {
        _errorMessage =
            'No servers found on the local network.\nMake sure the desktop app is running.';
      }
    });
  }

  void _selectServer(Map<String, dynamic> server) {
    setState(() {
      _ipController.text = server['ip'] as String;
      _portController.text = (server['port'] as int).toString();
    });
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo / Title
                const Icon(
                  Icons.screenshot_monitor,
                  size: 80,
                  color: Color(0xFF2196F3),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Screenshot Sync',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Connect to your desktop to view screenshots',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[400],
                  ),
                ),
                const SizedBox(height: 40),

                // IP Address input
                TextField(
                  controller: _ipController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Server IP Address',
                    hintText: '192.168.1.100',
                    prefixIcon: const Icon(Icons.computer),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 16),

                // Port input
                TextField(
                  controller: _portController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Port',
                    hintText: '8765',
                    prefixIcon: const Icon(Icons.settings_ethernet),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 24),

                // Connect button
                ElevatedButton.icon(
                  onPressed: _isConnecting ? null : _connect,
                  icon: _isConnecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.link),
                  label: Text(_isConnecting ? 'Connecting...' : 'Connect'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: const Color(0xFF2196F3),
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),

                // Auto-discover button
                OutlinedButton.icon(
                  onPressed: _isScanning ? null : _scanNetwork,
                  icon: _isScanning
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_find),
                  label: Text(
                      _isScanning ? 'Scanning network...' : 'Auto-Discover'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                // Error message
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.withAlpha(75)),
                    ),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    ),
                  ),
                ],

                // Discovered servers
                if (_discoveredServers.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Discovered Servers:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._discoveredServers.map(
                    (server) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.desktop_windows,
                            color: Color(0xFF2196F3)),
                        title: Text(server['hostname'] as String),
                        subtitle: Text(
                            '${server['ip']}:${server['port']}'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () => _selectServer(server),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
