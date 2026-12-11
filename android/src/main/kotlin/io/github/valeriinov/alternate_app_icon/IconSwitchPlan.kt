package io.github.valeriinov.alternate_app_icon

internal enum class ComponentState { ENABLED, DISABLED, DEFAULT }

internal data class ComponentChange(val component: String, val state: ComponentState)

/** Each alias is the class name that PackageManager returns. */
internal data class IconAliases(val primary: String, val alternates: Map<String, String>) {
    val all: Set<String> = alternates.values.toSet() + primary
}

internal object IconSwitchPlan {
    /**
     * Returns the changes that make [icon] the current icon; `null` is the primary icon.
     * Returns an empty list when [icon] is unknown.
     * The first change enables the target alias. The app then never has zero launcher aliases.
     */
    fun switchTo(aliases: IconAliases, icon: String?): List<ComponentChange> {
        val target = icon?.let { aliases.alternates[it] }
        if (icon != null && target == null) {
            return emptyList()
        }
        val others = aliases.alternates.values.filter { it != target }
        if (target == null) {
            return listOf(ComponentChange(aliases.primary, ComponentState.ENABLED)) +
                others.map { ComponentChange(it, ComponentState.DEFAULT) }
        }
        return listOf(
            ComponentChange(target, ComponentState.ENABLED),
            ComponentChange(aliases.primary, ComponentState.DISABLED),
        ) + others.map { ComponentChange(it, ComponentState.DEFAULT) }
    }

    fun heal(aliases: IconAliases, enabled: Set<String>): List<ComponentChange> {
        if (enabled.intersect(aliases.all).size == 1) {
            return emptyList()
        }
        return switchTo(aliases, null)
    }

    /** Returns `null` unless exactly one alternate alias is enabled and the primary alias is not. */
    fun currentIcon(aliases: IconAliases, enabled: Set<String>): String? {
        val enabledAlternates = aliases.alternates.filterValues { it in enabled }
        if (aliases.primary in enabled || enabledAlternates.size != 1) {
            return null
        }
        return enabledAlternates.keys.first()
    }
}
