package com.iatv.app

import com.iatv.app.core.model.PlaybackSource
import com.iatv.app.core.model.PlaybackVariant
import com.iatv.app.core.player.PlaybackSourceSelector
import org.junit.Assert.*
import org.junit.Test
import java.time.Instant

class PlaybackSourceSelectorTest {
    @Test fun deserializesLegacyBackendResponseWithoutOptionalFields() {
        val response = com.google.gson.Gson().fromJson(
            """{"contentId":"demo","url":"https://media.example.test/video.mp4","mimeType":"video/mp4","isLive":false,"demo":true}""",
            PlaybackSource::class.java
        )
        assertEquals("https://media.example.test/video.mp4", PlaybackSourceSelector.select(response)?.url)
    }

    @Test fun deserializesVariantContractAndPreservesSignedQuery() {
        val response = com.google.gson.Gson().fromJson(
            """{"contentId":"demo","url":"https://media.example.test/legacy.mp4","mimeType":"video/mp4","isLive":true,"live":true,"demo":true,"protocol":"HLS","variants":[{"id":"main","url":"https://media.example.test/live.m3u8?signature=test%2Bvalue&part=1","priority":0}],"expiresAt":"2026-12-01T00:00:00Z"}""",
            PlaybackSource::class.java
        )
        val selected = PlaybackSourceSelector.select(response, Instant.parse("2026-11-30T12:00:00Z"))!!
        assertEquals("application/x-mpegURL", selected.mimeType)
        assertEquals("https://media.example.test/live.m3u8?signature=test%2Bvalue&part=1", selected.url)
    }

    @Test fun equalPrioritiesHaveDeterministicSelection() {
        val variants = listOf(
            PlaybackVariant("b", "https://media.example.test/b.mp4", 1),
            PlaybackVariant("a", "https://media.example.test/a.mp4", 1)
        )
        assertEquals(PlaybackSourceSelector.select(source(variants = variants)),
            PlaybackSourceSelector.select(source(variants = variants.reversed())))
    }

    private fun source(
        url: String = "https://media.example.test/legacy.mp4",
        mimeType: String = "video/mp4",
        protocol: String? = null,
        variants: List<PlaybackVariant> = emptyList(),
        expiresAt: String? = null
    ) = PlaybackSource("demo", url, mimeType, false, true, protocol, variants, expiresAt)

    @Test fun legacySourceStillWorks() {
        val selected = PlaybackSourceSelector.select(source())!!
        assertEquals("https://media.example.test/legacy.mp4", selected.url)
        assertEquals("video/mp4", selected.mimeType)
    }

    @Test fun selectsHighestPriorityDeclaredVariant() {
        val selected = PlaybackSourceSelector.select(source(
            protocol = "HLS",
            variants = listOf(
                PlaybackVariant("secondary", "https://media.example.test/slow.m3u8", 5),
                PlaybackVariant("primary", "https://media.example.test/main.m3u8", 0)
            )
        ))!!
        assertEquals("https://media.example.test/main.m3u8", selected.url)
        assertEquals("application/x-mpegURL", selected.mimeType)
    }

    @Test fun skipsInvalidVariantButDoesNotInventSource() {
        val selected = PlaybackSourceSelector.select(source(
            variants = listOf(
                PlaybackVariant("invalid", "file:///data/private", 0),
                PlaybackVariant("valid", "https://media.example.test/video.mp4", 1)
            )
        ))!!
        assertEquals("https://media.example.test/video.mp4", selected.url)
        assertNull(PlaybackSourceSelector.select(source(variants = listOf(
            PlaybackVariant("only", "file:///data/private", 0)
        ))))
    }

    @Test fun rejectsExpiredAndMalformedExpiry() {
        val now = Instant.parse("2026-11-30T12:00:00Z")
        assertNull(PlaybackSourceSelector.select(source(expiresAt = "2026-11-30T12:00:00Z"), now))
        assertNull(PlaybackSourceSelector.select(source(expiresAt = "invalid"), now))
        assertNotNull(PlaybackSourceSelector.select(source(expiresAt = "2026-11-30T12:01:00Z"), now))
    }

    @Test fun rejectsEmbeddedCredentialsAndFragments() {
        assertNull(PlaybackSourceSelector.select(source(url = "https://user:pass@media.example.test/v.mp4")))
        assertNull(PlaybackSourceSelector.select(source(url = "https://media.example.test/v.mp4#fragment")))
    }

    @Test fun understandsDashAndTsProtocols() {
        assertEquals("application/dash+xml", PlaybackSourceSelector.select(source(protocol = "DASH"))!!.mimeType)
        assertEquals("video/mp2t", PlaybackSourceSelector.select(source(protocol = "MPEG_TS"))!!.mimeType)
    }
}
