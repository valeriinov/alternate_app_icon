package io.github.valeriinov.alternate_app_icon_example

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager

/**
 * Breaks the launcher alias states for the self-heal check of a debug build.
 *
 * `adb shell am broadcast -n <package>/.IconStateReceiver --es state none`
 * disables both aliases; `--es state two` enables both. The shell user
 * cannot change component states itself.
 */
class IconStateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val state = when (intent.getStringExtra("state")) {
            "none" -> PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            "two" -> PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else -> return
        }
        for (alias in listOf("MainActivity", "AlternateAppIconNewYear")) {
            context.packageManager.setComponentEnabledSetting(
                ComponentName(context.packageName, "${context.packageName}.$alias"),
                state,
                PackageManager.DONT_KILL_APP,
            )
        }
    }
}
