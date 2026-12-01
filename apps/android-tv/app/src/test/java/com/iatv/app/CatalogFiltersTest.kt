package com.iatv.app

import com.iatv.app.core.model.ContentCard
import com.iatv.app.feature.search.filterCatalog
import com.iatv.app.feature.search.filterLiveCatalog
import com.iatv.app.feature.search.liveFilters
import com.iatv.app.core.model.channelLabel
import org.junit.Assert.*
import org.junit.Test

class CatalogFiltersTest {
    @Test fun observedChannelsSearchNumbersFavoritesAndUnknownCategory() {
        val observed = ContentCard("observed-1", "channel", "007 Coleção", "", "Categoria desconhecida", 0, "Sem fonte validada", false, displayNumber="297", epgStatus="unknown")
        val other = observed.copy(id="observed-2", title="SBT", displayNumber=null)
        val items = listOf(observed, other)
        assertEquals(listOf(observed), filterLiveCatalog(items,"Todos","colecao",emptySet()))
        assertEquals(listOf(observed), filterLiveCatalog(items,"Todos","297",emptySet()))
        assertEquals(listOf(other), filterLiveCatalog(items,"Favoritos","",setOf(other.id)))
        assertTrue(filterLiveCatalog(items,"Favoritos","",emptySet()).isEmpty())
        assertEquals(items,filterLiveCatalog(items,"Categoria desconhecida","",emptySet()))
        assertEquals(listOf("Todos","Favoritos","Categoria desconhecida"),liveFilters(items))
        assertEquals("297 • 007 Coleção",observed.channelLabel())
        assertEquals("SBT",other.channelLabel())
        assertFalse(observed.playable)
    }
    private val movie = ContentCard("m", "movie", "Demo", "", "Ação", 90, "DEMO", true)
    private val channel = movie.copy(id = "c", kind = "channel", category = "Notícias")
    @Test fun typeFilterDoesNotMatchOnlyGenre() {
        assertEquals(listOf(movie), filterCatalog(listOf(movie, channel), "Filmes"))
        assertEquals(listOf(channel), filterCatalog(listOf(movie, channel), "Canais ao vivo"))
    }
    @Test fun genreMatchingIgnoresCaseAndAccents() {
        assertEquals(listOf(movie.copy(category="ACAO")), filterCatalog(listOf(movie.copy(category="ACAO")), "Ação"))
    }
    @Test fun liveFiltersUseCategoryAndPreserveEmptyState() {
        assertEquals(listOf(channel), filterCatalog(listOf(channel), "Notícias", live=true))
        assertTrue(filterCatalog(listOf(channel), "Esportes", live=true).isEmpty())
    }
    @Test fun allRetainsCatalogOrder() {
        assertEquals(listOf(channel,movie), filterCatalog(listOf(channel,movie), "Todos"))
    }
}
