# Device specifications

Use `DeviceSpecs` to adapt an application to the hardware it runs on.
For example, a photo editor can choose a smaller preview on phones with
limited memory and keep its usual settings when the memory size is unknown.

Read just the values you need through `const DeviceSpecs()` or
`const Device().specs`. Each getter returns a future and requires no permission
prompt. If the system restricts a reading or cannot supply it, that getter
returns null. You can still use the other readings.

```dart
import 'package:oh_my_flutter/oh_my_flutter.dart';

Future<int> previewWidth() async {
  const specs = DeviceSpecs();
  final bytes = await specs.physicalMemoryBytes;
  const fourGiB = 4 * 1024 * 1024 * 1024;
  if (bytes != null && bytes < fourGiB) return 640;
  return 1280;
}
```

## Platform availability

A supported reading can still be unavailable on a particular device.
Simulators and virtual machines may describe their virtual environment.

| Platform | Model | Physical memory | Logical processors | Maximum CPU frequency |
| -------- | ----- | --------------- | ------------------ | --------------------- |
| Android  | Yes   | Yes             | Yes                | Yes                   |
| iOS      | Yes   | Yes             | Yes                | No                    |
| macOS    | Yes   | Yes             | Yes                | No                    |
| Windows  | No    | Yes             | Yes                | No                    |
| Linux    | Yes   | Yes             | Yes                | Yes                   |
| Web      | No    | No              | Yes                | No                    |

## Read the model

Use `await specs.model` to identify a device family. Android reports a model
name and Apple platforms report a machine identifier. Linux returns the
firmware product name, including placeholders such as `To Be Filled By O.E.M.`.
A model can be shared by many devices. Avoid using it as a unique identifier.

## Read physical memory

Use `await specs.physicalMemoryBytes` for the total memory visible to the
operating system in bytes. Divide by `1024 * 1024 * 1024` for GiB.
Free memory and the amount available to your app can be much smaller.

## Read the logical processor count

Use `await specs.processorCount` to estimate how much work can run in parallel.
The result counts logical processors. A browser may expose fewer processors
than the machine has.

## Read the maximum CPU frequency

Use `await specs.maxCpuFrequencyMHz` for the highest reported CPU frequency
limit in whole megahertz. Frequencies can differ across cores. If the system
only exposes part of the required data, the result is null. Current speeds can
be lower due to temperature, battery settings, or workload.

See the [DeviceSpecs API reference](https://pub.dev/documentation/oh_my_flutter/latest/oh_my_flutter/DeviceSpecs-class.html)
for the complete getter contracts.
