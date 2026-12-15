package dev.ventairy.oh_my_flutter

import android.Manifest.permission.CAMERA
import android.app.Activity
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import dev.ventairy.oh_my_flutter.device_camera.DeviceCameraPlatformPermission as Permission
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.mockito.Mockito.mock
import org.mockito.Mockito.`when`

class DeviceCameraHandlerTest {
    private val activity = mock(Activity::class.java)
    private val info = PackageInfo().apply { requestedPermissions = arrayOf(CAMERA) }
    private val handler = DeviceCameraHandler(activity) {}.apply { activity = this@DeviceCameraHandlerTest.activity }
    private var reply: Result<Permission>? = null

    @BeforeTest
    fun setup() {
        val manager = mock(PackageManager::class.java)
        `when`(activity.packageManager).thenReturn(manager)
        `when`(activity.packageName).thenReturn("test")
        `when`(manager.getPackageInfo("test", PackageManager.GET_PERMISSIONS)).thenReturn(info)
        `when`(activity.checkSelfPermission(CAMERA)).thenReturn(PackageManager.PERMISSION_DENIED)
    }

    @Test fun `when undeclared, it should skip permission`() {
        info.requestedPermissions = null
        handler.requestPermission { reply = it }
        assertEquals(Permission.NOT_REQUIRED, reply?.getOrThrow())
    }

    @Test fun `when granted, it should report access`() {
        `when`(activity.checkSelfPermission(CAMERA)).thenReturn(PackageManager.PERMISSION_GRANTED)
        assertEquals(Permission.GRANTED, handler.checkPermission())
    }

    @Test fun `when denied initially, it should allow another request`() {
        handler.requestPermission { reply = it }
        handler.onRequestPermissionsResult(DeviceCameraHandler.REQUEST_CODE, arrayOf(CAMERA), intArrayOf(-1))
        assertEquals(Permission.DENIED, reply?.getOrThrow())
    }

    @Test fun `when rationale disappears after denial, it should require settings`() {
        `when`(activity.shouldShowRequestPermissionRationale(CAMERA)).thenReturn(true)
        handler.requestPermission { reply = it }
        `when`(activity.shouldShowRequestPermissionRationale(CAMERA)).thenReturn(false)
        handler.onRequestPermissionsResult(DeviceCameraHandler.REQUEST_CODE, arrayOf(CAMERA), intArrayOf(-1))
        assertEquals(Permission.DENIED_FOREVER, reply?.getOrThrow())
    }

    @Test fun `when location replies, it should ignore the callback`() {
        handler.requestPermission { reply = it }
        assertFalse(handler.onRequestPermissionsResult(7642, emptyArray(), intArrayOf()))
    }

    @Test fun `when recreated, it should complete the pending request`() {
        handler.requestPermission { reply = it }
        handler.activity = null
        handler.activity = activity
        handler.onRequestPermissionsResult(DeviceCameraHandler.REQUEST_CODE, arrayOf(CAMERA), intArrayOf(0))
        assertEquals(Permission.GRANTED, reply?.getOrThrow())
    }

    @Test fun `when detached, it should fail the pending request`() {
        handler.requestPermission { reply = it }
        handler.detachActivity()
        assertTrue(reply?.isFailure == true)
    }

    @Test fun `when settings launch, it should report success`() {
        handler.openCameraSettings { assertTrue(it.getOrThrow()) }
    }

    @Test fun `when detached, it should report settings unavailable`() {
        handler.detachActivity()
        handler.openCameraSettings { assertFalse(it.getOrThrow()) }
    }
}
