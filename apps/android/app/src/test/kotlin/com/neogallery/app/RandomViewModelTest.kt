package com.neogallery.app

import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.ViewModelStore
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.neogallery.core.CoreException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test

@OptIn(ExperimentalCoroutinesApi::class)
class RandomViewModelTest {
    private val dispatcher = StandardTestDispatcher()

    @BeforeEach
    fun useTestMain() {
        Dispatchers.setMain(dispatcher)
    }

    @AfterEach
    fun resetTestMain() {
        Dispatchers.resetMain()
    }

    /** A source that answers each call with the next of [answers], counting the calls. */
    private class FakeSource(private vararg val answers: suspend () -> Int) : RandomSource {
        var calls = 0

        override suspend fun randomNumber(): Int = answers[calls++]()
    }

    @Test
    fun `ask moves from idle through asking to the answer`() = runTest(dispatcher) {
        val answer = CompletableDeferred<Int>()
        val model = RandomViewModel(FakeSource({ answer.await() }))
        assertEquals(RandomUiState.Idle, model.state.value)

        model.ask()
        advanceUntilIdle()
        assertEquals(RandomUiState.Asking, model.state.value)

        answer.complete(42)
        advanceUntilIdle()
        assertEquals(RandomUiState.Answered(42), model.state.value)
    }

    @Test
    fun `a network error of the core shows the core's message`() = runTest(dispatcher) {
        val model = RandomViewModel(
            FakeSource({ throw CoreException.Network("The server could not be reached.") }),
        )

        model.ask()
        advanceUntilIdle()

        assertEquals(RandomUiState.Failed("The server could not be reached."), model.state.value)
    }

    @Test
    fun `any other exception shows that something went wrong`() = runTest(dispatcher) {
        val model = RandomViewModel(FakeSource({ throw IllegalStateException("not for the screen") }))

        model.ask()
        advanceUntilIdle()

        assertEquals(RandomUiState.Failed("Something went wrong."), model.state.value)
    }

    @Test
    fun `a second ask while asking makes no second call`() = runTest(dispatcher) {
        val answer = CompletableDeferred<Int>()
        val source = FakeSource({ answer.await() }, { 7 })
        val model = RandomViewModel(source)

        model.ask()
        advanceUntilIdle()
        model.ask()
        advanceUntilIdle()
        answer.complete(42)
        advanceUntilIdle()

        assertEquals(1, source.calls)
        assertEquals(RandomUiState.Answered(42), model.state.value)
    }

    @Test
    fun `after a failure ask works again`() = runTest(dispatcher) {
        val model = RandomViewModel(
            FakeSource({ throw CoreException.Server("The server answered with an error (500).") }, { 7 }),
        )

        model.ask()
        advanceUntilIdle()
        assertEquals(RandomUiState.Failed("The server answered with an error (500)."), model.state.value)

        model.ask()
        advanceUntilIdle()
        assertEquals(RandomUiState.Answered(7), model.state.value)
    }

    @Test
    fun `an answer that arrives after the screen is gone sets no state`() = runTest(dispatcher) {
        val answer = CompletableDeferred<Int>()
        val store = ViewModelStore()
        val factory = viewModelFactory { initializer { RandomViewModel(FakeSource({ answer.await() })) } }
        val model = ViewModelProvider.create(store, factory)[RandomViewModel::class]

        model.ask()
        advanceUntilIdle()
        store.clear()
        answer.complete(42)
        advanceUntilIdle()

        assertEquals(RandomUiState.Asking, model.state.value)
    }
}
