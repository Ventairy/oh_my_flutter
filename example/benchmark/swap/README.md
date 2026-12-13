# Swap performance

Use a physical Android phone in profile mode. Record the screen refresh rate,
device, ABI and renderer with each result. At 60 Hz, a new frame is due every
16.67 ms. Look at both UI and raster times. Their work can overlap, so adding
the two percentiles together does not measure display cadence.
See [Flutter's profiling guide](https://docs.flutter.dev/perf/ui-performance).

## Run the benchmark

From the package root, replace DEVICE with the Flutter device ID.

```sh
cd example
fvm flutter run --profile -d DEVICE --target benchmark/swap/main.dart \
  --no-enable-impeller --route /normal/tile,rows,burst,custom,panel
```

Use `--enable-impeller` for the other renderer. Changing the renderer alone
does not change the ABI. For a 32-bit comparison, build an ARM profile APK
with `--target-platform android-arm` and confirm the process ABI and renderer
on the phone. Use a separate application ID if the example is already installed.

The first route segment accepts `normal` or a hexadecimal CPU mask. Check the
device's CPU topology first. On the tested S20 FE, `/1/tile,rows` restricts
benchmark threads to CPU 0 and `/f/tile,rows` uses CPUs 0 through 3.
This affects only the running process. Restart between configurations.
Check the `SWAP pin` record for each case and discard runs with failed affinity.

| Case | Workload |
| --- | --- |
| tile | One 42 dp slot alternating a circle and text with a live 32 dp rotating arc |
| rows | Ten such swaps with adjacent static labels |
| burst | 24 slots changed every 105 ms, interrupting 350 ms exchanges |
| custom | 24 simultaneous slide and fade transitions without blur |
| panel | A 300 × 160 dp colored panel with changing text |
| onboarding | One 296 × 52 dp location row with animated position, text, icons, and a driven crossfade |
| onboardingComposited | The location row with a repaint boundary inside each endpoint |
| onboardingRows | Six simultaneous location row transitions |
| onboardingRowsTogether | Six independent swaps with a shared vertical translation |
| onboardingRowsGroupedExact | One swap between two six-row columns using a custom full-resolution blur |
| onboardingRowsGrouped | One swap between two six-row columns using the built-in blur |
| onboardingSharp | The location row crossfade with zero blur |
| onboardingMotion | A single moving location row with blur driven by Motion |

Each case drives frames for 5.2 seconds. Changes are scheduled every 380 ms
except in `burst`. Overloaded devices can only start one change per frame.
Use a viewport at least 320 × 600 dp to avoid clipping the workload.
The synthetic tile uses scale 0.8, sigma 6 and easeOutCubic. It does not
include the surrounding app's gesture, navigation or network work.

Select the onboarding scenarios explicitly in the route. They begin when
timing starts and scrub in forward and reverse directions, taking 750 ms
each way with `Curves.fastLinearToSlowEaseIn` and a peak blur sigma of
14 logical pixels. To record the first transition on a fresh process, run
`onboarding` or `onboardingComposited` as the first scenario.

Read `SWAP summary` for the frame count and UI and raster p50, p95 and p99 in
microseconds from 0.8 s through just before 5.1 s. Each `SWAP frames` chunk
contains rows of elapsed vsync time, UI time, raster time and total span in
microseconds. Keep the early frames for startup analysis. Use `SWAP epoch` to
align the elapsed times with the Android monotonic clock. For presentation
timing, sample the benchmark SurfaceView's BLAST layer with
`adb shell dumpsys SurfaceFlinger --latency`, deduplicate actual presentation
timestamps and count intervals above 25 ms at 60 Hz. Flutter frame timings
alone cannot confirm when the display presented an image.

## Physical device comparison

Galaxy S20 FE SM-G780F, Android 13, Mali-G77, 1080 × 2400, 60 Hz,
Flutter 3.50.0 profile. The baseline used Swap before the rendering and
geometry changes. Both builds ran in an isolated Android application with
the same workload. The one-core run repeated tile and rows after burst.
Those figures use the second pass. Each row is one measured window, so
small differences can reflect scheduling, shader warmup and clock speeds.
The CPU restriction leaves the GPU and memory system intact. These numbers
cannot establish performance on a Galaxy J5.

Times below are in milliseconds. Arrows show baseline → optimized. The
final table has only the optimized build. Android reported thermal status
0 after baseline runs and 1 after optimized pinned runs. Treat the tail of
the burst case cautiously because very few frames fit in the window.

### 32-bit Skia, one little core

| Case | Frames | UI p95 | Raster p50 | Raster p95 | Raster p99 |
| --- | ---: | ---: | ---: | ---: | ---: |
| tile | 240 → 239 | 1.62 → 1.67 | 11.72 → 10.33 | 22.87 → 23.61 | 33.84 → 37.89 |
| rows | 49 → 58 | 8.41 → 7.09 | 98.89 → 79.12 | 119.57 → 105.82 | 124.45 → 110.54 |
| burst | 15 → 21 | 39.09 → 30.43 | 246.62 → 192.08 | 302.05 → 210.51 | 302.05 → 210.51 |

### 32-bit Skia, four little cores

| Case | Frames | UI p95 | Raster p50 | Raster p95 | Raster p99 |
| --- | ---: | ---: | ---: | ---: | ---: |
| tile | 254 → 254 | 2.88 → 2.72 | 9.62 → 7.75 | 12.35 → 11.13 | 13.04 → 12.38 |
| rows | 104 → 134 | 7.88 → 7.37 | 41.15 → 29.47 | 60.31 → 53.20 | 78.07 → 58.97 |
| burst | 28 → 36 | 35.95 → 32.93 | 145.51 → 113.06 | 195.48 → 154.76 | 197.75 → 173.44 |
| custom | 187 → 187 | 12.76 → 10.99 | 22.00 → 19.94 | 33.08 → 33.46 | 37.14 → 36.93 |
| panel | 254 → 253 | 3.03 → 2.68 | 10.43 → 9.47 | 13.29 → 12.45 | 16.74 → 14.66 |

### 64-bit Impeller, four little cores

| Case | Frames | UI p95 | Raster p50 | Raster p95 | Raster p99 |
| --- | ---: | ---: | ---: | ---: | ---: |
| tile | 254 → 254 | 2.55 → 3.01 | 8.61 → 8.76 | 11.26 → 11.05 | 13.97 → 11.97 |
| rows | 110 → 110 | 8.15 → 6.16 | 42.01 → 41.68 | 51.54 → 49.30 | 52.46 → 59.68 |
| burst | 29 → 29 | 23.63 → 23.45 | 135.48 → 155.12 | 208.88 → 183.85 | 227.76 → 194.98 |
| custom | 186 → 188 | 9.40 → 9.75 | 22.98 → 22.46 | 29.07 → 28.14 | 32.44 → 36.60 |
| panel | 253 → 254 | 2.98 → 3.04 | 12.10 → 10.49 | 16.14 → 16.22 | 19.13 → 17.75 |

### 64-bit Impeller, normal scheduling

| Case | Frames | UI p95 | Raster p50 | Raster p95 | Raster p99 |
| --- | ---: | ---: | ---: | ---: | ---: |
| tile | 254 | 2.71 | 6.91 | 8.35 | 9.16 |
| rows | 163 | 6.73 | 28.41 | 33.05 | 35.67 |
| burst | 44 | 20.95 | 101.19 | 117.33 | 131.18 |
| custom | 254 | 7.61 | 12.12 | 17.38 | 20.43 |
| panel | 254 | 2.93 | 8.65 | 12.64 | 13.50 |

## What changed

The single tile on four little cores presented 254 frames in the 4.3 s
window on both renderers. SurfaceFlinger recorded no interval above 25 ms
in those runs. With all threads sharing CPU 0, the Skia tile had 13 such
intervals before and 12 after. Its longest observed gap grew from 34 to
85 ms. The first tile frame of the initial one-core run took 374 ms of
raster time before and 335 ms after. This includes cold engine work and
should be investigated separately from steady playback.

The largest repeatable improvement came from combining a fade with the
output of the Android Skia blur for children that can be drawn together.
The two operations are linear, but rounding changed the midpoint golden
by up to three levels per 8-bit channel. Compositing children retain their
separate layers. A direct canvas prototype lost child recording reuse.
The Impeller experiment showed no consistent benefit from combining the
filters, so that renderer keeps its original drawing path.

The built-in effect now needs only its endpoints to bound a transition.
Its scale never exceeds one, and its largest blur occurs at full scale.
Custom effects still use the full sample range. Shared immutable effects
reuse the result and interrupted exits get their own bounds.

The stress cases still exceed the 60 Hz budget. Limit concurrent live
blurs on constrained devices. For large synchronized lists, measure a
lighter custom effect with real content before choosing a frame target.

The experiments follow Flutter's guidance on
[offscreen rendering costs](https://docs.flutter.dev/perf/best-practices)
and [updating composited layers without repainting children](https://api.flutter.dev/flutter/rendering/RenderObject/markNeedsCompositedLayerUpdate.html).
The [Android frame pacing guide](https://developer.android.com/games/sdk/frame-pacing)
explains why uneven presentation intervals matter even when median frame
times look good.

## Driven location-row blur

Run the moving row first to observe the first use of the filter in the
process. Run the composited row, dense case and zero-blur control in the
same order for paired comparisons.

```sh
cd example
fvm flutter run --profile -d DEVICE --target benchmark/swap/main.dart \
  --no-enable-impeller --route /1/onboarding,onboardingComposited,onboardingRows,onboardingSharp
```

To measure the cost of grouping synchronized rows, use the route
`/1/onboardingRowsTogether,onboardingRowsGroupedExact,onboardingRowsGrouped`.
All three scenes use six rows at the same width, height, and spacing,
follow the same animation, and share the same vertical translation.

For a 32-bit APK, use the same benchmark entrypoint with
`fvm flutter build apk --profile --target-platform android-arm`, select Skia in
the benchmark app's Android manifest, and install the `armeabi-v7a` ABI.
A native profile build on a 60 Hz Galaxy S20 FE drove every benchmark
process thread on CPU 0 for the one-core comparison. Repeat warm measurements
cover 0.8 through 5.1 seconds, while first-use measurements cover the initial
750 ms. SurfaceFlinger presents are counted independently of Flutter's
raster timing.

Two exact opacity paths were evaluated. The outer-opacity variant lets the
engine apply the fade as part of drawing the filtered result. The hybrid
variant preserves the existing Android Skia color-filter path for plain
children and uses the outer-opacity path for composited children and
Impeller. Both can use a bounded cache of Gaussian filters keyed by exact
sigma. Neither approach changes the animation curve or configured blur.

In two paired one-core runs, the hybrid raster median for the composited
row went from 11.20 to 9.37 ms and from 11.17 to 9.12 ms. Gaps over 25 ms fell
from 6 to 2 and from 4 to 1 across the same windows. The plain row and six
simultaneous rows varied from run to run. The first blur still produced a
gap of 372–389 ms on the optimized build. From 3.0 through 5.1 seconds the
plain row presented about 123 frames per run with no gaps over 25 ms.

On four little cores with 32-bit Skia, the composited row p95 went from
12.00 to 11.06 ms, with 251 to 254 presents and one to zero gaps over 25 ms.
Six simultaneous rows went from 32.58 to 24.61 ms p95 and from 31 to
23 gaps over 25 ms.

For arm64 Vulkan Impeller with normal scheduling, the final hybrid
implementation reduced six moving rows from 14.52 to 10.88 ms median raster
and from 22.54 to 16.03 ms p95. Each single-row case presented 254 frames
with no gaps over 25 ms. An earlier outer-opacity comparison recorded
complete six-row presentation windows of 248 and 254 frames, with gaps
over 25 ms falling from 6 to 0. The dense hybrid capture missed display
timestamps at the end, so use its Flutter timing for the comparison.

Two quarter- and half-resolution Gaussian prototypes added matrix filter
passes. In the single-core Skia dense case they presented 124 frames each
against 131 for outer opacity without resampling and had higher raster
p95. An offscreen shader warm-up took 806–810 ms and only partially
reduced the first large gap. These variants were left out of the shared
renderer.

The outer-opacity path with exact sigma caching reduced the single-core
composited row median to 9.26–9.58 ms across two gated runs. It also had
higher dense raster p95 than the hybrid variant in both runs. The hybrid
keeps the fast path for the composited row and keeps the existing fade
composition for plain children.

The results use synthetic content with similar dimensions and timing to
the onboarding row. CPU affinity leaves the S20 FE GPU and memory system
fully available. Hardware results apply to that device and renderer.
Emulator software rendering can expose relative CPU costs and exercise
older Android APIs.

A separate API 26 emulator run used one virtual CPU, 1.5 GB of guest
memory and SwiftShader at 720 × 1280. Both builds completed the plain,
composited and zero-blur cases. The zero-blur raster p95 ranged from
23 to 65 ms as host load varied, making the emulator unsuitable for
estimating a device speedup from these runs.

A static-image prototype precomputed Gaussian levels and blended them in
one fragment shader. On macOS Impeller, eight levels lowered raster p95
from 1.51–1.76 ms to 1.44–1.49 ms for one synthetic row. Preparing the two
endpoints took 14–21 ms and used 18.75 MB of RGBA data, before accounting
for capture or invalidation of live widgets. The cheaper one- and
four-level variants introduced greater pixel differences. These results
did not justify using precomputed images in the shared renderer.

### First-use Skia trace

A Perfetto capture on the pinned S20 FE identified the first-use stall
inside OpenGL driver compilation. The longest traced Swap raster frame
took 343.59 ms. Its six nested shader compilation slices totaled 304.90 ms,
including 250.70 ms of driver linking. The longest raster frame in a
separate fresh zero-blur launch took 51.99 ms. Motion's single-row blur
also exhibited the same shader compilation pattern.

An independent progress probe matched the first expensive raster frame
to curved progress 0.1341, with outgoing and incoming sigma values about
1.88 and 12.12 dp. The sharp frame immediately preceding it took 9.66 ms.
The 377.04 ms measured in that probe covered the first filtered draw.

To reproduce, launch a dedicated profile APK with the Android intent
extras `--ez trace-systrace true --ez trace-skia true`. Capture 12 seconds
with Perfetto's `gfx`, `view`, `sched_switch` and `sched_waking` events,
and compare separate cold `/1/onboarding`, `/1/onboardingSharp`, and
`/1/onboardingMotion` launches. For a fresh-install cache measurement,
clear only the dedicated benchmark application's data before launching.
Compare `GPURasterizer::Draw`, `shader_compile` and
`driver_link_program` on its raster thread. The linker spans are nested
inside compilation spans.

After the fresh run had been idle for ten seconds, force-stopped
relaunches reused the same app data and 20 Skia cache files totaling
92,648 bytes. The first and second relaunch cut the initial peak raster
from 358.38 ms to 35.51 and 36.80 ms. Maximum presentation gaps dropped
from 355.18 ms to 33.80 and 33.91 ms. This comparison shows the benefit
of the populated program cache on this specific device and engine.

Explicit horizontal and vertical passes still compiled nine shaders
during the first 750 ms and left a 373 ms traced raster frame. A prototype
normalized the kernel to sigma 1.8 device pixels by resampling the source
and output. Across two fresh one-core launches, this cut the worst
presentation gap in the first 750 ms from 372–389 ms to 135–152 ms.
Gaps over 25 ms increased from 3–4 to 7–8. The prototype spread compiler
work across more frames, with 14–15 presents against 13–14 for the current
renderer in that window.

At 3× pixel density, five paired stills sampled curved progress from
0.134 to 0.95. The 95th-percentile absolute difference was at most two
8-bit color values per pixel, taking the largest difference across
the three channels. The largest absolute difference was 12 out of 255.
Those figures apply to the synthetic row shown at the tested density.

A guarded variant restricted resampling to eligible blur crossfades
and accounted for the ancestor transform. In two fresh one-core tests
at 3× effective scale, it reduced the largest initial presentation gap
from 389–406 ms to 169–203 ms. A uniform two-thirds Flutter transform
simulated 2× effective scale on the same display. The first 750 ms had
10 versus 17 observed presents and a maximum gap of 389.51 versus
135.44 ms. The number of gaps over 25 ms in that interval was 4 versus 8.
Raster p95 from 0.8 to 5.1 seconds was 22.99 versus 16.25 ms. In five
matched 2× stills, the largest channel difference was 6 out of 255, and
the 95th-percentile largest channel difference was at most 2.

Smaller kernels would use less GPU work at reduced resolution. A
software raster sweep found visible changes in the Gaussian halo with
a kernel small enough for one Skia pass. Removing the kernel entirely
and matching the nominal blur radius with resampling created stronger
artifacts. The selected 1.8-pixel kernel kept the closest match in the
sweep.

Six synchronized 3× rows on one little core had a shorter maximum cold
gap with guarded resampling. In a fresh stock, guarded, guarded, stock
sequence, the stock gaps were 440–457 ms and the guarded gaps were
254–338 ms. During the 0.8–5.1 s window, median raster time increased
from 18.64–23.30 to 31.19–32.11 ms. The guarded runs presented 95 and
131 frames, and the stock runs recorded 113 and 95 presents, with
incomplete timestamps in the second stock capture. Thermal status was
light for both guarded runs and light and moderate for the stock runs.
Both paths missed many refreshes with six simultaneous blurs.

A later participation limit kept resampling for a single pair and used
the stock filter for six synchronized rows. A separate trace build
recorded both sides resampling on the single row's first blurred frame.
It recorded all 12 sides taking the stock path on the six-row workload,
with no resampling throughout that replay.

With the limit in place, the single-row maximum cold presentation gap was
152.26 ms versus 422.77 ms with the stock filter. Both runs ended at thermal
status 0. In the six-row pair, both runs ended at thermal status 1, and
the maximum cold gap was 439.92 ms versus 456.78 ms stock. Warm median raster
time was 19.35 ms versus 28.52 ms, with raster p95 of 91.85 ms versus
78.47 ms. Flutter recorded 106 and 103 frames, respectively, in that warm
window. The timing varied under load and neither dense run approached 60 Hz.

The one-core ARMv7 build also ran with Impeller OpenGLES selected in its
dedicated Android manifest. The engine log confirmed the backend. In a
fresh launch, the first 750 ms had a maximum presentation gap of 67.77 ms
and 36 observed presents. The fresh Skia launches at the same resolution
had maximum gaps of 372–389 ms. This test used the S20 FE's Mali-G77 and
does not establish results on older OpenGL hardware.

### Android filter selection

The reduced-resolution path is limited to eligible `BlurSwapEffect`
layers on Android Skia. An admitted pair keeps using it while the fade
runs. Several pairs starting together use the original Gaussian. This
avoids the steady median regression seen when all six rows resampled
together.

Use `/1/onboardingExact` and `/1/onboarding` in separate fresh launches
of the same APK to compare the original Gaussian and automatic filter
selection for one row under the same CPU mask.

An untraced one-core comparison at thermal status 0 recorded a longest
fresh presentation gap of 422.77 ms before and 152.26 ms with the final
selection. Presents in the first 750 ms rose from 13 to 22, while gaps over
25 ms rose from four to six as remaining work spread across shorter gaps.
Warm raster p95 over 0.8–5.1 s fell from 18.05 to 16.84 ms. A separate ATrace
probe confirmed two resampled layers on the single row's first blurred
frame and twelve stock layers on the six-row frame. The dense run kept
the original rendering path and still missed refreshes.

Two fresh runs per route in exact, automatic, automatic, exact order
repeated the single-row result in one ARMv7 APK at thermal status 1.
The exact route's maximum first-750-ms presentation gap was 389 ms in
both runs. The automatic route's was 169 ms in both. During seconds
3.0–5.1, the exact route's raster p95 was 17.1 ms and the automatic
route's was 12.0–14.2 ms. Each automatic run recorded 124 presents in
that steady interval with no gaps over 25 ms.

Moving opacity outside the resampled filter in a matched Skia
experiment traded a slightly lower steady raster p95 (13.61 to 12.80 ms
over 3.0–5.1 s) for a longer maximum first-use presentation gap
(135.32 to 169.17 ms). The production resampling path keeps the composed
fade for plain children.

### Platform checks

A forced Impeller OpenGLES profile build also ran on an API 26 ARM64
emulator with one virtual CPU and SwiftShader. The engine reported
Impeller enabled. Its moving-row raster p95 was 126.98 ms, while the
same APK forced onto Skia recorded 68.90 ms. Even the zero-blur controls
exceeded the frame budget. Software GPU timings in this emulator confirm
backend operation only. Flutter 3.50's explicit backend switch used for
this experiment is a debug and profile feature.

A standalone ARMv7 CPU implementation using fused NEON box passes took
52.8–55.1 ms per full-density 3× row on S20 CPU 0, before two-endpoint
composition or image capture and transfer. At 1× its kernel took about
4 ms, with larger errors around fine detail. This made it unsuitable
for a general live replacement.

On a physical 60 Hz iPhone 14 with Impeller Metal, two warm runs of the
shared layer-fusion change reduced single-row raster p95 from
2.73–2.90 ms to 2.39–2.46 ms and composited-row raster p95 from
2.91–2.97 ms to 2.60–2.63 ms. Six-row raster p95 was 5.65–5.91 ms after
the change. Instruments identified the Gaussian passes and measured
app GPU activity p95 of 1.56 ms for one row and 4.62 ms for six.

### Synchronized groups

One ARMv7 Skia pass on S20 CPU 0 compared independent rows with a single
swap between two columns. Each launch began with cleared app data at
thermal status 1. During seconds 3.0–5.1, Flutter recorded these raster
times.

| Six-row arrangement | Raster p50 | Raster p95 | Flutter frames |
| --- | ---: | ---: | ---: |
| Independent swaps with shared translation | 40.97 ms | 54.82 ms | 56 |
| Grouped swap with the exact Gaussian | 8.35 ms | 18.86 ms | 122 |
| Grouped swap with built-in blur | 6.56 ms | 14.13 ms | 123 |

Maximum cold gaps were 439.66, 304.53 and 203.27 ms, respectively. The
presentation sampler captured only part of the grouped built-in steady
window, so the timing table uses Flutter samples. In a separate
software-raster pixel comparison of the same spacing at five progress
values, grouping differed by at most one RGB level. Group only content
that changes together. Separate swaps can have independent animation
timelines, foreground paint order and clips.

Automatic grouping has a stricter constraint. At the six-row layout's
80 dp pitch, the painted 42 dp circles have 38 dp between them. The
combined reach of the adjacent incoming and outgoing filter bounds is
42 dp. Reordering those paints can therefore change how their halos
overlap. A separate host prototype rendered the sources in isolated
atlas cells and kept opacity, clipping and compositing in the original
order. It matched the reference at all six tested phases. A conservative
full-density atlas for the 12 cells occupies 13.7 MB per RGBA8 stage
before tighter content bounds. The host comparison establishes pixel
parity for the prototype's tested geometry.

The ARMv7 Ganesh probe ran the same atlas comparison on the S20's
Mali-G77. Across twelve paired warmed samples on CPU 0 at thermal
status 0, packing-inclusive GPU completion fell from 52.65 to
18.22 ms at the median and from 55.88 to 21.36 ms at p95. The median
GL draw count fell from 68 to 25 and framebuffer binds from 68 to
15. Measuring source packing in isolation took 7.06 ms at the median.
Timed draws used no pixel readback. The atlas textures occupied
13.33–13.78 MiB at the tested phases, plus 9.29 MiB for the destination
and any engine intermediates.

Across six matched phases, the largest channel difference was four
to five levels out of 255. The 95th percentile of the largest
per-pixel channel difference was one level, or two at the midpoint.
The individual staging and packing comparison localized most of the
wide-blur difference to target bounds and resampling. A scene at
progress 0.134 was visually close in the matched device readback.
The measured speedup covers a standalone Ganesh workload with source
packing and compositing.

A separate Android profile engine exercised the atlas in the live
six-row Flutter replay. On CPU 0 at 3× density it admitted all twelve
layers together in 88 frames. Each full batch used all twelve existing
source-cache entries. The declared targets occupied 11.55–12.54 MB
before filter intermediates. The single-row control never admitted
an atlas batch.

Three matched live screenshots covered progress 0.134136, 0.5 and
0.525. The largest channel differences were four, three and three
levels out of 255. The 95th-percentile largest channel difference
was one level in all three crops. At the midpoint, 5,104 of
2,021,760 pixels differed by more than two levels. These stills
exercised the live atlas during active blur.

Four untraced launches used stock, atlas, atlas, stock order with the
same signed ARMv7 APK, CPU 0, a 60 Hz display and thermal status 0.
The steady window covered seconds 3.0–4.12 of playback.

| Metric, median across launches | Stock | Atlas |
| --- | ---: | ---: |
| Steady raster p95 | 57.91 ms | 27.58 ms |
| Steady presentation gap p95 | 67.69 ms | 33.92 ms |
| Steady presentations per second | 32.14 | 45.09 |
| First moving presentation | 453.93 ms | 424.80 ms |
| Longest opening presentation gap | 414.49 ms | 380.81 ms |
| Opening presentations | 6 | 3 |

The atlas improved sustained presentation and raster tail latency.
Both paths missed refreshes during playback, and the atlas presented
fewer frames in the opening window. The test used an opt-in engine
patch. Dart package consumers continue to use the standard renderer.

A follow-up Ganesh probe sampled the reduced Gaussian result directly
when compositing atlas cells. It eliminated 13.98–14.45 MB of declared
full-resolution output targets and two framebuffer binds per frame.
Against a matched control that also resolved a full-size target,
packing-inclusive GPU completion fell from 17.67 to 16.27 ms at the
median and from 20.52 to 19.91 ms at p95. The largest channel
difference was two out of 255 between those two paths and four against
independent stock filters. The remaining gap to 60 Hz in the live
dense run is larger than the time saved by this offscreen change.

A separate device probe compared packing cached children into the
first reduced Gaussian surface with packing a full-size atlas and
then running Skia's original first resample. All ten half-scale cases
matched exactly. In the two single-step cases the largest difference
was two out of 255 with tightly cropped sources and one with padded
sources. The reduced active targets occupied 3.50–4.71 MB. Skipping
the full-size source would remove 14.02–14.50 MB of declared targets.
The probe stopped after the first resample. The remaining passes
would need to continue using the original fractional sampling bounds.

A follow-up passed the directly packed half-scale surface to the
original remaining Gaussian passes and kept their fractional bounds.
Ten of the twelve tested incoming or outgoing groups used the direct
path. The two single-step cases kept the full-size source. All six complete
1080 × 2256 outputs matched the full-source control pixel for pixel
on the S20. This was a standalone Ganesh comparison.

Twelve alternating warmed pairs then timed that complete offscreen
workload on CPU 0 with the same prewarmed source textures and zero
timing readbacks. Completion fell from 14.46 to 11.44 ms at the
median, with a 1.60 ms median paired improvement. Eleven pairs
improved. Nearest-rank p95 was 22.80 versus 16.83 ms.

Median declared source and intermediate requests together fell
from 19.34 to 5.07 MB. The reported shared resource cache size stayed
at 108.46 MB across both paths. The offscreen frame saved work before
GPU completion.

A live same-APK comparison then used the existing full-input atlas
in both arms and enabled reduced packing in one arm. In three
branch-verified screenshot pairs, the 2,021,760 content pixels matched
exactly. The dense candidate used retained source textures. Both
settings used ordinary single-row painting in the fallback control.

Eight untraced 60 Hz launches ran in both orders on CPU 0. The first
control launch went from thermal status 0 to 1. The other three in
that order stayed at 1, and all four in the reverse order stayed at 0.

| Metric, median across launches | Full-input atlas | Reduced-input atlas |
| --- | ---: | ---: |
| Steady raster p50 | 12.43 ms | 11.02 ms |
| Steady raster p95 | 32.72 ms | 28.52 ms |
| Steady raster p99 | 35.83 ms | 32.15 ms |
| Steady presentations per second | 45.54 | 48.66 |
| First moving presentation | 434.84 ms | 409.30 ms |

Every reduced-input run had lower raster p95 than every control run.
Steady presentation gaps still reached about 34 ms at p95. The
additional gain applies to the tested live six-row animation with
cached children and leaves a gap to the 16.67 ms frame budget.

A separate cold diagnostic kept reduced input active and changed
only the three-program opening preparation. The first moving
raster was 354.11 ms in the control and 353.05 ms with preparation.
The control linked seven programs in that frame, totaling 229.06 ms
inside driver links. The prepared launch reused one of those exact
programs and spent 223.89 ms linking the other six. Two of those six
links accounted for 141–156 ms across the two diagnostic launches.
The opening program set from the single row covered only part of
the dense renderer's first-use work.

A separate source capture retained both of those expensive
descriptors and their GLSL. They use a sixteen-tap separable Gaussian,
one sampling the texture interior and one clamping both axes. The
later clamped 2D Gaussian also matched a descriptor and both shader
stages generated by a previous generic DDL probe on the S20.

An updated generic probe generated all three exact descriptors and
matched the captured vertex and fragment source for each. Recording
took 15 ms with zero draws or driver links. Compiling all four generated
programs took 391 ms in that standalone run, with 302 ms inside driver
links. The program preparation moves that driver work ahead of the
animation. The live dense replay tests the resulting frame timing.

The targeted four-program launch imported both sixteen-tap programs
and the texture copy in the first moving raster at progress 0.134136.
In the matched diagnostic that frame fell from 357.69 to 154.93 ms,
and time in driver links fell from 225.62 to 67.18 ms. The clamped 2D
program also imported during the opening replay.

Eight untraced launches compared preparation off and on in both run
orders. Each used the same half-input atlas, ARMv7 APK, CPU 0,
60 Hz display and thermal status 0.

| Metric, median across launches | No preparation | Four dense programs |
| --- | ---: | ---: |
| Startup log to first visible Flutter callback | 321.56 ms | 341.76 ms |
| First moving raster time | 348.18 ms | 148.69 ms |
| First moving presentation | 397.58 ms | 204.80 ms |
| Longest opening presentation gap | 355.38 ms | 185.96 ms |
| Opening presentations | 4 | 6.5 |
| Steady raster p95 | 30.88 ms | 29.35 ms |

The dense preparation reduced the opening stall in both run orders.
Steady presentation gaps remained about 34 ms at p95. Separate stills
at progress 0.134136 and 0.990083 confirmed the targeted imports and
matched all 2,021,760 content pixels per phase.

A separate comparison kept those four opening programs in both
arms and added five later programs in one arm. The native diagnostics
confirmed each later program changed from a stock driver link to an
import during a moving dense raster. Those links totaled 278.88 ms
in the control. The imports totaled 4.75 ms in treatment.

Across eight untraced launches at thermal status 0, the four-program
arm delivered 6–7 presentations in the first 750 ms and the
nine-program arm delivered 17–22. Median opening presentations
rose from 6.5 to 19.5. Median opening raster p95 fell from 160.50
to 39.30 ms. The longest opening gap was 185.91 versus 177.58 ms,
with different directions in the two run orders. Startup to the
first visible callback was 326.25 versus 331.46 ms, and steady raster
p95 was 26.95 versus 27.52 ms. Three fixed-phase comparisons at
0.928001, 0.991126 and 0.994477 exercised all five additional
programs across the captures. All 2,021,760 content pixels per
phase matched exactly.

### Cached source experiments

A compact fixed shader blended adjacent source resolutions and reduced
fragment work at wide blur radii. On the S20 FE at 3×, one little core and
Skia, warm raster p95 fell from 21.01 to 9.89 ms. Preparation took 247 ms
and used 2.62 MB of source images. First raster completion including
preparation rose from 133 to 261 ms, so this prototype is unsuitable
for a fresh transition.

Deferring the same snapshots to the GPU with `Picture.toImageSync`
reduced UI-side preparation from 247 to 27 ms. In a fresh comparison
from the same APK, first moving raster completion took 120 ms with
the live filter and 198 ms with deferred snapshots. Warm raster p95
fell from 19.18 to 8.91 ms, and presentation gaps over 25 ms in the
steady window fell from six to zero. The prototype used static source
drawings and took longer to show its first result. It remains outside
the live renderer.

Packing the two endpoint pyramids into one GPU atlas reduced preparation
from 36 to 33 ms in a separate ARMv7 Skia comparison on the S20. Three
matched frames differed by at most two RGB levels from separate textures.
The atlas used 4.97 MB instead of 2.62 MB, increased warm raster p95 from
8.74 to 9.85 ms and shifted first moving raster completion from 227 to
251 ms in the fresh runs. The same APK retained its performance advantage
with separate textures after relaunch. The atlas stayed experimental.

A shorter compact shader used 16 bilinear reads per source level
instead of 25. One fresh ARMv7 Skia comparison on S20 CPU 0 reduced
time from preparation through the second presentation from 450 to
402 ms. The shorter shader still left 186 ms between its first two
presentations. Steady raster p95 rose from 8.92 to 9.37 ms, with the same
2.62 MB texture footprint. The live renderer remained faster to start.

Sharing one downscaled output between the two compact blur draws kept
the same shader. Raster p95 for the part of the curve with two broad
blurs fell from 8.40 to 7.83 ms. Across the complete steady replay,
raster p95 was 9.25 ms with separate targets and 9.39 ms with the shared
target. Neither run recorded a presentation gap over 25 ms in that
window.

A shader-free prototype drew a weighted 3 × 3 texture atlas against the
exact Gaussian control. In one fresh ARMv7 Skia pair on S20 CPU 0, warm
raster p95 fell from 22.92 to 11.08 ms and the longest initial presentation
gap fell from 372 to 135 ms. The first visible frame, including preparation,
took 216 ms with the atlas and 175 ms with the exact filter. The atlas held
2.62 MB of source textures and used static drawings. It stayed experimental.

Generating the atlas's low-resolution images on demand shortened the
first visible frame from 246 to 164 ms in a separate S20 comparison,
including preparation. The first display timestamp after an observed
blurred raster moved from 365 to 350 ms, and the longest early gap grew
from 102 to 169 ms. Both runs skipped the opening blur phases and retained
2.62 MB of texture data. Steady raster p95 was 11.0 ms eager and 11.2 ms lazy.

A stock-canvas Kawase pyramid reused texture and blend programs instead
of Gaussian programs. In one fresh S20 CPU 0 pair against the exact live
filter, its first visible frame took 266 ms including preparation, up from
175 ms. The first confirmed moving raster at the same progress finished
at 290 ms instead of 540 ms. The gap between the first two presentations
fell from 389 to 51 ms and warm raster p95 fell from 19.56 to 10.27 ms.
The prototype retained 2.62 MB of texture data and the live filter still
displayed the initial frame sooner.

A quarter-resolution packed atlas cut retained texture data from
2,620,800 to 161,280 bytes and cut source capture jobs from six to three.
In a separate static-canvas fixture at thermal status 1, the first
presentation at matched moving progress took 221 ms with zero blur,
553 ms with live Gaussian, 494 ms with the packed atlas, and 503 ms
with lazy packed capture. These timings include preparation. The eager
atlas showed its first sharp frame at 206 ms, compared with 147 ms for
the live and lazy modes. The atlas variants still delayed the first blur
frame considerably and used static snapshots of both children.

A mixed-density CPU texture cache reduced warm raster p95 from 20.22
to 9.78 ms. It increased request-to-first-moving-frame completion from
361 to 727 ms and held 3.46 MB per pair plus sharp images. That approach
also needs content prepared ahead of time to be useful.

Another prototype drew the sharp row from the same texture used for the
first moving frame. With one smaller copy of that texture, the first
moving frame took 10.0–10.4 ms in a host raster-and-readback check. The
earlier fitted prototype took 10.6–10.8 ms and the exact Gaussian took
5.4–6.1 ms in that check. The sharp frame took 15.2–15.6 ms with the new
prototype and 12.6–13.6 ms with the exact Gaussian. At the first moving
phase, the largest RGB difference was 10 out of 255. It still needed a
fresh capture to create the visible texture and held another 115,520
bytes for the blur sources. This variant was measured on the host only.

### Background shader preparation

A private Android service rendered the same blur through a second Skia
engine and a GPU-backed `ImageReader`. The starting foreground kept
painting a small moving marker while the service rendered. On the API 26
SwiftShader emulator at 1080 × 1920 with one virtual CPU, the worker
populated 13 early shader-cache files compared with three in the control.
Foreground startup raster p95 rose from 19.90 to 73.63 ms, and maximum
raster time in the first blur window rose from 46.48 to 94.66 ms. This
compares software GPU workloads. The second engine stayed experimental.

A smaller Android experiment captured the GLSL and Skia cache keys for
the synthetic row, then compiled those programs on a background thread
with its own EGL context. All 15 binaries matched stock Skia's cache
entries byte for byte on the same S20 FE, engine and driver. In a traced
launch, the foreground loaded all 13 programs needed during the first
three seconds of playback from that cache, eliminating 507 ms of summed
driver linking. First-vsync raster fell from 144 to 40 ms. The worker
finished before playback, and the full-worker trace ended at a lower
thermal status than that control.

A second experiment kept the foreground moving from startup and ran the
compiler after its first frame. Foreground threads used CPU 0 and the
compiler used CPU 1. In a fresh disabled, enabled, enabled, disabled
comparison at thermal status 1, the first 750 ms of playback recorded
16–19 presents with the worker disabled and 41–42 with it enabled. The
largest gap fell from 152 ms to 34–51 ms. During the earlier startup
window, the largest gap was 18–34 ms with the worker disabled and 34 ms
with it enabled. This covers trained program keys for one renderer and
GPU driver. The native compiler stays experimental.

The same training records produced zero binaries on an API 26 ARM64
emulator. The S20 sources targeted GLSL ES 3.20, and the emulator's
SwiftShader-backed GLES 3.1 context rejected them. This confirms that
the records need a compatible driver and shader language profile.

Training on the API 26 emulator recovered all 15 of its own program keys.
Only ten also appeared in the S20 capture. Stock Skia deliberately used
GLSL ES 1.00 on this emulator. The worker linked the matched source but
failed binary reload verification for all 12 attempted programs. In a
separate cache-retained launch, stock Flutter also read its own cache and
fell back to driver linking on all 11 playback cache hits in the first
three seconds. These checks isolate binary reuse, which failed even
with renderer-matched source and cache keys.

One fresh comparison reused the plain swap's programs for a swap with
composited children. The largest initial gap fell from 220 to 135 ms,
with 18 and 30 observed presents, respectively. In a separate `Motion`
pair, the enabled run had a shorter peak raster time. The control had a
629 ms raster frame and captured five presents in the first 750 ms, so
this pair needs replication to estimate the gain for ordinary `Motion`.

### Drawing directly at reduced resolution

An alternate layer tree transformed the live child to the kernel's
working resolution before filtering and upscaled the result afterward.
This removed the downsampling filter from the current live renderer.
Three matched S20 frames had RGB RMS differences of 1.08–1.64 levels out
of 255 and a maximum difference of 19 levels.

In a fresh S20 CPU 0 comparison in current, direct, direct, current
order, the largest initial presentation gap increased from 169 ms in
both current runs to 203 ms in both direct runs. Steady raster p95 rose
from 12.52–13.33 to 18.51–19.95 ms. On the one-vCPU API 26 SwiftShader
emulator, early peak raster time fell from 309 to 119 ms in one launch
pair and from 47 to 41 ms in the reverse-order pair. Steady raster p95
ranged from 22.06 to 22.22 ms for the current path and from 22.21 to
23.46 ms for direct rendering. Live drawing at reduced resolution did
not carry the emulator's early improvement to the physical GPU.

Using fixed half-octave source sizes while compensating the Gaussian
radius recovered steady performance in a separate S20 pair. Raster p95
fell from 17.41 to 12.74 ms, while the longest early presentation gap
increased from 152 to 220 ms. Both launches used CPU 0 and ended at
thermal status 0. In 20 GPU clock samples per launch roughly 430 ms
apart, the vendor-reported ceiling was 377 MHz in 13 samples and 800 MHz
in seven. Reported active clocks stayed between 156 and 377 MHz. This
was an observed range on the S20 FE, with no GPU frequency changes made
by the benchmark.

Both direct variants generated the same additional eight-tap Gaussian
program. The fixed-size variant shared 13 of its 14 Skia cache keys with
the current path. Precompiling just the additional program took 110 ms
on a background little core. In one fresh fixed-size pair, the largest
early gap was 203 ms with that worker disabled and 237 ms with it
enabled. Warming this program alone did not remove the cold stall.

A transparent guard band allowed clamp sampling in a separate fixed-size
comparison. Three stills differed from decal sampling by at most three
channel levels. On the S20 at thermal status 1, clamp raised the number
of Skia cache entries from 14 to 20, increased the largest observed early
gap from 203 to 288 ms, and raised steady raster p95 from 10.75 to
14.17 ms.

### Replacing the Gaussian with resampling

Four alternating half-pixel bilinear shifts at reduced resolution
approximated the Gaussian using only stock texture sampling. Intermediate
nearest-neighbor transforms kept Skia from merging the shifts into a
single transform. The host check covered seven phases at 2× and 3×.
At 3× the largest RGB difference from the exact Gaussian was 16 levels
for the location row and 19 for opposing opaque rectangles. The current
renderer differed by 12 and 25 levels, respectively, in the same check.

Four fresh launches on the 60 Hz S20 used one ARMv7 Skia APK at thermal
status 0. Substituting resampling for the Gaussian reduced the final
program cache inventory from 17 entries to 15. The longest gap in the
first 750 ms grew from 152–169 ms to 186–203 ms. Steady raster p95 grew
from 14.46–15.46 ms to 23.20–23.91 ms, and opening presents changed
from 17–19 to 20–21. The resampling path stayed experimental.

### Verifying Gaussian dispatch

An ARMv7 profile engine experiment redirected the older Ganesh blur
helper to draw the entire destination rectangle in a single pass.
The pinned engine routes widget image filters through
`GaneshBackend::findAlgorithm` and `SkShaderBlurAlgorithm::renderBlur`.
Both APKs therefore used the same blur dispatch in the location-row
benchmark.

The corrected ARMv7 profile engine changed the split directly in
`SkShaderBlurAlgorithm`. Live onboarding diagnostics confirmed both
clamp and transparent-border branches at a 1,080 × 2,256 Flutter
viewport and device pixel ratio 3. Four fresh 60 Hz launches used the
same APK, one little core, and thermal status 0. Diagnostics were off
during timing, and the first moving frame had the same progress in
all four launches.

| Active draw path | First moving presentation | Longest opening gap | Steady raster p95 |
| --- | ---: | ---: | ---: |
| Stock interior and edge draws | 189.29–223.05 ms | 152.09–186.05 ms | 9.92–11.55 ms |
| One strict draw | 216.85–218.60 ms | 169.03–169.33 ms | 10.13–10.57 ms |

The strict draw's timing fell within the stock run-to-run range. A
matched still at progress 0.08 exercised the same radius-6 clamp
configuration in both lanes and matched pixel for pixel. Separate stills
at progress 0.134 and 0.525 matched on the stock sampling path. A second
capture at 0.134136 returned a blank control crop and was excluded.
The strict draw stayed experimental.

### Separating blur from crossfade cost

The same ARMv7 S20 FE profile APK ran the zero-blur crossfade, current
blur and exact Gaussian in both orders from fresh app data. All runs
pinned the app to CPU 0 at 60 Hz and finished at thermal status 0. The
opening columns use actual presentations in the first 750 ms. Steady
raster p95 uses Flutter frame samples from seconds 3.0–5.1.

| Renderer and effect | Opening presents | Longest opening gap | Steady raster p95 |
| --- | ---: | ---: | ---: |
| GLES, zero blur | 40–41 | 51 ms | 7.48–7.57 ms |
| GLES, current blur | 14–21 | 152–186 ms | 11.03–17.62 ms |
| GLES, exact Gaussian | 13 | 389–390 ms | 17.09–18.02 ms |
| Software, zero blur | 28–30 | 34–51 ms | 34.13–34.84 ms |
| Software, current blur | 6 | 203–220 ms | 170.32–203.90 ms |
| Software, exact Gaussian | 5 | 203–220 ms | 216.06–219.60 ms |

The zero-blur control kept the same children, opacity change and motion.
It shows that skipping the GPU shader compiler by using Flutter's
software renderer still leaves a much larger steady cost on the S20.

Separate traces confirmed the backend and split the work. The opening
GLES current-blur window had ten shader compilation slices totaling
502 ms, including 371 ms in nested driver links. The zero-blur trace
had one compile totaling 33 ms. The software traces had no GLES
compilation. Steady `LayerTree::Paint` averaged 14.0 ms for zero blur
and 84.9 ms for current blur, with software present calls averaging
8.6 and 11.1 ms, respectively. Both software traces ended at thermal
status 1. The GLES traces ended at status 0 for current blur and 1
for zero blur, so the untraced table is the matched timing comparison.

The one-vCPU API 26 emulator showed a different balance. In two traced
orders on software Skia, subtracting the mean zero-blur `LayerTree::Paint`
cost gave a steady blur cost of 8.86 ms for the exact filter and 5.25 ms
for the current filter. The first-window reduction was smaller and varied
by order. On GLES backed by SwiftShader, native buffer swaps accounted
for most of the raster time. In a separate no-trace replay, the current
blur presented 33 frames in the first 750 ms, compared with 38 for zero
blur. The emulator results isolate CPU paint and presentation costs in
its software drivers.

A six-launch check on the same class of emulator used a 720 × 1280 render
surface at 2× device density. In one fresh run per mode, software raster
p95 was 15.90 ms for zero blur, 16.96 ms for current blur, and 17.60 ms for
the exact filter. GLES backed by SwiftShader recorded 19.25, 31.18 and
29.21 ms, respectively. This capture has no comparable SurfaceFlinger
present counts. These software backends and the host CPU are separate
from the Mali GPU and Cortex-A55 used in the S20 comparison.

### Retaining recordings during a fade

The shared effects renderer can update opacity without recording the
same child again when a visible transition has no blur or transform.
The test kept the location row's ancestor translation and disabled its
blur. The one-row and six-row comparisons used separate fresh ARMv7 Skia
launches on S20 CPU 0 at 60 Hz. Each pair was matched at thermal status 0.

| Zero-blur workload | Child paints during replay | Steady raster p95 | Steady presents | Gaps over 25 ms |
| --- | ---: | ---: | ---: | ---: |
| One row | 532 → 116 | 8.90 → 6.23 ms | 124 → 124 | 0 → 0 |
| Six rows | 2,514 → 666 | 23.48 → 5.25 ms | 102 → 124 | 22 → 0 |

Steady numbers use seconds 3.0–5.1. The longest opening presentation
gaps stayed near 51 ms for one row and 101 ms for six. A widget
regression test matched all pixels against ordinary Flutter opacity at
six phases, including overlapping translucent children. Separate tests
covered child repaint requests and transitions into and out of blur,
translation and sharp endpoints.

### S20 under a second GLES workload

A warmed offscreen GLES worker on CPU 1 alternated texture passes
with quiet periods while the benchmark stayed on CPU 0. The control
kept the same worker and used a 1 × 1 viewport. The loaded case used a
768 × 768 target. All eight fresh launches used 60 Hz and thermal
status 1. Sampled active GPU clocks peaked at 377 MHz while the
vendor-reported ceiling varied between 377 and 800 MHz.

| Effect and worker load | Opening presents | Longest opening gap | Steady raster p95 |
| --- | ---: | ---: | ---: |
| Zero blur, tiny worker | 39–41 | 51–68 ms | 7.90–7.94 ms |
| Zero blur, textured worker | 40–41 | 51 ms | 7.86–8.80 ms |
| Current blur, tiny worker | 20 | 170–186 ms | 14.41–18.21 ms |
| Current blur, textured worker | 11–17 | 186–203 ms | 17.96–18.38 ms |

The worker spent 9.5–10.0% of elapsed time between submitting commands
and observing its fence in the tiny control and 18.9–19.6% in the loaded
condition. That includes queue and CPU latency. The GLES timer queries
did not yield nonzero durations, including in a separate delayed-query
diagnostic. In a worker-only calibration at a sampled 156 MHz active
clock, aggregate vendor GPU busy rose from a median of 2% to 5%.
This was mild shared-GPU pressure. Fence duty includes time outside GPU
execution. The opening counts use complete presentation timestamps.
The common steady presentation window from seconds 3.0–4.25 had 74
presents in every sharp and tiny-worker blur run, and 72–73 in the
loaded blur runs. Some captures missed the tail of the full steady
window, so the table uses Flutter raster timing for that comparison.

A separate worker-only calibration used four passes on a 1,024 × 1,024
target per scheduled batch. It measured 50% vendor-reported GPU busy
and 46% clock-normalized activity over 1.88 seconds at 156 MHz. The
phone stayed at thermal status 0, and its reported GPU ceiling was
800 MHz. This calibrates the additional workload in isolation.

The four-pass worker then ran alongside the Android Ganesh
transparent-border specialization. The foreground used CPU 0, the
worker used CPU 1, and the monitors used CPU 2. Eight fresh launches
used the same ARMv7 APK in off/on/on/off and on/off/off/on order.
All used 60 Hz, a 1,080 × 2,256 Flutter viewport at device pixel ratio
3, and thermal status 0. A separate diagnostic pass confirmed the
specialization ran during playback.

| Metric, median across launches | Stock | Specialized |
| --- | ---: | ---: |
| First moving raster time | 192.42 ms | 163.39 ms |
| First presentation after the moving raster completed | 248.40 ms | 215.27 ms |
| Longest opening presentation gap | 203.44 ms | 177.73 ms |
| Steady raster p95 | 15.43 ms | 17.77 ms |
| Steady presentation interval p99 | 17.45 ms | 17.17 ms |
| Steady presentations per second | 56.25 | 55.35 |

Steady vendor GPU busy medians were 50% and 52%, and clock-normalized
hardware activity was about 49–50% in both lanes at 156 MHz. One stock
run's median was 48%. Excluding it preserves the direction of the cold
improvement and steady raster regression. Whole-device active cycles
per second rose by 0.5% while recorded worker draws per second rose by
2.5%. The shorter opening gap came with higher steady raster p95 and
slightly fewer presentations per second. The specialization stayed
experimental.

### Mali hardware counters

Arm libGPUCounters sampled the S20's Mali-G77 at 10 ms intervals.
The sampler ran on CPU 1 while the ARMv7 Skia benchmark stayed on
CPU 0 at 60 Hz. Two fresh runs per condition compared the live blur
with an otherwise matching zero-blur crossfade at thermal status 0.
The counters cover the whole GPU, including display composition.

| Counter over seconds 3.0–5.1 | Zero blur | Live blur |
| --- | ---: | ---: |
| GPU active cycles, millions | 10.32–10.48 | 25.39–25.41 |
| Fragment active cycles, millions | 54.67–54.96 | 141.53–142.66 |
| Texture issue cycles, millions | 11.77–11.78 | 90.65–91.90 |
| External read bytes, MB | 38.52–38.69 | 40.34–41.22 |
| External write bytes, MB | 15.04–15.27 | 27.19–27.40 |

The largest opening gap was about 152 ms in both sampled blur runs.
GPU active cycles were zero in 8 and 10 of the 14 full samples inside
those gaps. A separate run without the sampler also recorded a 152 ms
gap. Median sampler calls took 84–90 microseconds. Steady raster time
varied across launches, so the control only bounds the opening
measurement's sensitivity to sampling.

In a separate Perfetto capture, seven raster-thread driver links totaled
347 ms in the first 750 ms. All 26 complete 10 ms counter samples
within its six longest links had zero GPU active cycles. The trace
transfer was cut short after the complete opening window. The tracing
run's presentation gaps were longer than the untraced runs.

The same counter setup also measured six synchronized rows in fresh
independent, grouped, grouped, independent order. During seconds
3.0–5.1, independent swaps produced 49–53 Flutter frames at
65.20–66.56 ms raster p95. A swap of the whole column produced
112–121 frames at 19.51–23.44 ms. Dividing the global counters by
Flutter's frame count accounts for the difference in cadence. These
ratios also include GPU work outside the app.

| Counter per Flutter frame | Independent | Grouped |
| --- | ---: | ---: |
| GPU active cycles, millions | 1.21–1.30 | 0.72 |
| Fragment queue jobs | 67–74 | 12 |
| Texture issue cycles, millions | 4.60–4.89 | 6.27–6.33 |
| External read bytes, MB | 2.49–2.66 | 0.98–0.99 |
| External write bytes, MB | 1.30–1.37 | 0.94 |

Holding the crossfade at its midpoint isolates the cost of a changing
child from changes in blur radius and opacity. A replay moved the same
row with either a stationary or a rotating 42 dp arc in the incoming
child. In four fresh runs at thermal status 0, the stationary case
recorded 7.41–7.75 million GPU active cycles and 188–228 fragment jobs
over seconds 3.0–5.1. The rotating case recorded 26.37–27.44 million
active cycles and 2,836–2,948 jobs. The warm presentation counts were
123–124 and 119–123, respectively. This measures the cost of refreshing
the filtered content in the current path.

### Repeatedly changing blur sources

A separate engine prototype waits for a second sighting of a child
recording before creating a source cache image. In the rotating-arc
scene at fixed progress, stock created and drew 90 source cache images
in a traced steady window with 90 recorded incoming paints. The prototype
skipped 121 admissions in its corresponding window with 121 incoming
paints and created no source cache images. A deterministic still
repainted the arc at a fixed angle in both lanes. The crop differed by
at most two levels per 8-bit channel and had an RGB RMS difference of
0.21 levels.

Timing without tracing used the same ARMv7 APK on CPU 0 at 60 Hz and
thermal status 1. Only the admission flag changed.

| Blur scene | Stock steady raster p95 | Delayed admission steady raster p95 |
| --- | ---: | ---: |
| Rotating arc, fixed progress, four launches | 17.84–20.64 ms | 12.71–16.22 ms |
| Stationary arc, fixed progress, one pair | 5.95 ms | 5.18 ms |
| Rotating arc, varying blur and opacity, one pair | 17.63 ms | 18.16 ms |

The varying-progress pair presented 122 and 117 frames in the steady
window and had about a 203 ms opening gap in both lanes. A separate
sampled fixed-progress pair had about 222,000 active GPU cycles per
Flutter frame in both lanes. Global external writes fell from 336 to
288 kB per Flutter frame. That pair had similar presentation counts,
and its raster p95 rose from 16.95 to 18.58 ms. Waiting on cache admission
removed confirmed one-use allocations and improved two untraced
fixed-progress runs. The varying-progress pair and the sampled pair
did not reproduce that timing improvement. The engine change stayed
experimental.

A stock-engine prototype recorded the filter in the child's drawing
only after consecutive child repaints. Diagnostics confirmed that it
resumed retaining the drawing when the repainting stopped while blur
was still visible. In four untraced 60 Hz launches on CPU 0 at thermal
status 0, fixed-progress raster p95 fell from 16.01–16.21 to
11.47–11.48 ms. Its opening presentation gap grew from about 34 to
101 ms. With varying blur and opacity, raster p95 rose from
15.96–18.37 to 18.12–19.25 ms and the opening gap grew from
186–203 to 220–237 ms. The stationary control recorded 5.51 and
5.71 ms raster p95. The active fixed-angle still differed by at most
five levels per 8-bit channel, with an RGB RMS difference of 0.31
levels. The stock-engine prototype stayed experimental.

### Translation and shader compilation

Six fresh S20 FE CPU 0 trials compared the same blurred crossfade with
its usual fractional translation, translation rounded to physical
pixels, and no translation. All trials ended at thermal status 0. The
longest first-750-ms presentation gaps were 169–203 ms for fractional
translation and 152–169 ms for each of the other modes. The slower
fractional run also had a slower pre-transition baseline. All six
trials generated the same 17 Skia program cache keys. Rounding the
translation or removing it did not eliminate the cold program variants.

The scheduler trace from the earlier one-core GLES run showed why the
affinity restriction matters. Across the ten opening program links,
the raster thread spent 108 ms on CPU, 195 ms runnable and 67 ms
asleep. A Mali compiler thread in the same app process used 205 ms
on CPU 0 during those link intervals. The one-core setup therefore
makes the driver compiler and Flutter's raster thread compete for
the same core as well as limiting the threads themselves.

Four fresh launches at thermal status 1 then compared that setup with
only the Mali compiler thread moved to CPU 1. The largest opening gap
fell from 152–169 ms to 135 ms in both split runs. Opening presents went
from 13–16 to 20–25. Steady raster p95 was 11.3–11.9 ms with both
threads on CPU 0, and 11.8 and 31.8 ms in the two split runs. The split
therefore improved opening presentations in this test without a
consistent steady benefit.

Separate scheduler traces confirmed Flutter raster stayed on CPU 0
throughout. Its runnable time during opening driver links fell from
135 to 21 ms. Total link time was 279 ms across eight spans in the
control and 260 ms across nine with the compiler on CPU 1. The traced
control ended at thermal status 1 and the traced split at 2. CPU
affinity was changed only inside the test app.

A stock-engine proof moved the same Motion translation from a child
transform layer to the image filter's offset. A/B launches used
whole-device-pixel motion on CPU 0 at 60 Hz and thermal status 0.
When blur and translation both animated, raster p95 went from 10.80
to 8.86 ms and from 10.44 to 8.81 ms in the two matched pairs. The
steady presentation counts were 168 and 169 for the control and
169 in both offset runs. With fixed blur, one pair improved and
one regressed.

Separate branch-verified screenshots used a 24-physical-pixel
translation, opacity 184/255, and a hard clip. All 155,488 pixels
in the active crop matched. This prototype assumes a stable ancestor
transform and has experimental status.

### Changing how the driver links Gaussian programs

A standalone ARMv7 EGL fixture compared 15 GLSL programs captured
from the location-row scene. On the S20's Mali-G77 r38p1 driver, both
fresh CPU 0 processes reported thermal status 0 and 35.6 °C. The driver
did not expose `GL_KHR_parallel_shader_compile`. Checking link status
after each program took 772 ms in total, with 665 ms inside
`glLinkProgram`. Deferring the status checks took 753 ms in total,
including 639 ms inside `glLinkProgram`. Status calls themselves took
less than 0.14 ms in either order. The pair showed no clear benefit to
batching the checks on this driver.

Three pairs among nine Gaussian programs differed only in the
compile-time loop limit. Replacing it with a uniform saved one program
per pair in a standalone fixture. Both separable pairs matched
byte for byte on the S20. The 2D pair differed by one 8-bit channel
level in 3–10 of 1,920 pixels, depending on the radius. Median paired
fence-time ratios for the separable variants ranged from 0.85 to 1.18
across the four family and radius combinations. GPU timer queries did
not yield valid samples. The change would require a Skia engine build
and needs a workload-level gain to justify replacing fixed loops.

An alternative put the additional constant-index taps behind a single
uniform branch. It preserved all 16 RGBA8 comparisons in the S20 fixture,
including chained draws and nonzero sentinel weights. Replacing two
clamp programs with one reduced their combined setup from 109–111 ms to
69–73 ms. The first individual combined program took longer to build
than the first fixed program. Paired fence times remained variable,
with median ratios of 1.10 for both clamp radii and 0.99–1.12 for decal.

Arm's offline compiler estimated the same texture cycles at each radius
on the Mali-G31, G52, G77, T720, and T830. The clamp branch left estimated
occupancy unchanged on all five. The decal branch lowered estimated
occupancy on the T720 and T830 from 100% to 50%, while reducing
estimated load/store cycles. With the captured GLSL ES 1.00 shaders,
specializing the fixed two-iteration decal shader for a transparent
border reduced estimated arithmetic cycles from 18.00 to 12.25 on
T720 and 9.63 to 7.13 on T830 at the same estimated occupancy and
texture cost. These are offline compiler estimates. Neither legacy GPU
was tested on a phone.

A larger 288 × 52 GLES fixture measured the constant-index branch on the
S20 with Arm hardware counters. All 16 RGBA8 comparisons still matched,
including chained draws. In six paired rounds of 48 draws per radius and
tile mode, the median ratio of GPU active cycles to the fixed shader was
0.998–1.015. Median paired ratios for texture issue cycles were 1.00
across all four cases. This isolates shader execution in the standalone
fixture. The engine comparison can measure program linking and full
widget presentation.

The shared kernel was then compiled into the active Android Ganesh
image-filter path. A fresh off, on, off, on replay on the S20 changed
only the runtime flag in the same ARMv7 profile APK. The live row
selected the eight-tap shader for radius-6 clamp and the four-tap
shader for radius-3 decal. Its small 2D blur kept the stock path.
Three paired stills matched pixel for pixel in the compared crops.
The first moving presentation was 189 ms with the flag off and
187–218 ms with it on. The longest opening gap was 152–153 ms off and
152–169 ms on. Steady raster p95 was 10.90–10.93 ms off and
9.69–10.93 ms on. All launches stayed at thermal status 0. The opening
improvement did not reproduce across pairs.
In a separate fresh pair, the final Skia program cache held 15 files
with the flag off and 13 with it on.

A standalone S20 GLES probe replaced two captured separable Gaussian
programs with one sampler and fixed-function additive blending. It
used the same weighted bilinear taps and accumulated into a 96 × 48
half-float target, with conversion to RGBA8 after each axis. All six
pattern and radius comparisons differed by at most one 8-bit channel
level. Both axes stayed on the GPU before the final pixel readback.

In four fresh processes on CPU 0, shader setup took 99.83–111.04 ms
for the two reference programs and 34.32–37.54 ms for the single
sampler. Timed batches of twelve complete filters had paired fence
time ratios of 2.27 for radius 3 and 2.47 for radius 6. This added
about 1.6–1.8 ms per filter at the tested size. The probe used a source
with an existing transparent edge and skipped the copy that an
unguarded source would need. It produced no valid GPU timer samples.
The startup gain and steady penalty describe this native probe.

The transparent-border specialization preserved the tap counts and
sampling coordinates in the S20 fixture. It changed at most one
8-bit channel level in at most four of 1,920 pixels per comparison,
including chains of 48 draws. Median paired fence ratios were 1.01
for two iterations and 1.00 for four. The S20 test showed no steady
gain, and it could not validate the estimates for older hardware.

At 288 × 52 on the same S20, six paired batches per radius gave
GPU active cycle ratios of 0.948 and 0.931 for two and four
iterations. Fragment active cycle ratios were 0.894 and 0.865.
Texture issue cycles stayed at a ratio of 1.00. Median paired fence
times were 1.003 and 1.036 times the stock shader. The pixel checks
differed by at most one channel level in up to 26 of 14,976 pixels.
This confirms that the arithmetic change requires less GPU work in the
isolated fixture.

The same specialization was compiled into the Ganesh texture processor
and activated during the live onboarding replay. Four fresh runs in
off, on, off, on order at 60 Hz and thermal status 0 recorded longest
opening gaps of 152–169 ms off and about 152 ms on. Steady raster p95 was
9.82–10.36 ms off and 11.09–11.23 ms on. The viewport log ran before
layout. The two fixed phases and boundary grid exercised the stock
sampling path, so pixel validation of the specialization comes from
the standalone fixture. The candidate stayed experimental.

### Android EGL cache reuse

A stock S20 FE profile run also created a separate 86,676-byte Android
EGL shader cache in the app's device-protected storage. A fresh training
run populated that file. The isolated replay retained its hash, removed
the dedicated app's Flutter shader cache and preserved Android's separate
HWUI cache. The foreground reported 12 Skia misses and zero Flutter
shader cache hits during the opening window.

| Cache state | Opening presents | Largest opening gap | Total driver linking in first 750 ms |
| --- | ---: | ---: | ---: |
| Both cold | 21 | 169.41 ms | 303.29 ms |
| Android EGL only | 38 | 67.71 ms | 9.80 ms |
| Both warm | 40 | 50.79 ms | 0 ms |

The cold run ended at thermal status 0 and the cached runs at status 1.
This shows reuse after the driver has seen the scene on this S20. The
Flutter-only replay was not captured before the run cap.

### Prewarming the Android driver cache from GLSL

A first-launch prototype compiled 15 captured programs from source in
a temporary EGL context in the same process. It started 150 ms after
the first visible Flutter frame, with the calling thread on CPU 1 and
Flutter pinned to CPU 0. The worker submitted ordinary shader and link
calls, leaving cache ownership to Android's EGL implementation.

Four fresh runs in off, on, on, off order used the same ARMv7 Skia
APK on the 60 Hz S20 FE at thermal status 0. Both cache stores were
empty at launch. The table uses actual display presentations during the
first 750 ms of the motion window.

| Worker | Opening presents | Longest opening gap | Steady raster p95 |
| --- | ---: | ---: | ---: |
| Off | 15, 18 | 152.34, 169.33 ms | 14.75, 9.93 ms |
| On | 41, 40 | 50.83, 50.98 ms | 12.36, 11.74 ms |

The worker ran for 651–669 ms and used 247–252 ms of caller CPU
time. It finished 2.16–2.19 seconds before the transition. A check at
2.3 seconds found the same four Flutter program cache files and no
driver cache file in either condition. Android wrote its cache later
without manual file seeding. The observed startup gap was 34 ms in
all four runs. Excluding the first control launch, which restarted its
activity, activity-to-first-visible took 583.83 ms in the control and
583.88–587.84 ms with the worker.

In a separate trace pair, opening foreground driver links totaled
297.7 ms with the worker off and 15.0 ms with it on. Both runs recorded
zero Flutter shader cache hits in that window. The worker used
258 ms on CPU 1 during its preparation and the raster thread stayed on
CPU 0. The enabled trace transfer ended early after recording the
complete preparation and opening windows.

The experiment covered the same captured programs and driver as the
S20 fixture. Its result requires enough startup time to link the
programs before motion begins. It stayed outside the package renderer.

The API 26 SwiftShader emulator did not expose
`EGL_ANDROID_blob_cache` on the application display. With the
emulator's matching GLSL ES 1.00 sources, the worker linked all 15
programs in 267 ms and finished 2.66 seconds before the transition.
Android created no EGL cache file. Foreground driver links in the
first three seconds numbered 12, 12, and 11 in an off, on, off replay.
The second control also finished its first raster sooner than the
prewarmed run. This configuration showed no attributable benefit.

### Transferring a linked program within an EGL share group

A standalone host probe linked a captured Gaussian program in a
second EGL context in the same share group. The original context drew
with the resulting program handle without loading a program binary.
The draw matched the directly linked reference pixel for pixel. An
unshared control context rejected the same handle. The shader version
directive was adapted from GLSL ES 3.20 to 3.00 for the host.

With direct SwiftShader, a matching warm draw on the worker still
left about 86–88 ms in the original context's first draw. With ANGLE
backed by SwiftShader, the original context's first draw and readback
together fell from about 36 ms to 0.10 ms after the matching worker
draw. The driver and backend determine whether warming one context
also prepares the first draw in its peer. These are standalone host
measurements from one Gaussian program.

The same native probe used an exact GLSL ES 1.00 program captured
from the API 26 emulator. Eight fresh emulator processes used one
virtual CPU, 1.5 GB of memory and ANGLE with SwiftShader. All eight
shared or directly linked draws passed exact readback comparisons.
The first synchronous readback on the original context took
37.57–44.81 ms with direct linking and 37.95–38.46 ms with worker
linking alone. A matching RGBA8 worker draw took 38.10–38.42 ms at
readback and left 0.55–0.62 ms on the original context. A worker
draw to RGB565 left 22.52–23.12 ms on the original RGBA8 context.
Time from starting the fixture through the first filtered result
rose from 125–156 to 180–203 ms with the matching worker draw.
Restarting the emulator between trials isolated the graphics host
process; restarting only the guest executable left warm timings in
this setup.

Two additional API 26 probes released the worker context and pbuffer,
then left the original context idle for ten seconds before binding the
shared program. Both paths reproduced the directly linked pixels. This
verifies that linked programs can remain available to the original
context after releasing the helper in this Android configuration.

An ARMv7 S20 probe ran the captured GLSL ES 3.20 shader without a
source change. Across five link-overlap launches, each original
context submitted two to four fallback draws while the worker's link
and status calls were in flight. One to three window-surface swaps
returned before the link finished. The longest measured fallback
submit and flush was 0.22 ms. Worker links took 14.74–36.10 ms.
With the shared program, the original context's first blur draw
submission took 0.047–0.053 ms. All five filtered readbacks matched
the directly linked comparison. The probe confirms that this driver
can transfer a linked program and continue accepting foreground work
during the link. These timings cover the standalone EGL fixture.

A separate Android profile engine imported one captured exact
descriptor into Ganesh's program cache during the live location-row
blur. The worker prepared the program before motion; the raster
context adopted it only when the descriptor matched. An unrelated
descriptor took the normal creation path. Both timing lanes used the
same signed ARMv7 APK, fresh app data and the same Dart snapshot.
Eight launches ran at 60 Hz, thermal status 0 and device pixel ratio
3, with the Flutter process restricted to CPU 0 during playback.

| Metric, median across launches | Stock | Shared program |
| --- | ---: | ---: |
| Activity creation to first visible Flutter frame | 305.38 ms | 310.08 ms |
| First presentation after the moving raster completed | 204.83 ms | 205.98 ms |
| Longest opening presentation gap | 160.88 ms | 160.86 ms |
| Opening presentations | 16.5 | 18.5 |
| Steady raster p95 | 10.08 ms | 10.08 ms |

The program handoff was observed in the live Flutter replay and in
a still at progress 0.08. The still's 691,200-pixel crop matched the
stock path pixel for pixel. The first control capture returned a blank
scene and was excluded before comparison. The extra opening presentations
came with the same median longest gap. This experiment prepared one
captured program, so the effect of preparing a larger set remains open.

An instrumented pair localized that result. The stock lane reached
the captured program about 221 ms into playback. Its driver link
took 40.31 ms within a 48.51 ms shader-creation scope. The shared
lane imported the same program at 240 ms into playback. That import
had a 0.64 ms shader-creation scope with no nested driver link.
The first moving raster had already finished in both lanes, at
195 ms in stock and 202 ms in the shared lane. Three earlier links
inside the first moving raster took 77.21 ms in stock and 94.81 ms
in the shared lane. The trace identified the exact adopted program;
it did not include descriptors for those three earlier links.

### Learning an early shader set from live rendering

An experimental Android Ganesh engine recorded the exact GLSL and
descriptors for ordinary driver links during the location-row replay.
One fresh S20 training session saved twelve programs in a 25,544-byte
sidecar. Its first moving raster included three recorded links of
17.97, 43.30 and 18.57 ms. Diagnostics on later launches showed the
raster context importing all three during the first moving frame. All
ten imported opening keys matched programs used by stock.

Eight 60 Hz replays restored the same sidecar, Flutter program cache
and Android EGL files before every launch. Playback used CPU 0 at
thermal status 0. The renderer and Dart code were the same in both
lanes. The fixture recorded the first-visible event at app startup;
timings below are relative to animation playback.

| Metric, median across launches | Stock | Learned cohort |
| --- | ---: | ---: |
| First moving raster time | 39.36 ms | 38.61 ms |
| First moving presentation | 89.63 ms | 95.77 ms |
| Longest opening presentation gap | 50.82 ms | 50.74 ms |
| Steady raster p95 | 8.95 ms | 9.20 ms |

A separate pair restored the same learned and EGL files with only
the Flutter Skia cache omitted. The first moving raster fell from
47.08 to 29.83 ms, while the next actual presentation went from
96.44 to 101.41 ms and steady raster p95 rose from 11.43 to 18.20 ms.
The ordinary trained-cache comparison showed similar opening gaps.
The replay worker links programs only and expires unused programs
after eight seconds. These runs exercised blur immediately after
launch, within that retention window.

On the API 26 ARM64 emulator, the same experimental source saved
12 learned programs in 31,168 bytes and imported ten during the
verified replay. Eight timing launches each booted a fresh graphics
host process from the same trained app data. They used one virtual
CPU, ANGLE with SwiftShader, and a 720 × 1,280 viewport at 2×.

| Metric, median across launches | Stock | Learned cohort |
| --- | ---: | ---: |
| Activity creation to first visible Flutter frame | 186.12 ms | 189.13 ms |
| First moving raster time | 313.71 ms | 298.43 ms |
| First moving presentation | 403.57 ms | 419.25 ms |
| Longest opening presentation gap | 350.00 ms | 366.67 ms |
| Steady raster p95 | 19.00 ms | 19.14 ms |

The shorter first raster did not improve presentation in this
software GPU replay. The separate native draw test showed a deferred
pipeline cost on this renderer when the worker linked the program
without a matching warm draw.

### Generating program descriptors before drawing

A native Ganesh probe used its deferred display list recorder to
prepare 24 generic Gaussian blur cases on the S20. It built seven
distinct program descriptors in 22 ms on CPU 0 with no GPU draws or
driver links. A separate compile-only run produced both GLSL stages
for all seven programs and linked them in 480 ms. The driver link
calls accounted for 358 ms of that run. Drawing the same cases to
temporary GPU targets took 492 ms and generated the same seven
descriptors and shader sources.

The generic cases matched two of the 15 program and source pairs
in the earlier onboarding capture, including one of nine Gaussian
programs. None matched the four programs sampled in the historical
opening cache snapshot. That snapshot contained no identified Gaussian
programs. The probe establishes that Ganesh can derive exact programs
without capturing app content. Matching raw descriptor bytes from the
live training run shows the initial geometry sweep covered one of the
three links inside the first moving raster. The other two links were
texture resampling and fade composition programs.

A second 23-case profile varied the physical kernel, backing-store
alignment, mip sampling and opacity placement. It generated all three
first-moving programs with byte-identical vertex and fragment sources.
Across the broader capture it matched eight of 15 programs, including
five of nine Gaussian programs. Recording produced 14 descriptors in
23 ms without links or draws. Compiling all 14 took 822 ms, including
617 ms inside driver links. The three priority links accounted for
97 ms of that driver time. One generic reduced-resolution case
generated all three priority descriptors and one solid-fill descriptor
without using a capture as an input. The generation test ran outside
the Flutter application.

### First-launch preparation in the live replay

An opt-in Android Ganesh engine used one generic deferred blur to
generate the three priority programs in a shared worker context. It
excluded the solid fill and started with an empty learned cache.
In the guarded diagnostic replay, generating the shader packets took
11.27 ms. All three programs were ready about 56 ms after the worker
started. The helper context and pbuffer were released before playback,
and the raster context adopted all three programs during the first
moving frame. Unknown or unfinished programs used the ordinary path.
In a separate live replay, the original context imported all three
programs after 10.42 seconds of idle following helper release.

Eight launches used the same signed ARMv7 APK, fresh app data, a
1,080 × 2,256 Flutter viewport at 3×, thermal status 0 and 60 Hz.
The app ran on CPU 0 during playback. Diagnostics were off for timing.

| Metric, median across launches | Stock | Generated programs |
| --- | ---: | ---: |
| Activity creation to first visible Flutter frame | 317.39 ms | 315.13 ms |
| First moving raster time | 145.61 ms | 22.92 ms |
| First moving presentation | 195.39 ms | 74.39 ms |
| Longest opening presentation gap | 152.18 ms | 118.39 ms |
| Opening presentations | 15.5 | 24.0 |
| Steady raster p95 | 9.67 ms | 9.93 ms |

The two verified stills at progress 0.08 and 0.134136 both imported
all three programs. Each 691,200-pixel crop matched the stock path
exactly. Separate diagnostics placed the largest remaining raster
costs near the end of the curve. A frame near 0.96 linked two
additional programs in a combined 89–93 ms. A frame near 0.99
linked another program for 79–86 ms in two of the captures.
This is an experimental engine build with device-generated shaders.

A separate cold ABBA replay used the same APK alongside the calibrated
four-pass GLES worker. The Flutter playback, worker and counter sampling
ran on CPU 0, CPU 1 and CPU 2 respectively. All four launches stayed at
thermal status 0. The GPU reported 156 MHz and steady vendor busy medians
of 49.5% and 53.0%. Hardware activity estimates were 49.65% and 49.15%.
The exact worker draw-rate difference was under 2%. Independent
diagnostics again confirmed all three programs in the first moving
frame while under load.

| Metric, median across loaded launches | Stock | Generated programs |
| --- | ---: | ---: |
| Activity creation to first visible Flutter frame | 330.74 ms | 318.64 ms |
| First moving raster time | 167.29 ms | 34.34 ms |
| First moving presentation | 231.87 ms | 88.70 ms |
| Longest opening presentation gap | 186.15 ms | 143.82 ms |
| Opening presentations | 12 | 20 |
| Steady raster p95 | 17.78 ms | 17.07 ms |
| Steady presentations per second | 56.70 | 56.65 |

The loaded replay confirms a shorter wait for the first moving
presentation. The longest remaining opening gap was still about
144 ms at the median. The test describes one 60 Hz Android device
with measured GPU contention.

A stronger eight-pass worker increased steady GPU activity. In an
ABBA run at thermal status 1, one launch per arm met both 85–95%
activity checks. They shared a steady GPU clock of 156 MHz, vendor
busy of 88% and 87%, and normalized activity of 86.3% and 86.4%.
Their measured worker rates differed by 1.1%. First moving
presentation fell from 227.98 to 99.84 ms, and the longest opening
gap fell from 186.11 to 152.25 ms. Steady raster p95 was 18.36 and
18.98 ms. The other two launches missed the activity band and one
also changed GPU clocks, so the severe comparison has one qualifying
launch per arm.

A second generation stage targeted the three later programs found
in the first-launch trace. A standalone profile reproduced their
descriptors and GLSL byte for byte. In live diagnostics, the worker
prepared the opening cohort first, then the late cohort. The raster
context imported both sets. Eight fresh same-APK launches at 60 Hz
and thermal status 0 compared the two schedules on CPU 0.

| Metric, median across launches | Opening programs | Opening and late programs |
| --- | ---: | ---: |
| Activity creation to first visible Flutter frame | 308.16 ms | 320.62 ms |
| First moving presentation | 83.17 ms | 77.50 ms |
| Longest opening presentation gap | 118.50 ms | 118.35 ms |
| Opening presentations | 24 | 29 |
| Steady raster p95 | 10.28 ms | 9.82 ms |

The late cohort increased the number of opening presentations. It
moved the largest traced raster stall to another frame near progress
0.979. The two driver links inside that frame totaled 72–93 ms in
three diagnostic launches. At progress 0.992, the runtime imported
two late programs and all 691,200 pixels in the comparison crop
matched the original output. An initial comparison at 0.958 was
discarded after the control activity restarted before the screenshot.

A third stage generated five more programs. It prepared the two that
caused the progress-0.979 stall before the other three. A matched live
diagnostic recorded both shader links in the same frame at progress
0.979556. The control spent 75.59 ms linking them within a 112.15 ms
raster frame. The prepared path imported them in 1.70 ms combined
within a 10.15 ms raster frame. The worker had all five programs
ready 248 ms after kickoff, and live playback imported all five.

At progress 0.979336 the raster context imported both priority
programs. It also imported the expected additional program in a
still at progress 0.652386. Each matched 691,200-pixel comparison
was pixel-identical.

Eight fresh, untraced launches compared the first six programs with
all eleven on CPU 0 at 60 Hz. The stock, tail, tail, stock series
stayed at thermal status 0. The reverse series stayed at status 1.
The treatment's longest opening gap was 33.86–34.02 ms across all
four launches, compared with 101.41–118.57 ms for the six-program
control.

| Metric, median across launches | First six programs | All eleven programs |
| --- | ---: | ---: |
| First moving raster time | 25.66 ms | 27.55 ms |
| First moving presentation | 78.92 ms | 75.75 ms |
| Longest opening presentation gap | 109.95 ms | 33.96 ms |
| Opening presentations | 29.5 | 40 |
| Steady raster p95 | 12.29 ms | 10.82 ms |

The longest gap improved in both series. The steady raster p95
improved at thermal status 0 and rose at status 1.

A separate same-APK comparison turned all program preparation off
or on together. The live checks confirmed stock linking versus
prepared-program imports for the same first-moving programs and
for both priority later programs near progress 0.979. The eight
untraced launches used both run orders on CPU 0 at 60 Hz, with
thermal status 1 throughout.

| Metric, median across launches | Stock | All eleven programs |
| --- | ---: | ---: |
| Activity creation to first visible Flutter frame | 307.67 ms | 322.34 ms |
| First moving raster time | 147.16 ms | 25.29 ms |
| First moving presentation | 196.33 ms | 78.09 ms |
| Longest opening presentation gap | 152.28 ms | 34.06 ms |
| Opening presentations | 16.5 | 40 |
| Steady raster p95 | 10.72 ms | 10.03 ms |

The extra preparation preceded the first blur and the startup
measurement rose by about 15 ms. Every prepared run still missed at
least one opening refresh.

A clean ARMv7 engine rebuild kept only the program-preparation
patches. Its signed comparison APK differed from the earlier fixture
only in the engine library. Eight fresh launches on CPU 0 at 60 Hz
repeated the result in both run orders. Thermal status was 1 in the
first order and 0 in the reverse order. Median first moving raster
fell from 141.75 to 27.18 ms, first moving presentation from 195.99
to 74.10 ms, and the longest opening gap from 152.27 to 33.87 ms.
Opening presentations rose from 15 to 40. Each prepared launch
recorded exactly 40 and its longest opening gap was 33.83–34.04 ms.
The first visible app frame was 316.85 ms stock and 321.16 ms
with preparation. Separate screenshots at progress
0.134136 and 0.979336 confirmed the active imports and matched across
each 691,200-pixel crop.

A separate full-cohort stress run increased the offscreen worker
to ten passes. Opening vendor busy medians were 86–89%, and
clock-normalized activity was 85.2–87.8% across the four launches.
The stock runs recorded longest opening gaps of 186.62 and
203.08 ms, and the prepared runs recorded 50.51 and 50.58 ms.
Steady GPU clocks and draw rates varied between launches. Only one
launch passed the combined opening and steady pressure checks, so
these timings describe a stress pilot.

A twelfth program covered a horizontal clamp variant. In a separate
diagnostic pair it reduced the same progress-0.448001 raster frame
from 86.46 to 12.71 ms. The control driver link took 54.25 ms, and
importing the prepared program took 0.86 ms. Both branch-verified
691,200-pixel crops at progress 0.448001 and 0.806774 matched exactly.

Eight untraced launches compared eleven and twelve programs at 60 Hz
and thermal status 1. Median peak raster time in the 2.4–3.65 s
window went from 22.69 to 19.99 ms. The median longest presentation
gap in that window was 17.22 and 17.21 ms. A gap near 68 ms occurred
once in each arm. The additional preparation removed the verified
driver link and showed no consistent presentation gain.

A thirteenth program covered the final texture copy. In separate
diagnostics at the same progress of 0.998267, the two stock driver
links took 18.42–23.21 ms. Prepared imports took 0.21–0.25 ms. The
matched screenshot used the program in both arms and all 691,200
pixels matched.

Eight untraced launches at 60 Hz kept thermal status matched within
each run order. The median longest opening gap was 33.89 ms with
twelve programs and 33.88 ms with thirteen. Steady raster p95 rose
from 10.44 to 14.39 ms, with the same direction in both run orders.
The additional program saved work in the identified frame and did
not improve overall pacing. The eleven-program schedule remains
the strongest tested result for the single row.

The opening stage also ran on a fresh API 26 emulator with one ARM64
virtual CPU, a 720 × 1,280 display and ANGLE over SwiftShader. Two
program descriptors matched the S20, while the resampling descriptor
and shader sources differed. The worker generated and the raster
context imported all three local programs. Two matched stills each
had 887,040 identical app pixels below the status bar.

Across the four fresh emulator hosts, first moving raster fell from
312.34 to 296.84 ms and first moving presentation from 431.50 to
419.02 ms at the median. The longest opening gap fell from 408.34
to 358.34 ms. Opening presentations went from six to seven, and
steady raster p95 rose from 15.89 to 19.49 ms. This verifies local
program generation on the software renderer and shows its remaining
first-use cost under one virtual CPU.

Two other live Flutter scenes used the same clean eleven-program
engine on the S20. A composited Swap imported six of the thirteen
programs requested during moving raster frames. A Gaussian Motion
animation imported six of twelve. In each scene, all six imports
matched programs linked on the raster thread in its control launch.
The preparation covered part of each scene's first-use work. These
were dispatch diagnostics.

Separate untraced stock, prepared, prepared, stock runs used the
same APK on CPU 0 at 60 Hz and thermal status 1. The composited Swap
presented its first moving frame at a median 204.76 ms stock and
137.75 ms prepared. Its longest opening gap fell from 219.74 to
118.51 ms, and opening presentations rose from 14 to 25. Steady
raster p95 was 11.16 versus 13.23 ms.

Motion's first moving presentation was 158.30 versus 155.59 ms.
Its longest opening gap fell from 152.05 to 118.47 ms and opening
presentations rose from 11 to 32.5. Steady raster p95 was 8.34
versus 9.26 ms. The same preparation had different timing effects
across the three layer arrangements.

### Lower-density rendering for the weak side

The first moving frame in the location-row fixture had curved progress
0.134. The weaker child already contributed 34/255 opacity. Dropping it
entirely changed up to 33 channel levels on a high-contrast opaque test.
Rendering the weak child live at a lower density with a smaller residual
Gaussian kept the dominant child on the current path. A software sample
at that progress differed from the current path by at most two channel
levels for the location row and six for opposing opaque rectangles.

In a fresh ARMv7 Skia pair on S20 CPU 0 at thermal status 1, both runs
recorded their first moving frame at the same progress. Its raster
completion went from 158 to 251 ms with the lower-density path and the
next actual presentation from 192 to 271 ms. The longest opening gap
increased from 169 to 254 ms. Skia cache entries present after 750 ms
rose from 11 to 15, and steady raster p95 was 17.03 vs. 16.98 ms. The
additional opening work did not justify using the lower-density path.
