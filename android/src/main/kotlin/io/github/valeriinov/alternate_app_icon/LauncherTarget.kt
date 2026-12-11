package io.github.valeriinov.alternate_app_icon

internal object LauncherTarget {
    /** Returns `false` for a missing target and for the launcher activity or its aliases ([ownComponents]), which would loop. */
    fun isForwardable(launchTarget: String?, ownComponents: Set<String>): Boolean {
        return launchTarget != null && launchTarget !in ownComponents
    }
}
