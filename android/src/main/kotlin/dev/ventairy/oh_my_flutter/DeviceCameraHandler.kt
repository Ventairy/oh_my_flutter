package dev.ventairy.oh_my_flutter

import android.Manifest.permission.CAMERA
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import dev.ventairy.oh_my_flutter.device_camera.DeviceCameraHostApi
import dev.ventairy.oh_my_flutter.device_camera.DeviceCameraPlatformPermission as Permission
import dev.ventairy.oh_my_flutter.device_camera.FlutterError

internal class DeviceCameraHandler(
    private val context: Context,
    private val openSettings: (Activity) -> Unit = { activity ->
        activity.startActivity(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null)),
        )
    },
) : DeviceCameraHostApi {
    var activity: Activity? = null
    private var pending: ((Result<Permission>) -> Unit)? = null
    private var hadRationale = false
    private var permanentlyDenied = false

    @Suppress("DEPRECATION")
    private val declared by lazy {
        val info = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS)
        info.requestedPermissions?.contains(CAMERA) == true
    }

    override fun checkPermission(): Permission {
        if (!declared) return Permission.NOT_REQUIRED
        if (context.checkSelfPermission(CAMERA) == PackageManager.PERMISSION_GRANTED) {
            permanentlyDenied = false
            return Permission.GRANTED
        }
        if (activity?.shouldShowRequestPermissionRationale(CAMERA) == true) permanentlyDenied = false
        return if (permanentlyDenied) Permission.DENIED_FOREVER else Permission.DENIED
    }

    override fun requestPermission(callback: (Result<Permission>) -> Unit) {
        val status = runCatching { checkPermission() }
        if (status.getOrNull() != Permission.DENIED) {
            callback(status)
            return
        }
        val current = activity
        if (current == null || pending != null) {
            callback(Result.failure(FlutterError("operationUnavailable")))
            return
        }
        pending = callback
        try {
            hadRationale = current.shouldShowRequestPermissionRationale(CAMERA)
            current.requestPermissions(arrayOf(CAMERA), REQUEST_CODE)
        } catch (error: RuntimeException) {
            pending = null
            callback(Result.failure(error))
        }
    }

    fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray): Boolean {
        if (code != REQUEST_CODE) return false
        val callback = pending ?: return false
        val index = permissions.indexOf(CAMERA)
        if (permissions.isNotEmpty() && index < 0) return false
        pending = null
        val result = results.getOrNull(index)
        // Android cannot distinguish an initial denial from a permanent one on a cold check.
        permanentlyDenied = result == PackageManager.PERMISSION_DENIED && hadRationale &&
            activity?.shouldShowRequestPermissionRationale(CAMERA) == false
        callback(Result.success(when {
            result == PackageManager.PERMISSION_GRANTED -> Permission.GRANTED
            permanentlyDenied -> Permission.DENIED_FOREVER
            else -> Permission.DENIED
        }))
        return true
    }

    fun detachActivity() {
        activity = null
        val callback = pending
        pending = null
        callback?.invoke(Result.failure(FlutterError("operationUnavailable")))
    }

    override fun openCameraSettings(callback: (Result<Boolean>) -> Unit) {
        val current = activity
        callback(Result.success(current != null && runCatching { openSettings(current) }.isSuccess))
    }

    // The external camera app can ignore the requested facing and choose another camera.
    override fun isAvailable(front: Boolean): Boolean =
        context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)

    companion object {
        const val REQUEST_CODE = 7643
    }
}
