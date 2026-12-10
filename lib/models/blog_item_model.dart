import '../core/constants/api_config.dart';

class BlogItem {
  final String id;
  String title;
  String author;
  String date;
  String status; // "Active", "Draft", "Inactive"
  String? imagePath;
  String? description;

  bool get isActive => status.trim().toLowerCase() == 'active';
  set isActive(bool val) => status = val ? 'Active' : 'Inactive';

  BlogItem({
    required this.id,
    required this.title,
    required this.author,
    required this.date,
    bool isActive = true,
    String? status,
    this.imagePath,
    this.description,
  }) : status = status ?? (isActive ? 'Active' : 'Inactive');

  factory BlogItem.fromJson(Map<String, dynamic> json) {
    final authorRaw = json['author'];
    String author = '';
    if (authorRaw is Map) {
      author = (authorRaw['full_name'] ?? authorRaw['name'] ?? '').toString();
    } else if (authorRaw != null) {
      author = authorRaw.toString();
    }
    if (author.trim().isEmpty || author.trim().toLowerCase() == 'null') {
      author = _pick(json, ['writer', 'author_name', 'created_by', 'user_name'],
          fallback: 'Admin');
    }

    final rawDesc = _pickNullable(
      json,
      ['description', 'short_description', 'content', 'body'],
    );
    return BlogItem(
      id: (json['id'] ?? json['blog_id'] ?? '').toString(),
      title: _pick(json, ['title', 'heading', 'name'], fallback: 'Untitled'),
      author: author,
      date: _formatDate(
          (json['created_at'] ?? json['published_at'] ?? json['date'] ?? '')
              .toString()),
      status: _resolveStatus(json['status'] ?? json['is_active']),
      imagePath: _normalizeImage(json['image_url'] ??
          json['cover_image'] ??
          json['thumb_image'] ??
          json['thumbnail'] ??
          json['image'] ??
          json['banner']),
      description: rawDesc != null ? stripHtml(rawDesc) : null,
    );
  }

  /// Strips HTML tags and common entities so rich-text API content renders cleanly in plain TextFields.
  static String stripHtml(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    var text = raw;
    text = text.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    text = text.replaceAll(
      RegExp(r'</(p|div|li|h[1-6]|tr)>', caseSensitive: false),
      '\n',
    );
    text = text.replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ');
    text = text.replaceAll(RegExp(r'<[^>]*>'), '');
    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'");
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }

  static String _pick(
    Map<String, dynamic> json,
    List<String> keys, {
    required String fallback,
  }) {
    for (final k in keys) {
      final s = json[k]?.toString().trim() ?? '';
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    }
    return fallback;
  }

  static String? _pickNullable(Map<String, dynamic> json, List<String> keys) {
    for (final k in keys) {
      final s = json[k]?.toString().trim() ?? '';
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    }
    return null;
  }

  static String? _normalizeImage(dynamic raw) {
    var path = raw?.toString().trim() ?? '';
    if (path.isEmpty || path.toLowerCase() == 'null') return null;
    if (path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('assets/')) {
      return path;
    }
    if (path.startsWith('/')) path = path.substring(1);
    return '${ApiConfig.siteUrl}/$path';
  }

  static String _resolveStatus(dynamic raw) {
    if (raw == null) return 'Active';
    if (raw is bool) return raw ? 'Active' : 'Inactive';
    final s = raw.toString().trim().toLowerCase();
    if (s == '2' || s == 'draft') return 'Draft';
    if (s == '0' || s == 'false' || s == 'inactive') return 'Inactive';
    return 'Active';
  }

  static String _formatDate(String raw) {
    if (raw.trim().isEmpty || raw.trim().toLowerCase() == 'null') return '--';
    final dt = DateTime.tryParse(raw.trim());
    if (dt == null) return raw;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    return '$day ${months[local.month - 1]}, ${local.year}';
  }
}
