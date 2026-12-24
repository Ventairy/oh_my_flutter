#include "device_specs_host.h"
#include <gtest/gtest.h>

namespace oh_my_flutter {
namespace {
BOOL WINAPI ReadLargeMemory(LPMEMORYSTATUSEX memory) {
  if (memory->dwLength != sizeof(*memory)) return FALSE;
  memory->ullTotalPhys = 8589934592ULL;
  return TRUE;
}

BOOL WINAPI ReadFailure(LPMEMORYSTATUSEX) { return FALSE; }
}  // namespace

TEST(DeviceSpecsHostTest, WhenMemoryExceedsFourGiBItShouldPreserveEveryByte) {
  DeviceSpecsHost host(ReadLargeMemory);
  EXPECT_EQ(host.GetPhysicalMemoryBytes().value(), std::optional<int64_t>(8589934592LL));
}

TEST(DeviceSpecsHostTest, WhenReadingMemoryFailsItShouldReturnNull) {
  DeviceSpecsHost host(ReadFailure);
  EXPECT_EQ(host.GetPhysicalMemoryBytes().value(), std::nullopt);
}

TEST(DeviceSpecsHostTest, WhenReadingProcessorsItShouldLeaveTheCountToDart) {
  DeviceSpecsHost host;
  EXPECT_EQ(host.GetProcessorCount().value(), std::nullopt);
}

TEST(DeviceSpecsHostTest, WhenReadingModelItShouldReturnNull) {
  DeviceSpecsHost host;
  EXPECT_EQ(host.GetModel().value(), std::nullopt);
}

TEST(DeviceSpecsHostTest, WhenReadingFrequencyItShouldReturnNull) {
  DeviceSpecsHost host;
  EXPECT_EQ(host.GetMaxCpuFrequencyMHz().value(), std::nullopt);
}
}  // namespace oh_my_flutter
