package com.iatv.app.feature.search

import com.iatv.app.core.model.ContentCard
import java.text.Normalizer

fun liveFilters(items: List<ContentCard>) = listOf("Todos", "Favoritos") + items.filter { it.kind == "channel" }.map { it.category }.distinct().sorted()
fun filterLiveCatalog(items: List<ContentCard>, filter: String, query: String, favorites: Set<String>): List<ContentCard> {
    val term = normalized(query.trim())
    return items.filter { it.kind == "channel" &&
        (filter == "Todos" || (filter == "Favoritos" && it.id in favorites) || it.category == filter) &&
        (term.isEmpty() || normalized(it.title).contains(term) || it.displayNumber == term) }
}
val searchFilters = listOf("Todos", "Filmes", "Séries", "Canais ao vivo", "Infantil", "Ação", "Drama", "Comédia", "Documentário")
private fun normalized(value: String) = Normalizer.normalize(value, Normalizer.Form.NFD).replace("\\p{M}+".toRegex(), "").lowercase(java.util.Locale.ROOT)

fun filterCatalog(items: List<ContentCard>, filter: String, live: Boolean = false): List<ContentCard> {
    if (filter == "Todos") return items
    val kind = if (live) null else mapOf("Filmes" to "movie", "Séries" to "series", "Canais ao vivo" to "channel")[filter]
    return items.filter { item ->
        if (kind != null) item.kind == kind
        else normalized(item.category).contains(normalized(filter).removeSuffix("s"))
    }
}
