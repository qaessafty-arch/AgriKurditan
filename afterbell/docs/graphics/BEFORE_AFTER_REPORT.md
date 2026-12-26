# Before and after: benchmark area 1 (2026-12-26)

Same places, same cameras, high preset, 1280 x 720, software Vulkan in the container.
Dry summer (day 40). "Before" for the first two is the haze and light of the same day without this milestone; for the
street it is build 0.15.0zi.

![before and after](pictures/benchmark_1.jpg)

| View | Draw calls | Thousand triangles |
|---|---|---|
| Hillside `bench_far` | 408 to 390 | 1,681 to 1,708 |
| Meadow edge `bench_meadow` | 382 to 382 | 1,845 to 1,845 |
| Wood `bench_wood` | 308 to 307 | 2,127 to 2,126 |
| Village street | 571 to 573 | 2,138 to 2,183 |

The cost is about the same because the tufts got a new picture and shape, not more cards; the same
view differs by a few calls and 1 to 2% from run to run with what has loaded. The ground
reads one more small texture (512 x 512, twice) within 60 m of the camera.

## At the phone's setting

![phone setting, first day of spring](pictures/phone_1.jpg)

`tools/env_benchmark.sh OUT android-high --day=1`: draw calls / thousand triangles, against the
last count in `../PERFORMANCE_REPORT.md`. All inside the planning budget of 300 / 500.

| View | Last count | Now |
|---|---|---|
| Forest | 133 / 451 | 112 / 415 |
| Meadow | 119 / 237 | 119 / 258 |
| Edge | 119 / 309 | 117 / 336 |
| Valley | 225 / 393 | 230 / 432 |
| Village | 202 / 438 | 208 / 419 |
| Forest floor | 114 / 374 | 109 / 368 |

Video memory in the benchmark 437 to 447 MB, measured in the container.

**Found on the way:** every look picture had been taken in dry summer (day 40), but the game begins in
spring, where the land was a plain strong green. The turf now keeps some of the gold all year, and
`bench_*` views are taken on the first day.

Frame time before against after, heat, phone, PC: NOT RUN.

Still weak: at the phone's setting tufts end sooner, so far hills are smooth; the player is small and their clothes smooth; leaves are noisy near
the camera; a steep slope still shows bare patches.
