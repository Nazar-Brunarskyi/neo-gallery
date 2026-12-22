package com.neogallery.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.neogallery.core.NeoCore

/** The one activity: the random number screen over the core, built for the server of this build. */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            MaterialTheme(colorScheme = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme()) {
                val model = viewModel {
                    val core = NeoCore(BuildConfig.SERVER_URL)
                    RandomViewModel(CoreRandomSource(core)).apply { addCloseable(core) }
                }
                val state by model.state.collectAsStateWithLifecycle()
                RandomScreen(state = state, buildMoment = BuildConfig.BUILD_MOMENT, onAsk = model::ask)
            }
        }
    }
}
