class Quiz {
  const Quiz({
    required this.id,
    required this.title,
    this.subtitle,
    this.meta,
    this.sheetMeta,
    this.masteredPercent,
    this.progressPercent,
    this.isRecent = false,
    this.isPrimaryFeatured = false,
  });

  final String id;
  final String title;

  /// Lightweight display metadata; the full quiz content is loaded separately.
  final String? subtitle;
  final String? meta;
  final String? sheetMeta;
  final int? masteredPercent;
  final int? progressPercent;
  final bool isRecent;
  final bool isPrimaryFeatured;
}
