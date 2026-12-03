package com.dazdownloader.dazdownloader

import org.json.JSONObject

object MediaSourcePolicy {
    // Applied again when downloading, in case a post changed after analysis.
    const val DOWNLOAD_FILTER = "!is_live & extractor_key !~= \"(?i)^(youtube|reddit)\""
    const val DEFAULT_EXTRACTORS = "default,-youtube.*,-reddit.*"

    private fun streams(data: JSONObject): List<JSONObject> {
        val formats = data.optJSONArray("formats") ?: return listOf(data)
        return (0 until formats.length()).mapNotNull { formats.optJSONObject(it) }
    }

    fun requireSupported(data: JSONObject) {
        val extractor = listOf("extractor", "extractor_key").map { data.optString(it) }
        val platform = listOf("YouTube", "Reddit").firstOrNull { name ->
            extractor.any { it.startsWith(name, ignoreCase = true) }
        } ?: (listOf("url", "webpage_url", "original_url").map { data.optString(it) } +
            streams(data).map { it.optString("url") }).firstNotNullOfOrNull(MediaUrls::excludedPlatform)
        if (platform != null) {
            throw MediaFailure("unsupported_platform", "$platform n’est pas pris en charge dans Loady.")
        }
    }
}
