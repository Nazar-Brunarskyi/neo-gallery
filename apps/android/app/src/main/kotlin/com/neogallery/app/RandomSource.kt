package com.neogallery.app

/** Where the screen's number comes from: the core in the app, a fake in the tests. */
fun interface RandomSource {
    suspend fun randomNumber(): Int
}
