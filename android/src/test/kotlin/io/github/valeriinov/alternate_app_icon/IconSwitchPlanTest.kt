package io.github.valeriinov.alternate_app_icon

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

internal class IconSwitchPlanTest {
    private val aliases = IconAliases(
        primary = "app.Primary",
        alternates = mapOf("newYear" to "app.NewYear", "dark" to "app.Dark"),
    )

    @Test
    fun switchTo_alternate_enablesTargetFirstAndResetsOthers() {
        val changes = IconSwitchPlan.switchTo(aliases, "newYear")

        assertEquals(
            listOf(
                ComponentChange("app.NewYear", ComponentState.ENABLED),
                ComponentChange("app.Primary", ComponentState.DISABLED),
                ComponentChange("app.Dark", ComponentState.DEFAULT),
            ),
            changes,
        )
    }

    @Test
    fun switchTo_null_enablesPrimaryAndResetsAlternates() {
        val changes = IconSwitchPlan.switchTo(aliases, null)

        assertEquals(
            listOf(
                ComponentChange("app.Primary", ComponentState.ENABLED),
                ComponentChange("app.NewYear", ComponentState.DEFAULT),
                ComponentChange("app.Dark", ComponentState.DEFAULT),
            ),
            changes,
        )
    }

    @Test
    fun switchTo_unknownIcon_changesNothing() {
        assertEquals(emptyList(), IconSwitchPlan.switchTo(aliases, "missing"))
    }

    @Test
    fun heal_exactlyOneEnabled_changesNothing() {
        assertEquals(emptyList(), IconSwitchPlan.heal(aliases, setOf("app.NewYear")))
        assertEquals(emptyList(), IconSwitchPlan.heal(aliases, setOf("app.Primary")))
    }

    @Test
    fun heal_noneEnabled_returnsToPrimary() {
        assertEquals(IconSwitchPlan.switchTo(aliases, null), IconSwitchPlan.heal(aliases, emptySet()))
    }

    @Test
    fun heal_twoEnabledAfterInterruptedSwitch_returnsToPrimary() {
        val enabled = setOf("app.Primary", "app.NewYear")

        assertEquals(IconSwitchPlan.switchTo(aliases, null), IconSwitchPlan.heal(aliases, enabled))
    }

    @Test
    fun heal_ignoresEnabledComponentsOutsideAliases() {
        val enabled = setOf("app.NewYear", "app.Other")

        assertEquals(emptyList(), IconSwitchPlan.heal(aliases, enabled))
    }

    @Test
    fun currentIcon_reportsSingleEnabledAlternate() {
        assertEquals("newYear", IconSwitchPlan.currentIcon(aliases, setOf("app.NewYear")))
    }

    @Test
    fun currentIcon_isNullForPrimaryOrAmbiguousState() {
        assertNull(IconSwitchPlan.currentIcon(aliases, setOf("app.Primary")))
        assertNull(IconSwitchPlan.currentIcon(aliases, setOf("app.NewYear", "app.Dark")))
        assertNull(IconSwitchPlan.currentIcon(aliases, emptySet()))
    }
}
