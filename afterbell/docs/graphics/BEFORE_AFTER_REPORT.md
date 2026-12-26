# Before and after: benchmark area 1 (2026-12-26)

Same places, same cameras, high preset, 1280 x 720, software Vulkan in the container.
"Before" for the first two is the haze and light of the same day without this milestone; for the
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
Frame time, video memory, heat, phone, PC: NOT RUN.

Still weak in these pictures: the player is small and their clothes smooth; leaves are noisy near
the camera; a steep slope still shows bare patches.
