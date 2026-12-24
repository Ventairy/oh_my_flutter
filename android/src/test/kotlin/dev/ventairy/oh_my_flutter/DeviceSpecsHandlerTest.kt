package dev.ventairy.oh_my_flutter

import android.app.ActivityManager
import android.content.Context
import java.io.File
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import org.junit.jupiter.api.io.TempDir
import org.mockito.Mockito.any
import org.mockito.Mockito.doAnswer
import org.mockito.Mockito.mock
import org.mockito.Mockito.`when`

class DeviceSpecsHandlerTest {
    @TempDir lateinit var directory: File
    private val context = mock(Context::class.java)

    private fun frequency(core: Int, value: String) {
        val file = File(directory, "cpu$core/cpufreq/cpuinfo_max_freq")
        file.parentFile!!.mkdirs()
        file.writeText(value)
    }

    @Test
    fun `when the CPU directory exposes no cores, it should return null`() {
        File(directory, "cpufreq").mkdir()
        assertNull(DeviceSpecsHandler(context, directory).getMaxCpuFrequencyMHz())
    }

    @Test
    fun `when a core reports zero, it should discard the entire reading`() {
        frequency(0, "2400000")
        frequency(1, "0")
        assertNull(DeviceSpecsHandler(context, directory).getMaxCpuFrequencyMHz())
    }

    @Test
    fun `when cores have different limits, it should return the fastest whole MHz`() {
        frequency(0, "1500000\n")
        frequency(4, "2499999\n")
        File(directory, "cpufreq").mkdir()
        assertEquals(2499L, DeviceSpecsHandler(context, directory).getMaxCpuFrequencyMHz())
    }

    @Test
    fun `when one core cannot be read, it should discard partial results`() {
        frequency(0, "1200000")
        File(directory, "cpu1").mkdir()
        assertNull(DeviceSpecsHandler(context, directory).getMaxCpuFrequencyMHz())
    }

    @Test
    fun `when a reading is malformed, it should return null`() {
        frequency(0, "invalid")
        assertNull(DeviceSpecsHandler(context, directory).getMaxCpuFrequencyMHz())
    }

    @Test
    fun `when memory is above four GiB, it should preserve every byte`() {
        val manager = mock(ActivityManager::class.java)
        `when`(context.getSystemService(ActivityManager::class.java)).thenReturn(manager)
        doAnswer {
            it.getArgument<ActivityManager.MemoryInfo>(0).totalMem = 8589934592L
            null
        }.`when`(manager).getMemoryInfo(any())
        assertEquals(8589934592L, DeviceSpecsHandler(context).getPhysicalMemoryBytes())
    }

    @Test
    fun `when queried for processors, it should report the runtime count`() {
        assertEquals(Runtime.getRuntime().availableProcessors().toLong(), DeviceSpecsHandler(context).getProcessorCount())
    }
}
