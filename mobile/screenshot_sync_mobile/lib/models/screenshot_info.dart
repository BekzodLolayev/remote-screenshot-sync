/// Represents metadata about a screenshot from the server.
class ScreenshotInfo {
  final String filename;
  final int sizeBytes;
  final String createdAt;
  final String url;

  ScreenshotInfo({
    required this.filename,
    required this.sizeBytes,
    required this.createdAt,
    required this.url,
  });

  factory ScreenshotInfo.fromJson(Map<String, dynamic> json) {
    return ScreenshotInfo(
      filename: json['filename'] as String? ?? '',
      sizeBytes: json['size_bytes'] as int? ?? 0,
      createdAt: json['created_at'] as String? ?? '',
      url: json['url'] as String? ?? '',
    );
  }

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get formattedDate {
    try {
      final date = DateTime.parse(createdAt);
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
    } catch (_) {
      return createdAt;
    }
  }
}
