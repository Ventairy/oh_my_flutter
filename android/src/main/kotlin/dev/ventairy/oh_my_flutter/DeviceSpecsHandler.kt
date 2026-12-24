package dev.ventairy.oh_my_flutter

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import dev.ventairy.oh_my_flutter.device_specs.DeviceSpecsHostApi
import java.io.File
import java.io.IOException

internal class DeviceSpecsHandler(
    private val context: Context,
    private val cpuDirectory: File = File("/sys/devices/system/cpu"),
) : DeviceSpecsHostApi {
    override fun getModel(): String? = Build.MODEL

    override fun getPhysicalMemoryBytes(): Long? {
        val manager = context.getSystemService(ActivityManager::class.java) ?: return null
        val memory = ActivityManager.MemoryInfo()
        manager.getMemoryInfo(memory)
        return memory.totalMem
    }

    override fun getProcessorCount(): Long = Runtime.getRuntime().availableProcessors().toLong()

    override fun getMaxCpuFrequencyMHz(): Long? {
        // One small buffer covers every sysfs read, even on heterogeneous CPUs.
        val buffer = ByteArray(32)
        return try {
            val cores = cpuDirectory.listFiles { _, name -> CORE_NAME.matches(name) } ?: return null
            // A restricted core could be the fastest. Never report a partial maximum.
            val maximumKHz = cores.maxOfOrNull { readFrequencyKHz(it, buffer) ?: return null } ?: return null
            maximumKHz / 1000L
        } catch (_: IOException) {
            null
        } catch (_: SecurityException) {
            null
        }
    }

    private fun readFrequencyKHz(core: File, buffer: ByteArray): Long? {
        val file = File(core, "cpufreq/cpuinfo_max_freq")
        return file.inputStream().use { input ->
            var length = 0
            while (length < buffer.size) {
                val read = input.read(buffer, length, buffer.size - length)
                if (read <= 0) break
                length += read
                if (buffer[length - 1] == '\n'.code.toByte()) break
            }
            if (length == buffer.size) return null
            String(buffer, 0, length, Charsets.US_ASCII).trim().toLongOrNull()?.takeIf { it > 0 }
        }
    }

    private companion object {
        val CORE_NAME = Regex("cpu[0-9]+")
    }
}
