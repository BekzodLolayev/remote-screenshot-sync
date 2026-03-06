/// Represents the status information from the desktop server.
class ServerStatus {
  final String status;
  final String hostname;
  final String platform;
  final String ipAddress;
  final int port;
  final int screenshotInterval;
  final int totalScreenshots;
  final int uptimeSeconds;

  ServerStatus({
    required this.status,
    required this.hostname,
    required this.platform,
    required this.ipAddress,
    required this.port,
    required this.screenshotInterval,
    required this.totalScreenshots,
    required this.uptimeSeconds,
  });

  factory ServerStatus.fromJson(Map<String, dynamic> json) {
    return ServerStatus(
      status: json['status'] as String? ?? 'unknown',
      hostname: json['hostname'] as String? ?? 'unknown',
      platform: json['platform'] as String? ?? 'unknown',
      ipAddress: json['ip_address'] as String? ?? 'unknown',
      port: json['port'] as int? ?? 8765,
      screenshotInterval: json['screenshot_interval'] as int? ?? 600,
      totalScreenshots: json['total_screenshots'] as int? ?? 0,
      uptimeSeconds: json['uptime_seconds'] as int? ?? 0,
    );
  }

  String get formattedUptime {
    final hours = uptimeSeconds ~/ 3600;
    final minutes = (uptimeSeconds % 3600) ~/ 60;
    final seconds = uptimeSeconds % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }
}
