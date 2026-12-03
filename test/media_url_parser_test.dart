import 'package:flutter_test/flutter_test.dart';

import 'package:dazdownloader/features/download/domain/media_models.dart';
import 'package:dazdownloader/features/download/domain/media_url_parser.dart';

void main() {
  test('normalizes public network URLs to HTTPS and removes fragments', () {
    expect(
      MediaUrlParser.parse('http://redd.it/abc#fragment').toString(),
      'https://redd.it/abc',
    );
    expect(MediaUrlParser.parse('https://reddit.com:9000/comments/abc'), isNull);
    expect(
      MediaUrlParser.parse('https://user:pass@reddit.com/comments/abc'),
      isNull,
    );
    expect(
      MediaUrlParser.parse('https://reddit.com.evil.example/comments/abc'),
      isNull,
    );
  });

  test('detects supported platform URLs', () {
    expect(
      MediaUrlParser.parse('https://www.reddit.com/r/test/comments/abc123/video/'),
      isNotNull,
    );
    expect(
      MediaUrlParser.platformFor(
        Uri.parse('https://www.tiktok.com/@user/video/123'),
      ),
      MediaPlatform.tiktok,
    );
    expect(
      MediaUrlParser.platformFor(Uri.parse('https://x.com/user/status/123')),
      MediaPlatform.x,
    );
    expect(
      MediaUrlParser.platformFor(
        Uri.parse('https://www.pinterest.com/pin/123/'),
      ),
      MediaPlatform.pinterest,
    );
    expect(
      MediaUrlParser.platformFor(Uri.parse('https://pin.it/abc')),
      MediaPlatform.pinterest,
    );
    expect(
      MediaUrlParser.platformFor(
        Uri.parse('https://www.threads.net/@user/post/abc'),
      ),
      MediaPlatform.threads,
    );
    expect(
      MediaUrlParser.platformFor(Uri.parse('https://threads.com/@user/post/x')),
      MediaPlatform.threads,
    );
  });

  test('rejects unsupported and malformed URLs', () {
    expect(MediaUrlParser.parse('https://example.com/video'), isNull);
    expect(MediaUrlParser.parse('not a url'), isNull);
    expect(MediaUrlParser.parse('file:///tmp/video.mp4'), isNull);
  });

  test('accepts public Reddit post and share links', () {
    for (final link in [
      'https://www.reddit.com/r/videos/comments/abc123/title/',
      'https://old.reddit.com/comments/abc123/',
      'https://www.reddit.com/r/videos/s/share123',
      'https://redd.it/abc123',
      'https://v.redd.it/native123',
    ]) {
      final uri = MediaUrlParser.parse(link);
      expect(uri, isNotNull, reason: link);
      expect(MediaUrlParser.platformFor(uri!), MediaPlatform.reddit);
    }
  });

  test('YouTube and its short and embedded links are unsupported', () {
    for (final link in [
      'https://www.youtube.com/watch?v=test',
      'https://youtu.be/test',
      'https://m.youtube.com/shorts/test',
      'https://www.youtube-nocookie.com/embed/test',
    ]) {
      expect(MediaUrlParser.parse(link), isNull, reason: link);
    }
  });

  test('each platform card opens an address Loady itself recognises', () {
    for (final platform in MediaPlatform.values) {
      expect(platform.homeUrl.scheme, 'https');
      expect(MediaUrlParser.platformFor(platform.homeUrl), platform);
    }
  });

  test('error messages name every supported platform', () {
    expect(
      supportedPlatformsLabel,
      'Reddit, TikTok, Instagram, Snapchat, X, Facebook, Pinterest ou Threads',
    );
  });
}
