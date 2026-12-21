package dev.ventairy.oh_my_flutter

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import org.mockito.MockedConstruction
import org.mockito.MockedStatic
import org.mockito.Mockito.*

class SmsHandlerTest {
    private val activity = mock(Activity::class.java)
    private val handler = SmsHandler { activity }
    private var opened: Boolean? = null

    private val recipient = mock(Uri::class.java)
    private lateinit var uris: MockedStatic<Uri>
    private lateinit var intents: MockedConstruction<Intent>
    private var arguments: List<*>? = null

    @BeforeTest
    fun setup() {
        uris = mockStatic(Uri::class.java)
        uris.`when`<Uri> { Uri.fromParts("smsto", "+12025550123", null) }.thenReturn(recipient)
        intents = mockConstruction(Intent::class.java) { _, context -> arguments = context.arguments() }
    }

    @AfterTest
    fun teardown() {
        intents.close()
        uris.close()
    }

    @Test fun `when detached, it should report unavailable`() {
        SmsHandler { null }.openSms("+12025550123", null) { opened = it.getOrThrow() }
        assertEquals(false, opened)
    }

    @Test fun `when composing, it should target the recipient with SENDTO`() {
        handler.openSms("+12025550123", null) {}
        assertEquals(listOf(Intent.ACTION_SENDTO, recipient), arguments)
    }

    @Test fun `when supplied, it should pass the message unchanged`() {
        handler.openSms("+12025550123", "Oi! & +\n👋") {}
        verify(intents.constructed().single()).putExtra("sms_body", "Oi! & +\n👋")
    }

    @Test fun `when no body is supplied, it should leave the draft empty`() {
        handler.openSms("+12025550123", null) {}
        verifyNoInteractions(intents.constructed().single())
    }

    @Test fun `when accepted, it should report success`() {
        handler.openSms("+12025550123", null) { opened = it.getOrThrow() }
        assertEquals(true, opened)
    }

    @Test fun `when no app handles the intent, it should report unavailable`() {
        doThrow(ActivityNotFoundException()).`when`(activity).startActivity(any(Intent::class.java))
        handler.openSms("+12025550123", null) { opened = it.getOrThrow() }
        assertEquals(false, opened)
    }
}
