#ifndef FLUTTER_PLUGIN_DEVICE_SPECS_HOST_H_
#define FLUTTER_PLUGIN_DEVICE_SPECS_HOST_H_

#include <windows.h>
#include "device_specs.g.h"

namespace oh_my_flutter {

class DeviceSpecsHost final : public device_specs::DeviceSpecsHostApi {
 public:
  explicit DeviceSpecsHost(decltype(&GlobalMemoryStatusEx) read_memory = GlobalMemoryStatusEx)
      : read_memory_(read_memory) {}

  device_specs::ErrorOr<std::optional<std::string>> GetModel() override;
  device_specs::ErrorOr<std::optional<int64_t>> GetPhysicalMemoryBytes() override;
  device_specs::ErrorOr<std::optional<int64_t>> GetProcessorCount() override;
  device_specs::ErrorOr<std::optional<int64_t>> GetMaxCpuFrequencyMHz() override;

 private:
  decltype(&GlobalMemoryStatusEx) read_memory_;
};

}  // namespace oh_my_flutter
#endif
