package com.youssefshawky.guessparty

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

internal class AppIconChannel(context: Context, messenger: BinaryMessenger) {
    private val packageManager = context.packageManager
    private val aliases = listOf(classic, "sunset", "night", "door", "face", "shadow", "lens")
        .associateWith { id ->
            ComponentName(
                context.packageName,
                "com.youssefshawky.guessparty.icon.${id.replaceFirstChar { it.uppercaseChar() }}",
            )
        }

    init {
        MethodChannel(messenger, "guess_party/app_icon").setMethodCallHandler { call, result ->
            val requested = when (call.method) {
                "current" -> null
                "apply" -> {
                    val id = call.arguments as? String
                    if (id == null || id !in aliases) {
                        result.error("unknown_icon", "Unknown app icon.", null)
                        return@setMethodCallHandler
                    }
                    id
                }
                else -> {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
            }

            var previous: String? = null
            val active = try {
                val enabled = enabledIcons()
                // If a legacy switch was interrupted, keep the first enabled alias.
                previous = enabled.firstOrNull() ?: classic
                val target = requested ?: previous
                if (enabled != listOf(target)) {
                    select(target)
                    check(enabledIcons() == listOf(target))
                }
                target
            } catch (_: Exception) {
                previous?.let { restore(it) }
                result.error("icon_change_failed", "Could not set the app icon.", null)
                return@setMethodCallHandler
            }
            result.success(active)
        }
    }

    private fun enabledIcons() = aliases.keys.filter { isEnabled(it) }

    private fun isEnabled(id: String): Boolean = when (
        packageManager.getComponentEnabledSetting(aliases.getValue(id))
    ) {
        PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> id == classic
        PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
        else -> false
    }

    private fun select(target: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.setComponentEnabledSettings(aliases.map { (id, component) ->
                PackageManager.ComponentEnabledSetting(
                    component,
                    componentState(id == target),
                    PackageManager.DONT_KILL_APP,
                )
            })
        } else {
            setEnabled(target, true)
            check(isEnabled(target))
            for (id in aliases.keys) {
                if (id != target && isEnabled(id)) setEnabled(id, false)
            }
        }
    }

    private fun restore(previous: String) {
        try {
            select(previous)
        } catch (_: Exception) {
            // If cleanup fails, give the previous launcher entry one more chance.
            runCatching { setEnabled(previous, true) }
        }
    }

    private fun setEnabled(id: String, enabled: Boolean) {
        packageManager.setComponentEnabledSetting(
            aliases.getValue(id),
            componentState(enabled),
            PackageManager.DONT_KILL_APP,
        )
    }

    private fun componentState(enabled: Boolean) = if (enabled) {
        PackageManager.COMPONENT_ENABLED_STATE_ENABLED
    } else {
        PackageManager.COMPONENT_ENABLED_STATE_DISABLED
    }

    private companion object {
        const val classic = "classic"
    }
}
