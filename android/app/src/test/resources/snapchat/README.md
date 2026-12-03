# Snapchat Spotlight regression

Sanitized shapes captured on 3 December 2026 using the two public Spotlight
links supplied in the bug report. Titles and CDN URLs are replaced; signed
URLs, tracking parameters and user content are not stored here.

- `html5.json`: yt-dlp 2026.11.23 with Loady's original request options.
  The HTML5 extractor infers `IRZXSOY` from the CDN path, so MediaCatalog
  returns `no_formats` despite the resource being served as video/mp4.
- `generic.json`: the same engine with `--use-extractors generic`. JSON-LD
  supplies MP4 and the actual 540 x 960 resolution. A single stream is
  returned at the top level, without a `formats` array. The engine bundled
  with the app (2026.08.19) returns the same relevant fields.

The two videos were also downloaded as MP4 with the corrected options.
The override applies to both analysis and download; other platforms retain
the default extractor selection. Both shared links were subsequently confirmed
working in the 1.16.2 test APK on Android API 36 on 3 December 2026.
