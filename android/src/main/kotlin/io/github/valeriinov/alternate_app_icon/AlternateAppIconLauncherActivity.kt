package io.github.valeriinov.alternate_app_icon

import android.app.Activity
import android.app.ActivityManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.util.Log

/**
 * Every launcher alias targets this activity.
 * Android removes a task that a disabled alias started.
 * This activity starts the app's `MAIN`/`INFO` activity in its own task, so a switch keeps that task.
 */
class AlternateAppIconLauncherActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        forwardLaunch()
        finish()
    }

    private fun forwardLaunch() {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val forwardable = LauncherTarget.isForwardable(
            launchTarget = launchIntent?.component?.className,
            ownComponents = ownComponentNames(),
        )
        if (launchIntent == null || !forwardable) {
            Log.w(TAG, "No activity to forward the launch to.")
            return
        }
        if (resumeLiveTask(launchIntent.component)) {
            return
        }
        startActivity(
            launchIntent
                .setData(intent.data)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                .also { launch -> intent.extras?.let { launch.putExtras(it) } },
        )
    }

    private fun ownComponentNames(): Set<String> {
        val flags = PackageManager.GET_ACTIVITIES or PackageManager.MATCH_DISABLED_COMPONENTS
        val activities = packageManager.getPackageInfo(packageName, flags).activities.orEmpty()
        val aliases = activities.filter { it.targetActivity == javaClass.name }
        return aliases.map { it.name }.toSet() + javaClass.name
    }

    /**
     * Brings the app's task to the front when its activities are alive.
     *
     * A force stop keeps the task in Recents with no activities. Android then
     * restores that task from its old intent and drops the extras of this
     * launch. This activity removes such a task, so the new start carries
     * the extras.
     */
    private fun resumeLiveTask(target: ComponentName?): Boolean {
        val activityManager = getSystemService(ActivityManager::class.java)
        val task = activityManager.appTasks.firstOrNull { startedFrom(it, target) } ?: return false
        if (!hasActivities(task)) {
            runCatching { task.finishAndRemoveTask() }
            return false
        }
        task.moveToFront()
        return true
    }

    private fun startedFrom(task: ActivityManager.AppTask, target: ComponentName?): Boolean {
        return runCatching { task.taskInfo.baseIntent.component == target }.getOrDefault(false)
    }

    private fun hasActivities(task: ActivityManager.AppTask): Boolean {
        return runCatching { task.taskInfo.numActivities > 0 }.getOrDefault(false)
    }

    private companion object {
        const val TAG = "AlternateAppIcon"
    }
}
