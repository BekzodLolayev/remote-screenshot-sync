/// Represents the configuration received from the desktop server.
class ServerConfig {
  final int screenshotInterval;
  final int serverPort;
  final int imageQuality;
  final int maxScreenshots;
  final bool autoStart;

  ServerConfig({
    required this.screenshotInterval,
    required this.serverPort,
    required this.imageQuality,
    required this.maxScreenshots,
    required this.autoStart,
  });

  factory ServerConfig.fromJson(Map<String, dynamic> json) {
    return ServerConfig(
      screenshotInterval: json['screenshot_interval'] as int? ?? 600,
      serverPort: json['server_port'] as int? ?? 8765,
      imageQuality: json['image_quality'] as int? ?? 85,
      maxScreenshots: json['max_screenshots'] as int? ?? 50,
      autoStart: json['auto_start'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'screenshot_interval': screenshotInterval,
      'server_port': serverPort,
      'image_quality': imageQuality,
      'max_screenshots': maxScreenshots,
      'auto_start': autoStart,
    };
  }
}
