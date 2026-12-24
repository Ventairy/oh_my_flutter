#include "device_specs_host.h"

namespace oh_my_flutter {

device_specs::ErrorOr<std::optional<std::string>> DeviceSpecsHost::GetModel() {
  return std::optional<std::string>();
}

device_specs::ErrorOr<std::optional<int64_t>> DeviceSpecsHost::GetPhysicalMemoryBytes() {
  MEMORYSTATUSEX memory{};
  memory.dwLength = sizeof(memory);
  if (!read_memory_(&memory)) return std::optional<int64_t>();
  return std::optional<int64_t>(static_cast<int64_t>(memory.ullTotalPhys));
}

device_specs::ErrorOr<std::optional<int64_t>> DeviceSpecsHost::GetProcessorCount() {
  return std::optional<int64_t>();
}

device_specs::ErrorOr<std::optional<int64_t>> DeviceSpecsHost::GetMaxCpuFrequencyMHz() {
  return std::optional<int64_t>();
}

}  // namespace oh_my_flutter
