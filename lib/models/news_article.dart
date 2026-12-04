import 'package:xml/xml.dart';

enum NewsTopic {
  top('Top', null),
  india('India', 'NATION'),
  world('World', 'WORLD'),
  technology('Tech', 'TECHNOLOGY'),
  business('Business', 'BUSINESS'),
  sports('Sports', 'SPORTS'),
  health('Health', 'HEALTH'),
  entertainment('Entertainment', 'ENTERTAINMENT');

  final String label;
  final String? googleTopicId;
  const NewsTopic(this.label, this.googleTopicId);

  static NewsTopic fromString(String? raw) {
    for (final t in values) {
      if (t.name == raw) return t;
    }
    return NewsTopic.top;
  }
}

enum NewsLanguage {
  english('English', 'en-IN', 'IN:en'),
  hindi('हिंदी', 'hi', 'IN:hi');

  final String label;
  final String hl;
  final String ceid;
  const NewsLanguage(this.label, this.hl, this.ceid);

  static NewsLanguage fromString(String? raw) {
    if (raw == 'hindi' || raw == 'hi') return NewsLanguage.hindi;
    return NewsLanguage.english;
  }
}

class NewsArticle {
  final String id;
  final String title;
  final String sourceName;
  final String link;
  final String? imageUrl;
  final String? sourceUrl;
  final DateTime? publishedAt;
  final NewsTopic topic;

  const NewsArticle({
    required this.id,
    required this.title,
    required this.sourceName,
    required this.link,
    this.imageUrl,
    this.sourceUrl,
    this.publishedAt,
    this.topic = NewsTopic.top,
  });

  String get timeAgoLabel {
    final dt = publishedAt;
    if (dt == null) return 'Recent';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'sourceName': sourceName,
        'link': link,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (sourceUrl != null) 'sourceUrl': sourceUrl,
        'publishedAt': publishedAt?.toIso8601String(),
        'topic': topic.name,
      };

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    return NewsArticle(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      sourceName: json['sourceName']?.toString() ?? 'Google News',
      link: json['link']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      sourceUrl: json['sourceUrl']?.toString(),
      publishedAt: DateTime.tryParse(json['publishedAt']?.toString() ?? ''),
      topic: NewsTopic.fromString(json['topic']?.toString()),
    );
  }

  static List<NewsArticle> parseRssXml(
    String xmlString, {
    NewsTopic topic = NewsTopic.top,
  }) {
    final trimmed = xmlString.trim();
    if (trimmed.isEmpty) return const [];

    final doc = XmlDocument.parse(trimmed);
    final items = doc.findAllElements('item');
    final results = <NewsArticle>[];

    for (final item in items) {
      final rawTitle = item.getElement('title')?.innerText.trim() ?? '';
      final link = item.getElement('link')?.innerText.trim() ?? '';
      final guid = item.getElement('guid')?.innerText.trim() ?? link;
      final sourceElem = item.getElement('source');
      final source = sourceElem?.innerText.trim() ?? '';
      final sourceUrl = sourceElem?.getAttribute('url')?.trim();
      final pubRaw = item.getElement('pubDate')?.innerText.trim() ?? '';
      final imageUrl = _extractImageUrl(item);

      if (rawTitle.isEmpty || link.isEmpty) continue;

      final parsedSource = source.isNotEmpty
          ? source
          : _extractTrailingSource(rawTitle) ?? 'News';
      final cleanTitle = _stripTrailingSource(rawTitle, parsedSource);

      results.add(
        NewsArticle(
          id: guid.isNotEmpty ? guid : '${link.hashCode}',
          title: cleanTitle,
          sourceName: parsedSource,
          link: link,
          imageUrl: imageUrl,
          sourceUrl: sourceUrl,
          publishedAt: parseRfc822Date(pubRaw),
          topic: topic,
        ),
      );
    }

    return results;
  }

  static String? _extractImageUrl(XmlElement item) {
    for (final child in item.childElements) {
      final local = child.name.local.toLowerCase();
      if (local == 'content' || local == 'thumbnail') {
        final url = child.getAttribute('url')?.trim() ?? '';
        if (url.startsWith('http')) return url;
      }
      if (local == 'enclosure') {
        final type = child.getAttribute('type')?.toLowerCase() ?? '';
        final url = child.getAttribute('url')?.trim() ?? '';
        if (url.startsWith('http') &&
            (type.isEmpty || type.startsWith('image/'))) {
          return url;
        }
      }
    }

    final desc = item.getElement('description')?.innerText ?? '';
    final imgMatch = RegExp(
      r'''<img[^>]+src=["'](https?://[^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(desc);
    return imgMatch?.group(1);
  }

  static String? _extractTrailingSource(String title) {
    final idx = title.lastIndexOf(' - ');
    if (idx > 0 && idx + 3 < title.length) {
      return title.substring(idx + 3).trim();
    }
    return null;
  }

  static String _stripTrailingSource(String title, String source) {
    final suffix = ' - $source';
    if (source.isNotEmpty && title.endsWith(suffix)) {
      return title.substring(0, title.length - suffix.length).trim();
    }
    return title;
  }

  static DateTime? parseRfc822Date(String raw) {
    if (raw.isEmpty) return null;
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso.toLocal();

    // Example: "Mon, 01 Dec 2026 12:30:00 GMT"
    final match = RegExp(
      r'(?:[A-Za-z]{3},\s*)?(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})',
    ).firstMatch(raw);
    if (match == null) return null;

    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };

    final day = int.tryParse(match.group(1)!) ?? 1;
    final month = months[match.group(2)!.toLowerCase()] ?? 1;
    final year = int.tryParse(match.group(3)!) ?? 2026;
    final hour = int.tryParse(match.group(4)!) ?? 0;
    final minute = int.tryParse(match.group(5)!) ?? 0;
    final second = int.tryParse(match.group(6)!) ?? 0;

    return DateTime.utc(year, month, day, hour, minute, second).toLocal();
  }
}
