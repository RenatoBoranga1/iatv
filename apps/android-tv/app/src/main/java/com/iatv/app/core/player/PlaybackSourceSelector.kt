package com.iatv.app.core.player

import com.iatv.app.core.model.PlaybackSource
import com.iatv.app.core.model.PlaybackVariant
import java.net.URI
import java.time.Instant

/**
 * Maps a playback response from our own IA TV backend into a Media3 source.
 * This selector does not authenticate, refresh, decrypt or bypass expired sources.
 * It selects exactly one declared variant; a network failure does not imply an
 * entitlement to any other source. Headers are deliberately not forwarded here.
 */
data class SelectedPlaybackSource(val url: String, val mimeType: String)

object PlaybackSourceSelector {
    fun select(source: PlaybackSource, now: Instant = Instant.now()): SelectedPlaybackSource? {
        val expiry = source.expiresAt
        if (!expiry.isNullOrBlank()) {
            val instant = runCatching { Instant.parse(expiry) }.getOrNull() ?: return null
            if (!instant.isAfter(now)) return null
        }

        val candidates = source.variants.orEmpty().sortedWith(
            compareBy<PlaybackVariant> { it.priority }.thenBy { it.id }
        ).ifEmpty { listOf(PlaybackVariant("legacy", source.url, 0)) }

        val mime = when (source.protocol?.uppercase()) {
            "HLS" -> "application/x-mpegURL"
            "DASH" -> "application/dash+xml"
            "MPEG_TS" -> "video/mp2t"
            "MP4" -> "video/mp4"
            else -> source.mimeType
        }
        if (mime.isBlank()) return null

        for (candidate in candidates) {
            val url = candidate.url.trim()
            val uri = runCatching { URI(url) }.getOrNull() ?: continue
            if (uri.scheme?.lowercase() !in setOf("http", "https")) continue
            if (uri.host.isNullOrBlank() || uri.rawUserInfo != null) continue
            if (uri.rawFragment != null) continue
            return SelectedPlaybackSource(url, mime)
        }
        return null
    }
}
