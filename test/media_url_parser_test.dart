import 'package:flutter_test/flutter_test.dart';

import 'package:dazdownloader/features/download/domain/media_models.dart';
import 'package:dazdownloader/features/download/domain/media_url_parser.dart';

void main() {
  test('normalizes public network URLs to HTTPS and removes fragments', () {
    expect(
      MediaUrlParser.parse('http://vm.tiktok.com/abc#fragment').toString(),
      'https://vm.tiktok.com/abc',
    );
    expect(MediaUrlParser.parse('https://tiktok.com:9000/video/abc'), isNull);
    expect(
      MediaUrlParser.parse('https://user:pass@tiktok.com/video/abc'),
      isNull,
    );
    expect(
      MediaUrlParser.parse('https://tiktok.com.evil.example/video/abc'),
      isNull,
    );
  });

  test('detects supported platform URLs', () {
    expect(
      MediaUrlParser.parse('https://www.tiktok.com/@user/video/12345'),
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

  test('rejects Reddit post, share and native video links', () {
    for (final link in [
      'https://www.reddit.com/r/videos/comments/abc123/title/',
      'https://old.reddit.com/comments/abc123/',
      'https://www.reddit.com/r/videos/s/share123',
      'https://redd.it/abc123',
      'https://v.redd.it/native123',
    ]) {
      expect(MediaUrlParser.parse(link), isNull, reason: link);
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
      'TikTok, Instagram, Snapchat, X, Facebook, Pinterest ou Threads',
    );
  });
}
