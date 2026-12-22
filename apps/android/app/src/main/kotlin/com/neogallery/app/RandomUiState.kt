package com.neogallery.app

/** What the random number screen shows. */
sealed interface RandomUiState {
    data object Idle : RandomUiState

    data object Asking : RandomUiState

    data class Answered(val value: Int) : RandomUiState

    data class Failed(val message: String) : RandomUiState
}
