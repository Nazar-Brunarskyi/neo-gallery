package com.neogallery.app

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.neogallery.core.CoreException
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

/** The message for a failure that is not an error of the core. */
const val SOMETHING_WENT_WRONG = "Something went wrong."

/**
 * Asks [source] for a number, one request at a time. The request belongs to the ViewModel's
 * scope, so an answer that arrives after the screen is gone for good sets nothing.
 */
class RandomViewModel(private val source: RandomSource) : ViewModel() {
    private val mutableState = MutableStateFlow<RandomUiState>(RandomUiState.Idle)
    val state: StateFlow<RandomUiState> = mutableState.asStateFlow()

    fun ask() {
        if (mutableState.value == RandomUiState.Asking) return
        mutableState.value = RandomUiState.Asking
        viewModelScope.launch {
            mutableState.value = try {
                RandomUiState.Answered(source.randomNumber())
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (error: CoreException) {
                RandomUiState.Failed(error.message ?: SOMETHING_WENT_WRONG)
            } catch (other: Exception) {
                RandomUiState.Failed(SOMETHING_WENT_WRONG)
            }
        }
    }
}
