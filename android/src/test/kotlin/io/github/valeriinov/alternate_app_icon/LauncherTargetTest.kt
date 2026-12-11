package io.github.valeriinov.alternate_app_icon

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

internal class LauncherTargetTest {
    private val own = setOf("lib.Launcher", "app.Primary", "app.NewYear")

    @Test
    fun isForwardable_appActivity_isTrue() {
        assertTrue(LauncherTarget.isForwardable("app.AppActivity", own))
    }

    @Test
    fun isForwardable_missingTarget_isFalse() {
        assertFalse(LauncherTarget.isForwardable(null, own))
    }

    @Test
    fun isForwardable_launcherActivityItself_isFalse() {
        assertFalse(LauncherTarget.isForwardable("lib.Launcher", own))
    }

    @Test
    fun isForwardable_oneOfItsAliases_isFalse() {
        assertFalse(LauncherTarget.isForwardable("app.NewYear", own))
    }
}
