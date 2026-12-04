import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/news_article.dart';
import '../services/news_service.dart';
import '../services/voice_assistant_service.dart';
import '../widgets/app_background.dart';
import '../widgets/family_scope.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  static const Color _cobaltBlue = Color(0xFF1A56DB);
  static const Color _deepBlue = Color(0xFF1E3A8A);
  static const Color _softIceBlue = Color(0xFFEFF6FF);
  static const Color _borderBlue = Color(0xFFD6E4FA);
  static const Color _inkDark = Color(0xFF0F172A);

  final NewsService _newsService = NewsService();
  final TextEditingController _searchController = TextEditingController();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _newsService.initialize();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    FocusScope.of(context).unfocus();
    await _newsService.fetchNews(
      topic: _newsService.activeTopic,
      query: query,
      forceRefresh: true,
    );
  }

  Future<void> _openArticle(NewsArticle article) async {
    final uri = Uri.tryParse(article.link);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open article link.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _speakHeadlines(List<NewsArticle> articles) async {
    if (articles.isEmpty) return;
    final voice = VoiceAssistantService();
    if (_isSpeaking) {
      await voice.stop();
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }

    final top = articles.take(5).toList();
    final script = top
        .asMap()
        .entries
        .map((e) => 'Headline ${e.key + 1}: ${e.value.title}.')
        .join(' ');

    final settings = FamilyScope.read(context).voiceSettings;
    setState(() => _isSpeaking = true);
    await voice.speakAnnouncement(script, settings: settings, force: true);
    if (mounted) setState(() => _isSpeaking = false);
  }

  Future<void> _speakSingleHeadline(NewsArticle article) async {
    final settings = FamilyScope.read(context).voiceSettings;
    setState(() => _isSpeaking = true);
    await VoiceAssistantService().speakAnnouncement(
      '${article.sourceName} reports: ${article.title}.',
      settings: settings,
      force: true,
    );
    if (mounted) setState(() => _isSpeaking = false);
  }

  Future<void> _showProxyDialog() async {
    final controller = TextEditingController(text: _newsService.webProxyUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Web News Proxy (Cloudflare)',
          style: TextStyle(fontSize: 17, color: _inkDark),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Android fetches Google News RSS directly. On Web browsers, requests pass through your Cloudflare Worker route (default: /api/news).',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              style: const TextStyle(fontSize: 13.5, color: _inkDark),
              decoration: InputDecoration(
                labelText: 'Proxy Path or Full URL',
                hintText: '/api/news',
                filled: true,
                fillColor: _softIceBlue,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _cobaltBlue),
            onPressed: () async {
              await _newsService.setWebProxyUrl(controller.text);
              if (ctx.mounted) Navigator.pop(ctx);
              await _newsService.fetchNews(forceRefresh: true);
            },
            child: const Text('Save & Retry'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      assetPath: 'assets/images/news_bg.jpg',
      fallbackColor: const Color(0xFFEAF2FC),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: _inkDark,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          titleSpacing: 0,
          title: const Row(
            children: [
              Icon(
                Icons.newspaper_rounded,
                color: _cobaltBlue,
                size: 24,
              ),
              SizedBox(width: 8),
              Text(
                'Daily News',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _inkDark,
                ),
              ),
            ],
          ),
          actions: [
            ListenableBuilder(
              listenable: _newsService,
              builder: (context, _) {
                final isHindi = _newsService.language == NewsLanguage.hindi;
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: TextButton(
                    onPressed: () => _newsService.setLanguage(
                      isHindi ? NewsLanguage.english : NewsLanguage.hindi,
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.9),
                      foregroundColor: _cobaltBlue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: _borderBlue),
                      ),
                    ),
                    child: Text(
                      isHindi ? 'EN' : 'हिंदी',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
            ListenableBuilder(
              listenable: _newsService,
              builder: (context, _) {
                final articles = _newsService.articles;
                if (articles.isEmpty) return const SizedBox.shrink();
                return IconButton(
                  icon: Icon(
                    _isSpeaking
                        ? Icons.stop_circle_outlined
                        : Icons.record_voice_over_rounded,
                    color: _cobaltBlue,
                  ),
                  tooltip: _isSpeaking ? 'Stop Reading' : 'Read Top 5 Headlines',
                  onPressed: () => _speakHeadlines(articles),
                );
              },
            ),
            if (kIsWeb)
              IconButton(
                icon: const Icon(
                  Icons.settings_ethernet_rounded,
                  color: Color(0xFF475569),
                ),
                tooltip: 'Web Proxy Settings',
                onPressed: _showProxyDialog,
              ),
          ],
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _newsService,
            builder: (context, _) {
              final articles = _newsService.articles;
              return Column(
                children: [
                  // Search + Category Chips
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      children: [
                        _buildSearchBar(),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: NewsTopic.values.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final topic = NewsTopic.values[index];
                              final selected =
                                  _newsService.activeTopic == topic &&
                                      (_newsService.lastQuery == null ||
                                          _newsService.lastQuery!.isEmpty);
                              return ChoiceChip(
                                label: Text(
                                  topic.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: selected ? Colors.white : _inkDark,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: _cobaltBlue,
                                backgroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                side: BorderSide(
                                  color: selected ? _cobaltBlue : _borderBlue,
                                ),
                                showCheckmark: false,
                                onSelected: (_) {
                                  _searchController.clear();
                                  _newsService.fetchNews(
                                    topic: topic,
                                    query: '',
                                    forceRefresh: true,
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_newsService.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.redAccent.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _newsService.errorMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                            ),
                            if (kIsWeb)
                              TextButton(
                                onPressed: _showProxyDialog,
                                child: const Text('Setup'),
                              ),
                          ],
                        ),
                      ),
                    ),

                  Expanded(
                    child: RefreshIndicator(
                      color: _cobaltBlue,
                      onRefresh: () => _newsService.fetchNews(
                        topic: _newsService.activeTopic,
                        query: _searchController.text,
                        forceRefresh: true,
                      ),
                      child: _newsService.isLoading && articles.isEmpty
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: _cobaltBlue,
                              ),
                            )
                          : articles.isEmpty
                              ? ListView(
                                  padding: const EdgeInsets.all(32),
                                  children: const [
                                    SizedBox(height: 40),
                                    Icon(
                                      Icons.newspaper_rounded,
                                      size: 48,
                                      color: _cobaltBlue,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'No headlines loaded yet.\nPull down to refresh or search a topic.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: Color(0xFF475569),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                  itemCount: articles.length,
                                  itemBuilder: (context, index) {
                                    return _buildArticleCard(articles[index]);
                                  },
                                ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderBlue),
        boxShadow: [
          BoxShadow(
            color: _cobaltBlue.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onSubmitted: _runSearch,
        style: const TextStyle(color: _inkDark, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search Google News (e.g. Cricket, AI, India)...',
          hintStyle: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF94A3B8),
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _cobaltBlue,
            size: 20,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _searchController.text.isNotEmpty
                  ? Icons.arrow_forward_rounded
                  : Icons.refresh_rounded,
              size: 19,
              color: _cobaltBlue,
            ),
            onPressed: () => _runSearch(_searchController.text),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildArticleCard(NewsArticle article) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _cobaltBlue.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE2ECFC)),
        ),
        child: InkWell(
          onTap: () => _openArticle(article),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLeftVisual(article),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _softIceBlue,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                article.sourceName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _cobaltBlue,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            article.timeAgoLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => _speakSingleHeadline(article),
                            icon: const Icon(
                              Icons.volume_up_outlined,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                            tooltip: 'Listen to headline',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        article.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _inkDark,
                          height: 1.32,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'Read full story',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _cobaltBlue,
                            ),
                          ),
                          SizedBox(width: 3),
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 12.5,
                            color: _cobaltBlue,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeftVisual(NewsArticle article) {
    final fallback = _buildTopicTile(article);
    final url = article.imageUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 84,
        height: 98,
        child: url != null && url.isNotEmpty
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }

  Widget _buildTopicTile(NewsArticle article) {
    final colors = _topicGradient(article.topic);
    final icon = _topicIcon(article.topic);
    final initial = article.sourceName.trim().isNotEmpty
        ? article.sourceName.trim()[0].toUpperCase()
        : 'N';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -12,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
          ),
          Center(
            child: Icon(
              icon,
              color: Colors.white.withValues(alpha: 0.95),
              size: 30,
            ),
          ),
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Color> _topicGradient(NewsTopic topic) {
    switch (topic) {
      case NewsTopic.sports:
        return const [Color(0xFF1D4ED8), Color(0xFF0EA5E9)];
      case NewsTopic.technology:
        return const [Color(0xFF2563EB), Color(0xFF4F46E5)];
      case NewsTopic.business:
        return const [Color(0xFF0F766E), Color(0xFF1D4ED8)];
      case NewsTopic.health:
        return const [Color(0xFF0284C7), Color(0xFF0D9488)];
      case NewsTopic.entertainment:
        return const [Color(0xFF4338CA), Color(0xFF2563EB)];
      case NewsTopic.world:
      case NewsTopic.india:
      case NewsTopic.top:
        return const [Color(0xFF2563EB), _deepBlue];
    }
  }

  IconData _topicIcon(NewsTopic topic) {
    switch (topic) {
      case NewsTopic.sports:
        return Icons.sports_cricket_rounded;
      case NewsTopic.technology:
        return Icons.memory_rounded;
      case NewsTopic.business:
        return Icons.trending_up_rounded;
      case NewsTopic.health:
        return Icons.health_and_safety_rounded;
      case NewsTopic.entertainment:
        return Icons.movie_creation_rounded;
      case NewsTopic.world:
        return Icons.public_rounded;
      case NewsTopic.india:
        return Icons.location_city_rounded;
      case NewsTopic.top:
        return Icons.newspaper_rounded;
    }
  }
}
