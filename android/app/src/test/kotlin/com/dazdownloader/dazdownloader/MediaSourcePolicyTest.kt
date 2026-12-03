package com.dazdownloader.dazdownloader

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test

class MediaSourcePolicyTest {
    @Test fun removedPlatformsAreRejectedByTheNativeValidator() {
        for (url in listOf("https://www.youtube.com/watch?v=test", "https://youtu.be/test",
            "https://www.youtube-nocookie.com/embed/test", "https://www.reddit.com/comments/abc123/",
            "https://www.reddit.com/r/videos/s/shared", "https://redd.it/abc123", "https://v.redd.it/native123")) {
            assertEquals(url, "unsupported_platform", assertThrows(MediaFailure::class.java) {
                MediaUrls.validate(url)
            }.code)
        }
    }

    @Test fun embedsAndDirectMediaFromRemovedPlatformsAreNotAccepted() {
        for (data in listOf(JSONObject().put("extractor_key", "Youtube"),
            JSONObject().put("extractor", "Reddit"),
            JSONObject().put("webpage_url", "https://youtube.com/watch?v=test"),
            JSONObject().put("original_url", "https://www.reddit.com/comments/abc123/"),
            JSONObject().put("formats", JSONArray().put(JSONObject()
                .put("url", "https://video.googlevideo.com/videoplayback"))),
            JSONObject().put("formats", JSONArray().put(JSONObject()
                .put("url", "https://v.redd.it/native123/DASH_720.mp4"))))) {
            assertEquals("unsupported_platform", assertThrows(MediaFailure::class.java) {
                MediaCatalog.parse(data.toString())
            }.code)
        }
    }

    @Test fun otherPlatformsAndTheSnapchatFixRemainAvailable() {
        for (url in listOf("https://www.tiktok.com/@user/video/123", "https://www.instagram.com/reel/abc",
            "https://snapchat.com/t/example", "https://x.com/user/status/123", "https://fb.watch/example",
            "https://pin.it/example", "https://www.threads.net/@user/post/abc")) {
            assertEquals(url, MediaUrls.validate(url))
            assertNull(MediaUrls.excludedPlatform(url))
        }
        assertEquals("generic", MediaUrls.extractorOverride("https://snapchat.com/t/example"))
        MediaSourcePolicy.requireSupported(JSONObject().put("extractor", "SnapchatSpotlight"))
    }
}
