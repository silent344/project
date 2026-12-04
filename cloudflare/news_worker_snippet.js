/**
 * Add this `/api/news` handler to your Cloudflare Worker script so the Flutter
 * Web build on `workers.dev` can fetch Google News RSS without browser CORS issues.
 *
 * Example Worker `fetch(request, env)` entry point:
 */
export default {
  async fetch(request, env) {
    const reqUrl = new URL(request.url);

    if (reqUrl.pathname === '/api/news') {
      if (request.method === 'OPTIONS') {
        return new Response(null, {
          headers: {
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Methods': 'GET, OPTIONS',
            'Access-Control-Allow-Headers': 'Content-Type',
          },
        });
      }

      const feedUrl = reqUrl.searchParams.get('url');
      if (!feedUrl || !feedUrl.startsWith('https://news.google.com/rss')) {
        return new Response('Only https://news.google.com/rss URLs are allowed.', {
          status: 400,
          headers: { 'Access-Control-Allow-Origin': '*' },
        });
      }

      const upstream = await fetch(feedUrl, {
        headers: {
          'User-Agent': 'Mozilla/5.0 (compatible; SpecialRemainderRSS/1.0)',
          'Accept': 'application/rss+xml, application/xml, text/xml',
        },
        cf: { cacheTtl: 600, cacheEverything: true },
      });

      const body = await upstream.text();
      return new Response(body, {
        status: upstream.status,
        headers: {
          'Content-Type': 'application/xml; charset=utf-8',
          'Access-Control-Allow-Origin': '*',
          'Cache-Control': 'public, max-age=300',
        },
      });
    }

    // Serve static Flutter Web build assets (`build/web`)
    return env.ASSETS.fetch(request);
  },
};
