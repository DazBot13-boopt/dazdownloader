package com.dazdownloader.dazdownloader

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test

class RedditLinksTest {
    @Test fun canonicalAndShortPostLinksNeedNoNetworkRedirect() {
        for (url in listOf("https://www.reddit.com/r/videos/comments/abc123/title/?share_id=test",
            "https://old.reddit.com/user/creator/comments/abc123/title/", "https://redd.it/abc123")) {
            assertEquals("https://www.reddit.com/comments/abc123/", RedditLinks.resolve(url,
                request = { throw AssertionError("Canonical post does not need a redirect request") }))
        }
    }

    @Test fun nativeVideoLinksUseTheManifestWithAudioInsteadOfTheSilentFallback() {
        for (url in listOf("https://v.redd.it/video123", "https://www.reddit.com/video/video123")) {
            assertEquals("https://v.redd.it/video123/DASHPlaylist.mpd", RedditLinks.resolve(url,
                request = { throw AssertionError("Native video ID is already known") }))
        }
    }

    @Test fun appShareLinksFollowRedditRedirectsAndDropTrackingParameters() {
        val visited = mutableListOf<String>()
        val result = RedditLinks.resolve("https://www.reddit.com/r/videos/s/shared", request = {
            visited.add(it)
            RedditRedirect(302, "/r/videos/comments/abc123/title/?share_id=test")
        })
        assertEquals(listOf("https://www.reddit.com/r/videos/s/shared"), visited)
        assertEquals("https://www.reddit.com/comments/abc123/", result)
    }

    @Test fun externalRedirectsAreRejectedBeforeContactingTheOtherSite() {
        var requests = 0
        val error = assertThrows(MediaFailure::class.java) {
            RedditLinks.resolve("https://www.reddit.com/r/videos/s/shared", request = {
                requests++
                RedditRedirect(302, "https://www.youtube.com/watch?v=test")
            })
        }
        assertEquals("reddit_external", error.code)
        assertEquals(1, requests)
    }

    @Test fun blockedRequestsAndRedirectLoopsHaveExplicitErrors() {
        assertEquals("reddit_limited", assertThrows(MediaFailure::class.java) {
            RedditLinks.resolve("https://www.reddit.com/r/videos/s/shared", request = { RedditRedirect(403) })
        }.code)
        var requests = 0
        assertEquals("reddit_url", assertThrows(MediaFailure::class.java) {
            RedditLinks.resolve("https://www.reddit.com/r/videos/s/shared", request = {
                requests++
                RedditRedirect(302, "/r/videos/s/shared")
            })
        }.code)
        assertEquals(6, requests)
    }

    @Test fun otherPlatformsKeepTheirOriginalUrls() {
        val url = "https://snapchat.com/t/example"
        assertEquals(url, RedditLinks.resolve(url, request = { throw AssertionError("Not Reddit") }))
    }

    @Test fun youtubeIsRejectedByTheNativeValidatorAndExtractedMetadata() {
        for (url in listOf("https://www.youtube.com/watch?v=test", "https://youtu.be/test",
            "https://www.youtube-nocookie.com/embed/test")) {
            assertEquals("unsupported_platform", assertThrows(MediaFailure::class.java) {
                MediaUrls.validate(url)
            }.code)
        }
        for (data in listOf(JSONObject().put("extractor_key", "Youtube"),
            JSONObject().put("webpage_url", "https://youtube.com/watch?v=test"),
            JSONObject().put("formats", JSONArray().put(JSONObject()
                .put("url", "https://video.googlevideo.com/videoplayback"))))) {
            assertEquals("unsupported_platform", assertThrows(MediaFailure::class.java) {
                MediaSourcePolicy.requireSupported(data)
            }.code)
        }
    }

    @Test fun externalVideosCannotMasqueradeAsNativeRedditMedia() {
        val data = JSONObject().put("extractor", "Reddit").put("formats", JSONArray()
            .put(JSONObject().put("url", "https://cdn.example.org/video.mp4")))
        assertEquals("reddit_external", assertThrows(MediaFailure::class.java) {
            MediaSourcePolicy.requireRedditMedia(data)
        }.code)
    }

    @Test fun redditDashVideoAndAudioArePairedIntoAnMp4() {
        val data = JSONObject().put("extractor", "Reddit").put("title", "Public Reddit video")
            .put("formats", JSONArray()
                .put(JSONObject().put("format_id", "dash-video_0").put("ext", "mp4")
                    .put("url", "https://v.redd.it/native123/DASH_720.mp4")
                    .put("width", 1280).put("height", 720).put("vcodec", "avc1").put("acodec", "none"))
                .put(JSONObject().put("format_id", "dash-audio_0").put("ext", "m4a")
                    .put("url", "https://v.redd.it/native123/DASH_AUDIO_128.mp4")
                    .put("vcodec", "none").put("acodec", "mp4a")))
        MediaSourcePolicy.requireRedditMedia(data)
        val formats = MediaCatalog.parse(data.toString()).formats
        assertEquals("dash-video_0+dash-audio_0", formats.single { it.extension == "mp4" }.selector)
        assertEquals("dash-audio_0", formats.single { it.extension == "mp3" }.selector)
    }

    @Test fun extractorSelectionKeepsRedditNativeAndPreservesTheSnapchatFix() {
        assertEquals("Reddit", MediaUrls.extractorOverride("https://www.reddit.com/comments/abc123/"))
        assertEquals("generic", MediaUrls.extractorOverride("https://v.redd.it/native123/DASHPlaylist.mpd"))
        assertEquals("generic", MediaUrls.extractorOverride("https://snapchat.com/t/example"))
        assertEquals("reddit_limited", RedditErrors.classify("HTTP Error 403: Blocked").code)
        assertEquals("reddit_login", RedditErrors.classify("Account authentication is required").code)
        assertEquals("reddit_external", RedditErrors.classify("No suitable extractor found").code)
    }
}
