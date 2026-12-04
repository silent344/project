import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dob_app/models/news_article.dart';
import 'package:dob_app/services/news_service.dart';
import 'package:dob_app/widgets/news_summary_card.dart';

const String _sampleGoogleRss = '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0">
  <channel>
    <title>Top stories - Google News</title>
    <item>
      <title>India launches clean energy mission - Economic Times</title>
      <link>https://news.google.com/rss/articles/CBMiTest1</link>
      <guid isPermaLink="false">CBMiTest1</guid>
      <pubDate>Mon, 01 Dec 2026 12:30:00 GMT</pubDate>
      <source url="https://economictimes.indiatimes.com">Economic Times</source>
    </item>
    <item>
      <title>Flutter powers fast offline apps - TechCrunch</title>
      <link>https://news.google.com/rss/articles/CBMiTest2</link>
      <guid isPermaLink="false">CBMiTest2</guid>
      <pubDate>Mon, 01 Dec 2026 11:00:00 GMT</pubDate>
      <source url="https://techcrunch.com">TechCrunch</source>
    </item>
  </channel>
</rss>
''';

void main() {
  group('NewsArticle & NewsService', () {
    test('parses Google News RSS XML, strips trailing publisher, and roundtrips JSON',
        () {
      final parsed = NewsArticle.parseRssXml(
        _sampleGoogleRss,
        topic: NewsTopic.india,
      );

      expect(parsed.length, 2);
      expect(parsed.first.title, 'India launches clean energy mission');
      expect(parsed.first.sourceName, 'Economic Times');
      expect(parsed.first.sourceUrl, 'https://economictimes.indiatimes.com');
      expect(parsed.first.publishedAt, isNotNull);
      expect(parsed.first.topic, NewsTopic.india);

      final roundtrip = NewsArticle.fromJson(parsed.first.toJson());
      expect(roundtrip.title, parsed.first.title);
      expect(roundtrip.sourceName, 'Economic Times');
      expect(roundtrip.sourceUrl, 'https://economictimes.indiatimes.com');
      expect(roundtrip.topic, NewsTopic.india);
    });

    test('builds Google RSS and Cloudflare Web proxy URIs cleanly', () {
      final service = NewsService();
      final rssUri = service.buildGoogleNewsRssUri(
        topic: NewsTopic.technology,
        language: NewsLanguage.hindi,
      );
      expect(rssUri.host, 'news.google.com');
      expect(rssUri.path, '/rss/headlines/section/topic/TECHNOLOGY');
      expect(rssUri.queryParameters['hl'], 'hi');

      final directUri = service.resolveRequestUri(rssUri, overrideIsWeb: false);
      expect(directUri, rssUri);

      final webProxyUri = service.resolveRequestUri(rssUri, overrideIsWeb: true);
      expect(webProxyUri.path, '/api/news');
      expect(webProxyUri.queryParameters['url'], rssUri.toString());
    });

    test('fetches RSS headlines, caches offline, and handles HTML SPA fallback safely',
        () async {
      SharedPreferences.setMockInitialValues({});
      var returnHtml = false;
      final client = MockClient((request) async {
        if (returnHtml) {
          return http.Response('<!DOCTYPE html><html></html>', 200);
        }
        return http.Response(_sampleGoogleRss, 200);
      });

      final service = NewsService()..configureClientForTest(client);
      final articles = await service.fetchNews(
        topic: NewsTopic.top,
        forceRefresh: true,
      );
      expect(articles.length, 2);
      expect(service.errorMessage, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('news_cache_v1'), isNotNull);

      returnHtml = true;
      await service.fetchNews(topic: NewsTopic.sports, forceRefresh: true);
      expect(service.errorMessage, isNotNull);
    });
  });

  group('News UI Widgets', () {
    testWidgets('NewsSummaryCard displays headline and navigates to NewsScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final client = MockClient((_) async => http.Response(_sampleGoogleRss, 200));
      final service = NewsService()..configureClientForTest(client);
      await service.fetchNews(topic: NewsTopic.top, forceRefresh: true);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NewsSummaryCard(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daily News'), findsOneWidget);
      expect(
        find.text('India launches clean energy mission'),
        findsOneWidget,
      );

      await tester.tap(find.text('Daily News'));
      await tester.pumpAndSettle();

      expect(find.text('Daily News'), findsOneWidget);
      expect(find.text('Tech'), findsOneWidget);
      expect(
        find.text('Flutter powers fast offline apps'),
        findsOneWidget,
      );
    });
  });
}
