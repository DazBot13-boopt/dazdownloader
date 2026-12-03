package com.dazdownloader.dazdownloader

import java.net.HttpURLConnection
import java.net.URI

data class RedditRedirect(val status: Int, val location: String? = null)

object RedditLinks {
    private val post = Regex("^/(?:r/[^/]+/|user/[^/]+/)?comments/([a-zA-Z0-9]+)(?:/.*)?$")
    private val id = Regex("^/([a-zA-Z0-9]+)/?$")
    private val video = Regex("^/video/([a-zA-Z0-9]+)/?$")

    /** Resolve share links before using Reddit's extractor, which cannot
     * follow external embeds. Direct native video links use their public DASH
     * manifest so the audio track is retained instead of the silent fallback.
     */
    fun resolve(value: String, checkActive: () -> Unit = {},
        request: (String) -> RedditRedirect = ::readRedirect): String {
        if (!MediaUrls.isReddit(value)) return value
        var current = value
        repeat(6) {
            checkActive()
            val uri = URI(MediaUrls.validate(current))
            val host = uri.host.lowercase().trimEnd('.')
            val path = uri.path.orEmpty()
            val media = if (host == "v.redd.it") id.matchEntire(path)?.groupValues?.get(1)
                else if (host == "reddit.com" || host.endsWith(".reddit.com"))
                    video.matchEntire(path)?.groupValues?.get(1) else null
            if (media != null) return "https://v.redd.it/$media/DASHPlaylist.mpd"
            val postId = post.matchEntire(path)?.groupValues?.get(1)
                ?: if (host == "redd.it") id.matchEntire(path)?.groupValues?.get(1) else null
            if (postId != null) return "https://www.reddit.com/comments/$postId/"

            val response = request(current)
            checkActive()
            if (response.status in setOf(301, 302, 303, 307, 308) && response.location != null) {
                val next = uri.resolve(response.location).toString()
                if (!MediaUrls.isReddit(next)) throw MediaFailure("reddit_external",
                    "Ce lien Reddit renvoie vers un autre site. Utilise une vidéo hébergée directement sur Reddit.")
                current = MediaUrls.validate(next)
            } else if (response.status in setOf(401, 403, 429)) {
                throw RedditErrors.classify("HTTP ${response.status}")
            } else {
                throw MediaFailure("reddit_url", "Copie le lien d’une publication vidéo Reddit, pas celui d’un profil ou d’une communauté.")
            }
        }
        throw MediaFailure("reddit_url", "Ce lien Reddit redirige trop de fois. Copie le lien direct de la publication.")
    }

    private fun readRedirect(value: String): RedditRedirect {
        val connection = URI(value).toURL().openConnection() as HttpURLConnection
        try {
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 15_000
            connection.readTimeout = 20_000
            connection.setRequestProperty("User-Agent", "Loady")
            return RedditRedirect(connection.responseCode, connection.getHeaderField("Location"))
        } finally {
            connection.disconnect()
        }
    }
}

object RedditErrors {
    fun classify(message: String): MediaFailure {
        val text = message.lowercase()
        return when {
            "403" in text || "429" in text || "blocked" in text -> MediaFailure("reddit_limited",
                "Reddit refuse l’accès depuis cette connexion ou limite les requêtes. Réessaie plus tard. Ce refus ne signifie pas forcément que la publication est privée.")
            listOf("login", "authentication", "private", "quarantined", "401").any { it in text } ->
                MediaFailure("reddit_login", "Cette publication Reddit nécessite une connexion ou n’est pas accessible publiquement. Loady n’importe pas de compte Reddit.")
            "no suitable extractor" in text -> MediaFailure("reddit_external",
                "Cette publication renvoie vers un autre site. Utilise une vidéo hébergée directement sur Reddit.")
            "unsupported url" in text -> MediaFailure("reddit_url", "Utilise le lien direct d’une publication vidéo Reddit.")
            "no media" in text || "no video" in text || "no formats" in text -> MediaFailure("reddit_no_video",
                "Reddit n’a fourni aucune vidéo accessible pour cette publication.")
            else -> MediaFailure("reddit_extraction", "Reddit n’a pas fourni de vidéo exploitable. Copie le diagnostic pour identifier le blocage.")
        }
    }
}
