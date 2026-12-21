package dev.ventairy.oh_my_flutter

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import dev.ventairy.oh_my_flutter.sms.SmsHostApi

internal class SmsHandler(private val currentActivity: () -> Activity?) : SmsHostApi {
    override fun openSms(recipient: String, message: String?, callback: (Result<Boolean>) -> Unit) {
        val activity = currentActivity()
        if (activity == null || activity.isFinishing || activity.isDestroyed) {
            callback(Result.success(false))
            return
        }

        val intent = Intent(Intent.ACTION_SENDTO, Uri.fromParts("smsto", recipient, null))
        if (!message.isNullOrEmpty()) intent.putExtra("sms_body", message)
        val opened = try {
            activity.startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
        callback(Result.success(opened))
    }
}
