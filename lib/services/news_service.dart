import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/news_article.dart';

class NewsService extends ChangeNotifier {
  static final NewsService _instance = NewsService._internal();
  factory NewsService() => _instance;
  NewsService._internal();

  static const String _cacheKey = 'news_cache_v1';
  static const String _langKey = 'news_language_v1';
  static const String _proxyUrlKey = 'news_web_proxy_url_v1';
  static const String defaultWebProxyPath = '/api/news';
  static const Duration cacheTtl = Duration(minutes: 20);

  http.Client _client = http.Client();
  List<NewsArticle> _articles = const [];
  NewsTopic _activeTopic = NewsTopic.top;
  NewsLanguage _language = NewsLanguage.english;
  String _webProxyUrl = defaultWebProxyPath;
  DateTime? _lastFetchedAt;
  String? _lastQuery;
  bool _isLoading = false;
  String? _errorMessage;
  bool _initialized = false;

  List<NewsArticle> get articles => List.unmodifiable(_articles);
  NewsTopic get activeTopic => _activeTopic;
  NewsLanguage get language => _language;
  String get webProxyUrl => _webProxyUrl;
  DateTime? get lastFetchedAt => _lastFetchedAt;
  String? get lastQuery => _lastQuery;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  @visibleForTesting
  void configureClientForTest(http.Client client) {
    _client = client;
  }

  Uri buildGoogleNewsRssUri({
    required NewsTopic topic,
    required NewsLanguage language,
    String query = '',
  }) {
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      return Uri.https('news.google.com', '/rss/search', {
        'q': trimmed,
        'hl': language.hl,
        'gl': 'IN',
        'ceid': language.ceid,
      });
    }

    if (topic.googleTopicId != null) {
      return Uri.https(
        'news.google.com',
        '/rss/headlines/section/topic/${topic.googleTopicId}',
        {
          'hl': language.hl,
          'gl': 'IN',
          'ceid': language.ceid,
        },
      );
    }

    return Uri.https('news.google.com', '/rss', {
      'hl': language.hl,
      'gl': 'IN',
      'ceid': language.ceid,
    });
  }

  Uri resolveRequestUri(Uri googleRssUri, {bool? overrideIsWeb}) {
    final useWebProxy = overrideIsWeb ?? kIsWeb;
    if (!useWebProxy) return googleRssUri;

    final base = _webProxyUrl.trim().isEmpty
        ? defaultWebProxyPath
        : _webProxyUrl.trim();
    final parsed = Uri.parse(base);
    final mergedParams = <String, String>{
      ...parsed.queryParameters,
      'url': googleRssUri.toString(),
    };
    return parsed.replace(queryParameters: mergedParams);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _loadPrefsAndCache();
    final stale = _lastFetchedAt == null ||
        DateTime.now().difference(_lastFetchedAt!) > cacheTtl;
    if (_articles.isEmpty || stale) {
      await fetchNews(topic: _activeTopic, forceRefresh: false);
    }
  }

  Future<void> _loadPrefsAndCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _language = NewsLanguage.fromString(prefs.getString(_langKey));
      final savedProxy = prefs.getString(_proxyUrlKey);
      if (savedProxy != null && savedProxy.trim().isNotEmpty) {
        _webProxyUrl = savedProxy.trim();
      }

      final rawCache = prefs.getString(_cacheKey);
      if (rawCache != null && rawCache.trim().isNotEmpty) {
        final decoded = jsonDecode(rawCache) as Map<String, dynamic>;
        final rawList = decoded['articles'] as List<dynamic>? ?? const [];
        _articles = rawList
            .whereType<Map<String, dynamic>>()
            .map(NewsArticle.fromJson)
            .toList();
        _activeTopic = NewsTopic.fromString(decoded['topic']?.toString());
        _lastFetchedAt = DateTime.tryParse(
          decoded['fetchedAt']?.toString() ?? '',
        );
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode({
          'topic': _activeTopic.name,
          'fetchedAt': _lastFetchedAt?.toIso8601String(),
          'articles': _articles.map((a) => a.toJson()).toList(),
        }),
      );
    } catch (_) {}
  }

  Future<void> setLanguage(NewsLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_langKey, lang.name);
    } catch (_) {}
    await fetchNews(
      topic: _activeTopic,
      query: _lastQuery ?? '',
      forceRefresh: true,
    );
  }

  Future<void> setWebProxyUrl(String url) async {
    final cleaned = url.trim().isEmpty ? defaultWebProxyPath : url.trim();
    _webProxyUrl = cleaned;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_proxyUrlKey, cleaned);
    } catch (_) {}
    notifyListeners();
  }

  Future<List<NewsArticle>> fetchNews({
    NewsTopic? topic,
    String query = '',
    bool forceRefresh = true,
  }) async {
    final effectiveTopic = topic ?? _activeTopic;
    final cleanQuery = query.trim();

    if (!forceRefresh &&
        cleanQuery.isEmpty &&
        effectiveTopic == _activeTopic &&
        _articles.isNotEmpty &&
        _lastFetchedAt != null &&
        DateTime.now().difference(_lastFetchedAt!) <= cacheTtl) {
      return _articles;
    }

    _activeTopic = effectiveTopic;
    _lastQuery = cleanQuery.isEmpty ? null : cleanQuery;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final googleUri = buildGoogleNewsRssUri(
        topic: effectiveTopic,
        language: _language,
        query: cleanQuery,
      );
      final targetUri = resolveRequestUri(googleUri);

      final response = await _client.get(
        targetUri,
        headers: const {
          'Accept': 'application/rss+xml, application/xml, text/xml;q=0.9',
        },
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      // Guard against SPA static fallback returning index.html on workers.dev
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (!body.contains('<rss') && !body.contains('<channel>')) {
        throw const FormatException('non_rss_response');
      }

      final parsed = NewsArticle.parseRssXml(body, topic: effectiveTopic);
      _articles = parsed;
      _lastFetchedAt = DateTime.now();
      _errorMessage = null;

      if (cleanQuery.isEmpty) {
        await _saveCache();
      }
      return _articles;
    } on FormatException {
      _errorMessage = kIsWeb
          ? 'Cloudflare Worker "/api/news" route returned HTML instead of RSS. Deploy the Worker news proxy snippet first.'
          : 'Could not read the Google News RSS feed.';
      return _articles;
    } catch (e) {
      _errorMessage = kIsWeb
          ? 'Unable to load Web news via "$_webProxyUrl". Check your Cloudflare Worker route or try Android APK.'
          : 'Could not refresh news right now. Check your internet connection.';
      return _articles;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
