import '../core/constants/api_config.dart';

class FlashNewsItem {
  final String id;
  String text;
  int order;
  String type;
  bool isActive;
  String linkTarget;
  String? url;

  FlashNewsItem({
    required this.id,
    required this.text,
    this.order = 0,
    this.type = "Text Only",
    this.isActive = true,
    this.linkTarget = "New Tab",
    this.url,
  });

  factory FlashNewsItem.fromJson(Map<String, dynamic> json) {
    final rawOrder = json['order'] ?? json['sort_order'] ?? json['priority'] ?? 0;
    final parsedOrder =
        rawOrder is int ? rawOrder : int.tryParse(rawOrder.toString()) ?? 0;
    final rawUrl = _pickNullable(json, [
      'file_path',
      'url',
      'link',
      'redirect_url',
      'pdf_url',
      'file_url',
      'document_url',
      'attachment',
      'file',
      'pdf',
      'document',
      'media_url',
    ]);
    final url = rawUrl == null
        ? null
        : (rawUrl.startsWith('http://') || rawUrl.startsWith('https://'))
            ? rawUrl
            : '${ApiConfig.siteUrl}/${rawUrl.startsWith('/') ? rawUrl.substring(1) : rawUrl}';
    final rawType = _pick(json, ['type', 'display_type'], fallback: '');

    return FlashNewsItem(
      id: (json['id'] ?? json['flash_id'] ?? '').toString(),
      text: _pick(
        json,
        ['text', 'title', 'message', 'announcement', 'content', 'description'],
        fallback: '',
      ),
      order: parsedOrder,
      type: rawType.isNotEmpty
          ? rawType
          : (url != null ? 'With Link' : 'Text Only'),
      isActive: _resolveActive(json['status'] ?? json['is_active']),
      linkTarget: _resolveLinkTarget(
        json['link_target'] ?? json['target'] ?? json['open_in_new_tab'],
      ),
      url: url,
    );
  }

  static String _resolveLinkTarget(dynamic raw) {
    if (raw == null) return 'New Tab';
    if (raw is bool) return raw ? 'New Tab' : 'Same Tab';
    if (raw is num) return raw == 1 ? 'New Tab' : 'Same Tab';
    final s = raw.toString().trim().toLowerCase();
    if (s.isEmpty) return 'New Tab';
    if (s == 'same tab' || s == 'same_tab' || s == '_self' || s == 'false' || s == '0') {
      return 'Same Tab';
    }
    return 'New Tab';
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

  static bool _resolveActive(dynamic raw) {
    if (raw == null) return true;
    if (raw is bool) return raw;
    final s = raw.toString().trim().toLowerCase();
    if (s == '0' || s == 'false' || s == 'inactive' || s == 'draft') {
      return false;
    }
    return true;
  }
}
