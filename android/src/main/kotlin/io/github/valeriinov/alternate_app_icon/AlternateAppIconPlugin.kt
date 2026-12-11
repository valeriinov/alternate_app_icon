package io.github.valeriinov.alternate_app_icon

import android.content.ComponentName
import android.content.Context
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class AlternateAppIconPlugin :
    FlutterPlugin,
    MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val applicationContext = binding.applicationContext
        context = applicationContext
        healOnce(applicationContext)
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        val applicationContext = context
        if (applicationContext == null) {
            result.error(PLATFORM_ERROR, "The plugin is detached from the engine.", null)
            return
        }
        try {
            synchronized(lock) {
                handle(applicationContext, call, result)
            }
        } catch (error: Exception) {
            result.error(PLATFORM_ERROR, error.message, null)
        }
    }

    private fun handle(context: Context, call: MethodCall, result: Result) {
        val found = findAliases(context)
        val aliases = found?.aliases
        when (call.method) {
            "isSupported" -> result.success(found != null)
            "currentIcon" -> result.success(found?.let { currentIcon(context, it) })
            "availableIcons" -> result.success(aliases?.alternates?.keys?.sorted().orEmpty())
            "setIcon" -> setIcon(context, aliases, call.argument<String>("name"), result)
            else -> result.notImplemented()
        }
    }

    private fun setIcon(context: Context, aliases: IconAliases?, name: String?, result: Result) {
        if (aliases == null) {
            result.error(UNSUPPORTED, "The app manifest has no primary icon alias.", null)
            return
        }
        if (name != null && name !in aliases.alternates) {
            result.error(UNKNOWN_ICON, "No alternate icon named $name.", null)
            return
        }
        apply(context, IconSwitchPlan.switchTo(aliases, name))
        result.success(null)
    }

    private fun currentIcon(context: Context, found: FoundAliases): String? {
        return IconSwitchPlan.currentIcon(found.aliases, enabledComponents(context, found))
    }

    private class FoundAliases(val aliases: IconAliases, val infos: List<ActivityInfo>)

    companion object {
        private const val TAG = "AlternateAppIcon"
        private const val CHANNEL_NAME = "alternate_app_icon"
        private const val UNSUPPORTED = "unsupported"
        private const val UNKNOWN_ICON = "unknown_icon"
        private const val PLATFORM_ERROR = "platform_error"
        private const val PRIMARY_KEY = "alternate_app_icon.primary"
        private const val ICON_KEY = "alternate_app_icon.icon"

        private val lock = Any()
        private var healed = false

        private fun healOnce(context: Context) {
            synchronized(lock) {
                if (healed) {
                    return
                }
                healed = true
                try {
                    val found = findAliases(context) ?: return
                    apply(context, IconSwitchPlan.heal(found.aliases, enabledComponents(context, found)))
                } catch (error: Exception) {
                    Log.w(TAG, "Icon self-heal failed.", error)
                }
            }
        }

        private fun findAliases(context: Context): FoundAliases? {
            val flags = PackageManager.GET_ACTIVITIES or
                PackageManager.MATCH_DISABLED_COMPONENTS or
                PackageManager.GET_META_DATA
            val activities = context.packageManager
                .getPackageInfo(context.packageName, flags)
                .activities
                .orEmpty()
                .filter { it.targetActivity != null }
            val primary = activities.firstOrNull {
                it.metaData?.getBoolean(PRIMARY_KEY) == true
            } ?: return null
            val alternates = activities.mapNotNull { info ->
                info.metaData?.get(ICON_KEY)?.toString()?.let { it to info.name }
            }
            val aliases = IconAliases(primary.name, alternates.toMap())
            return FoundAliases(aliases, activities.filter { it.name in aliases.all })
        }

        private fun enabledComponents(context: Context, found: FoundAliases): Set<String> {
            return found.infos
                .filter { isEnabled(context, it) }
                .map { it.name }
                .toSet()
        }

        private fun isEnabled(context: Context, info: ActivityInfo): Boolean {
            val component = ComponentName(context.packageName, info.name)
            return when (context.packageManager.getComponentEnabledSetting(component)) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
                PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> info.enabled
                else -> false
            }
        }

        private fun apply(context: Context, changes: List<ComponentChange>) {
            if (changes.isEmpty()) {
                return
            }
            val packageManager = context.packageManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.setComponentEnabledSettings(
                    changes.map {
                        PackageManager.ComponentEnabledSetting(
                            ComponentName(context.packageName, it.component),
                            it.state.toPackageManagerState(),
                            PackageManager.DONT_KILL_APP,
                        )
                    },
                )
                return
            }
            changes.forEach {
                packageManager.setComponentEnabledSetting(
                    ComponentName(context.packageName, it.component),
                    it.state.toPackageManagerState(),
                    PackageManager.DONT_KILL_APP,
                )
            }
        }

        private fun ComponentState.toPackageManagerState(): Int = when (this) {
            ComponentState.ENABLED -> PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            ComponentState.DISABLED -> PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            ComponentState.DEFAULT -> PackageManager.COMPONENT_ENABLED_STATE_DEFAULT
        }
    }
}
