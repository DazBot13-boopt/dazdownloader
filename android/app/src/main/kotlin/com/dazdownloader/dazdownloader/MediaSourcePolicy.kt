package com.dazdownloader.dazdownloader

import org.json.JSONObject
import java.net.URI

object MediaSourcePolicy {
    // Applied again when downloading, in case a post changed after analysis.
    const val DOWNLOAD_FILTER = "!is_live & extractor_key !~= \"(?i)^youtube\""
    const val DEFAULT_EXTRACTORS = "default,-youtube.*"

    private fun streams(data: JSONObject): List<JSONObject> {
        val formats = data.optJSONArray("formats") ?: return listOf(data)
        return (0 until formats.length()).mapNotNull { formats.optJSONObject(it) }
    }

    fun requireSupported(data: JSONObject) {
        val youtube = listOf("extractor", "extractor_key").any {
            data.optString(it).startsWith("youtube", ignoreCase = true)
        } || listOf("url", "webpage_url", "original_url").any {
            MediaUrls.isYouTube(data.optString(it))
        } || streams(data).any { MediaUrls.isYouTube(it.optString("url")) }
        if (youtube) throw MediaFailure("unsupported_platform", "YouTube n’est plus pris en charge dans Loady.")
    }

    fun requireRedditMedia(data: JSONObject) {
        requireSupported(data)
        if (streams(data).any {
                val url = it.optString("url")
                url.isNotBlank() && (!MediaUrls.isRedditMedia(url) ||
                    runCatching { URI(url).scheme != "https" }.getOrDefault(true))
            }) {
            throw MediaFailure("reddit_external", "Cette publication renvoie vers un autre site. Utilise une vidéo hébergée directement sur Reddit.")
        }
    }
}
