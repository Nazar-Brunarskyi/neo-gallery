package com.neogallery.app

import com.neogallery.core.NeoCore

/** The number from the core; a `CoreException` of the core passes through unchanged. */
class CoreRandomSource(private val core: NeoCore) : RandomSource {
    override suspend fun randomNumber(): Int = core.randomNumber().value.toInt()
}
