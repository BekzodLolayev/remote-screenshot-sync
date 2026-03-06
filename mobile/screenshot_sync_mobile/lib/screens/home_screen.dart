import 'dart:async';
import 'package:flutter/material.dart';
import '../services/screenshot_service.dart';
import '../services/preferences_service.dart';
import '../models/server_status.dart';
import '../models/screenshot_info.dart';
import '../widgets/screenshot_viewer.dart';

/// Main screen that displays the latest screenshot from the desktop.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final ScreenshotService _service = ScreenshotService();
  ServerStatus? _status;
  List<ScreenshotInfo> _screenshots = [];
  bool _isLoading = true;
  bool _isConnected = false;
  bool _autoRefresh = true;
  int _fetchInterval = 30;
  Timer? _refreshTimer;
  int _imageKey = 0; // Used to force refresh the image

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _initialize() async {
    final ip = await PreferencesService.getServerIp();
    final port = await PreferencesService.getServerPort();
    _fetchInterval = await PreferencesService.getFetchInterval();
    _autoRefresh = await PreferencesService.getAutoRefresh();

    _service.updateConnection(ip, port);
    await _refreshData();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    if (_autoRefresh) {
      _refreshTimer = Timer.periodic(
        Duration(seconds: _fetchInterval),
        (_) => _refreshData(),
      );
    }
  }

  Future<void> _refreshData() async {
    final reachable = await _service.isServerReachable();
    if (!reachable) {
      if (mounted) {
        setState(() {
          _isConnected = false;
          _isLoading = false;
        });
      }
      return;
    }

    final status = await _service.getStatus();
    final screenshots = await _service.getScreenshots();

    if (mounted) {
      setState(() {
        _isConnected = true;
        _status = status;
        _screenshots = screenshots;
        _isLoading = false;
        _imageKey++;
      });
    }
  }

  Future<void> _takeScreenshot() async {
    final success = await _service.takeScreenshot();
    if (success) {
      await _refreshData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Screenshot captured!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to capture screenshot'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _disconnect() {
    _refreshTimer?.cancel();
    Navigator.pushReplacementNamed(context, '/connect');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshData();
      _startAutoRefresh();
    } else if (state == AppLifecycleState.paused) {
      _refreshTimer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screenshot Sync'),
        actions: [
          // Connection indicator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Icon(
              Icons.circle,
              size: 12,
              color: _isConnected ? Colors.green : Colors.red,
            ),
          ),
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh',
          ),
          // Settings
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.pushNamed(context, '/settings');
              // Reload settings when coming back
              _fetchInterval = await PreferencesService.getFetchInterval();
              _autoRefresh = await PreferencesService.getAutoRefresh();
              _startAutoRefresh();
            },
            tooltip: 'Settings',
          ),
          // Disconnect
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _disconnect,
            tooltip: 'Disconnect',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : !_isConnected
              ? _buildDisconnectedView()
              : _buildConnectedView(),
      floatingActionButton: _isConnected
          ? FloatingActionButton(
              onPressed: _takeScreenshot,
              tooltip: 'Take Screenshot Now',
              child: const Icon(Icons.camera_alt),
            )
          : null,
    );
  }

  Widget _buildDisconnectedView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'Disconnected from server',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            '${_service.serverIp}:${_service.serverPort}',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry Connection'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _disconnect,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Change Server'),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectedView() {
    return Column(
      children: [
        // Status bar
        if (_status != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFF1E1E1E),
            child: Row(
              children: [
                const Icon(Icons.desktop_windows,
                    size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_status!.hostname} | ${_status!.totalScreenshots} screenshots | Uptime: ${_status!.formattedUptime}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

        // Latest screenshot
        Expanded(
          child: _screenshots.isEmpty
              ? const Center(
                  child: Text(
                    'No screenshots yet.\nTap the camera button to capture one.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ScreenshotViewer(
                          imageUrl:
                              '${_service.latestScreenshotUrl}?t=$_imageKey',
                          title: 'Latest Screenshot',
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.network(
                      '${_service.latestScreenshotUrl}?t=$_imageKey',
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.broken_image,
                                  size: 64, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('Failed to load screenshot',
                                  style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),

        // Screenshots list
        if (_screenshots.isNotEmpty)
          Container(
            height: 100,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _screenshots.length,
              itemBuilder: (context, index) {
                final screenshot = _screenshots[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ScreenshotViewer(
                          imageUrl: _service
                              .screenshotUrl(screenshot.filename),
                          title: screenshot.formattedDate,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: 140,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: index == 0
                            ? const Color(0xFF2196F3)
                            : Colors.grey.withAlpha(75),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            _service.screenshotUrl(screenshot.filename),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Center(
                              child: Icon(Icons.broken_image,
                                  color: Colors.grey),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 2),
                              color: Colors.black54,
                              child: Text(
                                screenshot.formattedDate,
                                style: const TextStyle(
                                    fontSize: 10, color: Colors.white),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
