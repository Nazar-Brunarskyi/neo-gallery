package com.neogallery.app

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

/**
 * The random number screen: the title, the button, the line of the state and, at the bottom,
 * the client and the moment it was built, or that it is a dev build when [buildMoment] is empty.
 */
@Composable
fun RandomScreen(
    state: RandomUiState,
    buildMoment: String,
    onAsk: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Surface(modifier = modifier.fillMaxSize()) {
        Column(
            modifier = Modifier.fillMaxSize().safeDrawingPadding().padding(24.dp),
            verticalArrangement = Arrangement.spacedBy(24.dp, Alignment.CenterVertically),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text(text = "NeO Gallery", style = MaterialTheme.typography.headlineMedium)
            Button(onClick = onAsk, enabled = state != RandomUiState.Asking) {
                Text(text = "Get a number")
            }
            when (state) {
                RandomUiState.Idle -> Text(
                    text = "Press the button.",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                RandomUiState.Asking -> Text(
                    text = "Asking the server…",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                is RandomUiState.Answered -> Text(
                    text = state.value.toString(),
                    style = MaterialTheme.typography.displayLarge,
                )
                is RandomUiState.Failed -> Text(
                    text = state.message,
                    color = MaterialTheme.colorScheme.error,
                )
            }
            Text(
                text = if (buildMoment.isEmpty()) "Android · dev build" else "Android · built $buildMoment",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}
