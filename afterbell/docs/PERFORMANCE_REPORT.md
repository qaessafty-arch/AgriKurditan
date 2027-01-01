# NULL-METHOLOGY: performance report

Phase 1, 2026-12-19. The targets and the method are in `PERFORMANCE.md`.
This report holds the measurements taken now, and what is still missing.

## Rock on every mountain, 2026-12-30 (F119)

`tests/tools/env_benchmark`, 640 x 360, nine views before (main, 1dd00d8) and after. A cloud machine with no graphics card: its frame times
compare only with each other, and the two sides were taken hours apart with other work beside the first, so a gain in them means nothing.
Draws, triangles and memory do not depend on that. Real phone, real PC, processor and graphics card time apart: NOT MEASURED.

| Tier | View | Draws | Triangles | Frame, ms (cloud, no graphics card) | Video memory, MB |
|---|---|---|---|---|---|
| Mobile Low | village | 199 to 196 | 549k to 545k | 345 to 310 | 720 to 725 |
| Mobile Low | cliffs | 102 to 107 | 283k to 296k | 244 to 208 | 717 to 725 |
| Mobile Low | north | 122 to 113 | 267k to 249k | 254 to 219 | 721 to 727 |
| Mobile Low | pass | 161 to 145 | 443k to 422k | 289 to 250 | 722 to 726 |
| Mobile Low | high_shelf | 116 to 110 | 206k to 208k | 290 to 242 | 721 to 726 |
| Mobile Low | varn | 158 to 147 | 318k to 303k | 195 to 185 | 721 to 727 |
| Mobile Low | scarp | 126 to 124 | 357k to 356k | 783 to 251 | 725 to 730 |
| Mobile Low | south | 142 to 150 | 357k to 354k | 307 to 268 | 726 to 731 |
| Mobile Low | west | 226 to 222 | 500k to 497k | 264 to 214 | 725 to 731 |
| Mobile Medium | village | 194 to 194 | 383k to 382k | 794 to 418 | 893 to 893 |
| Mobile Medium | cliffs | 112 to 124 | 260k to 286k | 301 to 219 | 888 to 901 |
| Mobile Medium | north | 112 to 129 | 280k to 336k | 303 to 255 | 889 to 904 |
| Mobile Medium | pass | 155 to 166 | 407k to 444k | 339 to 307 | 890 to 899 |
| Mobile Medium | high_shelf | 89 to 109 | 154k to 198k | 281 to 248 | 889 to 900 |
| Mobile Medium | varn | 141 to 152 | 258k to 296k | 212 to 207 | 889 to 901 |
| Mobile Medium | scarp | 133 to 133 | 359k to 359k | 760 to 325 | 899 to 900 |
| Mobile Medium | south | 134 to 153 | 348k to 360k | 338 to 303 | 894 to 901 |
| Mobile Medium | west | 213 to 215 | 440k to 437k | 343 to 361 | 894 to 900 |
| Mobile High | village | 415 to 412 | 1586k to 1583k | 1489 to 1001 | 758 to 758 |
| Mobile High | cliffs | 261 to 262 | 992k to 993k | 693 to 646 | 761 to 767 |
| Mobile High | north | 239 to 241 | 841k to 972k | 709 to 718 | 753 to 769 |
| Mobile High | pass | 343 to 330 | 1428k to 1467k | 832 to 895 | 754 to 763 |
| Mobile High | high_shelf | 260 to 271 | 645k to 732k | 614 to 642 | 752 to 764 |
| Mobile High | varn | 311 to 305 | 876k to 972k | 691 to 746 | 754 to 767 |
| Mobile High | scarp | 358 to 356 | 1487k to 1486k | 1117 to 727 | 764 to 765 |
| Mobile High | south | 342 to 356 | 1067k to 1107k | 703 to 757 | 760 to 767 |
| Mobile High | west | 465 to 463 | 1622k to 1618k | 1108 to 1097 | 759 to 765 |
| PC High | village | 864 to 874 | 1768k to 1914k | 3319 to 2563 | 805 to 809 |
| PC High | cliffs | 511 to 507 | 1288k to 1261k | 2017 to 2003 | 825 to 828 |
| PC High | north | 373 to 414 | 841k to 1212k | 1980 to 2114 | 800 to 830 |
| PC High | pass | 616 to 642 | 1629k to 1842k | 2317 to 2538 | 801 to 822 |
| PC High | high_shelf | 438 to 498 | 645k to 934k | 1671 to 1789 | 799 to 823 |
| PC High | varn | 488 to 515 | 963k to 1154k | 1776 to 2038 | 801 to 825 |
| PC High | scarp | 654 to 655 | 1715k to 1727k | 2579 to 1972 | 811 to 818 |
| PC High | south | 615 to 659 | 1225k to 1312k | 1843 to 1982 | 807 to 822 |
| PC High | west | 795 to 806 | 1852k to 1911k | 2862 to 2890 | 806 to 815 |
| PC Ultra | village | 985 to 1020 | 2292k to 2581k | 3766 to 3111 | 918 to 927 |
| PC Ultra | cliffs | 666 to 662 | 2130k to 2041k | 2534 to 2471 | 998 to 987 |
| PC Ultra | north | 449 to 558 | 1016k to 1737k | 2114 to 2336 | 911 to 984 |
| PC Ultra | pass | 712 to 813 | 2336k to 3038k | 3502 to 3768 | 914 to 969 |
| PC Ultra | high_shelf | 615 to 774 | 952k to 1622k | 1829 to 2207 | 910 to 977 |
| PC Ultra | varn | 653 to 766 | 1421k to 1958k | 2178 to 2435 | 913 to 967 |
| PC Ultra | scarp | 748 to 797 | 2375k to 2526k | 3108 to 2469 | 924 to 947 |
| PC Ultra | south | 946 to 1064 | 1878k to 2199k | 2590 to 3106 | 920 to 964 |
| PC Ultra | west | 992 to 1072 | 2612k to 2853k | 4053 to 8138 | 919 to 941 |

Limits: phone 300 draws and 500k triangles at medium, PC 1,500 and 3M at high. Mobile High is over the phone's in the villages and the
west, as before this change: it still carries the PC's counts for what is not rock.

## Freezes in play, 2026-12-30 (F118)

The owner's phone (Galaxy S25 Ultra, high, 60 fps limit): 53.0 to 56.2 fps in the mean, longest frame 120 ms at the Old Village, 345 at
Pasture Hamlet, 328 at the starting base, 84 at the cliffs. `tests/tools/hitches` (cloud machine, 9 s at each stop, a picture every 15 frames)
counts pictures that had to wait for the driver to prepare something: at least 28 at the first two stops before (that run was cut short in the second), 24 of them as
villagers appeared; now 5 there, 8 at all four, none for a villager. That this was the phone's longest frame is INFERRED: the performance test names the cause on its next run.

## The Cliff Country, 2026-12-29 (F117)

`tools/env_benchmark.sh`, 960 x 540, the same five views before (main, db4191e) and after. A cloud machine with no graphics card draws the
picture on its processor: its frame times only compare with each other, and are no guide to any phone's or PC's speed. Real phone, real
PC, processor and graphics card time apart: NOT MEASURED.

| Tier | View | Draws | Triangles | Frame, ms (cloud, no graphics card) | Video memory, MB |
|---|---|---|---|---|---|
| Mobile Low | cliffs | 132 to 102 | 323k to 285k | 315 to 324 | 718 to 753 |
| Mobile Low | cliff_foot | 141 to 108 | 403k to 376k | 552 to 594 | 719 to 754 |
| Mobile Low | cliff_post | 96 to 74 | 278k to 234k | 313 to 322 | 719 to 753 |
| Mobile Low | gorge | 134 to 106 | 286k to 269k | 360 to 374 | 719 to 755 |
| Mobile Low | scree | 99 to 67 | 256k to 259k | 515 to 571 | 719 to 755 |
| Mobile Medium | cliffs | 118 to 112 | 238k to 260k | 319 to 353 | 884 to 906 |
| Mobile Medium | cliff_foot | 133 to 131 | 336k to 356k | 636 to 666 | 885 to 906 |
| Mobile Medium | cliff_post | 95 to 94 | 226k to 225k | 337 to 367 | 885 to 906 |
| Mobile Medium | gorge | 130 to 132 | 246k to 312k | 405 to 448 | 885 to 910 |
| Mobile Medium | scree | 85 to 82 | 219k to 275k | 524 to 695 | 885 to 908 |
| Mobile High | cliffs | 304 to 261 | 912k to 1011k | 892 to 994 | 755 to 769 |
| Mobile High | cliff_foot | 346 to 311 | 1232k to 1353k | 1174 to 1387 | 755 to 768 |
| Mobile High | cliff_post | 243 to 210 | 830k to 929k | 966 to 1120 | 756 to 769 |
| Mobile High | gorge | 311 to 287 | 969k to 1216k | 1227 to 1316 | 755 to 774 |
| Mobile High | scree | 191 to 171 | 607k to 931k | 1053 to 1265 | 756 to 774 |
| PC High | cliffs | 514 to 511 | 1018k to 1307k | 2766 to 2884 | 821 to 853 |
| PC High | cliff_foot | 665 to 680 | 1406k to 1763k | 3853 to 3680 | 822 to 851 |
| PC High | cliff_post | 422 to 423 | 987k to 1313k | 3160 to 3183 | 822 to 859 |
| PC High | gorge | 547 to 575 | 1036k to 1566k | 3809 to 3929 | 822 to 857 |
| PC High | scree | 302 to 329 | 607k to 1175k | 3616 to 3594 | 822 to 862 |
| PC Ultra | cliffs | 585 to 666 | 1333k to 2150k | 3351 to 3896 | 931 to 1024 |
| PC Ultra | cliff_foot | 843 to 932 | 1729k to 2427k | 4351 to 4451 | 933 to 1013 |
| PC Ultra | cliff_post | 474 to 553 | 1365k to 2232k | 3705 to 4261 | 934 to 1028 |
| PC Ultra | gorge | 997 to 1102 | 1539k to 2394k | 4834 to 5460 | 932 to 1000 |
| PC Ultra | scree | 352 to 467 | 706k to 1800k | 4016 to 4405 | 932 to 1013 |

The first version cost Mobile High up to 1.6M triangles; light copies of the fallen blocks and fewer of them brought it to 1.35M at most.
Limits: phone 300 draws and 500k at medium, PC 1,500 and 3M at high. Mobile High still carries the PC's counts for everything else on
the map (it did before this change too).

## Towns and crowds, 2026-12-28 (0.15.0zzc)

Cloud container. Draws and triangles are counts of what is drawn, from the same cameras. Graphics card time and any phone: NOT MEASURED.

| View | 0.15.0zzb | 0.15.0zzc | Limit |
|---|---|---|---|
| Phone settings, valley from the base | 319 draws, 564k | 324, 579k | 300, 500k |
| Phone settings, running | 285, 498k | 296, 543k | 300, 500k |
| Phone settings, over Valley Town | open land | 150, 281k | 300, 500k |
| Phone settings, Valley Town's square, 19 people | open land | 231, 564k | 300, 500k |
| Phone settings, Market Town's street, 14 people | not measured | 273, 561k (before the far houses were merged) | 300, 500k |
| PC high, over Market Town (36 houses, now 86) | 507, 1.98M | 459, 1.86M | 1,500, 3M |
| PC high, Market Town's street, 44 people | not measured | 685, 2.95M | 1,500, 3M |
| PC high, over Valley Town | open land, 313, 1.26M | 411, 1.64M | 1,500, 3M |

What brought it down, each measured by itself: far houses merged per patch (415 to 335 draws in the valley), props to their light
copies at 80 m on a PC (Market Town's street 3.50M to 2.95M). The triangle count on a phone is still over the limit, as it was.

People, processor time a frame, no picture drawn:

| | Before | After |
|---|---|---|
| PC, Market Town | 23 people, 3.2 ms | 50 people, 2.4 ms |
| PC, Valley Town | none | 59 people, 5.1 ms |
| Phone settings, Old Village | 12 people, 1.46 ms | 12 people, 0.83 ms |
| Phone settings, Market Town | 11 people, 1.76 ms | 14 people, 1.98 ms |
| Phone settings, Valley Town | none | 19 people, 1.47 ms |

A phone's processor is slower than this one, so these compare builds and do not predict a phone.

## After the new grass and steering, 2026-12-28 (0.15.0zz)

Same drive and container as below: longest frame 25 and 29 ms at 16 m/s, 33 ms at 32 m/s; 0 or 1 frames over 25 ms; middle
frame 5.4 to 5.5 ms; no frame without solid ground. The turf has the triangles of the mounds it replaced: 493 to 507 draws and
2.08 to 2.11 million triangles at high in the running view, 506 and 2.09 before. Graphics card time: NOT MEASURED.

## Lag while driving, 2026-12-27 (0.15.0zy)

Cloud container, 4 cores, no picture drawn (processor time only), medium, the same 26 s of road (`tests/tools/spikes.gd`).

| | Before | After |
|---|---|---|
| Longest frame, 16 m/s | 63 to 176 ms (five runs) | 22 to 31 ms (three runs) |
| Frames over 25 ms, 16 m/s | 10 to 18 | 0 or 1 |
| Longest frame, 32 m/s | 114 ms | 27 and 28 ms |
| Frames without solid ground | 0 | 0 |
| Middle frame | 5.2 to 5.5 ms | 5.2 to 5.5 ms |

Jump of the car against the camera's own path (`tests/tools/judder.gd`), pixels a picture: 7.0 at 45, 7.4 at 90 and 10.7
at 120 pictures a second before; 0.01 or less after. At 60 it was 0 already.

4x multisampling at high on a computer and the smoothed leaf edges cost the graphics card something: NOT MEASURED, no
graphics card here. Phones keep 2x.

## Graphics and character overhaul, 2026-12-26

`tools/env_benchmark.sh OUT android-high`, 960 x 540, cloud container. Draw calls /
thousand triangles, phone medium: forest 133 / 451, meadow 119 / 237, edge 119 / 309,
valley 225 / 393, village 202 / 438, floor 114 / 374. All inside 300 / 500.

- The new trees first took the village view to 552,000. Hillside trees past 150 m on
  a phone are now light crowns, as the forests' already were.
- Without any open-woodland trees the village is 194 / 426, the valley 208 / 397.
- Twenty pictures of animals and horses were loaded unpacked and without smaller
  copies. Packed: textures on the graphics card 298 to 255 MB (phone medium, one
  scene). The benchmark's video memory was 471 to 481 MB before that; it was 366 to
  373 MB on 2026-12-23, and most of the growth is what was added since.

Phone and Windows PC, frames a second: NOT RUN.

## Realism, second pass, 2026-12-23

Roots, moss, logs and mended tufts against commit e9a0db1, the same benchmark.

- Phone medium, draw calls / thousand triangles: forest 124 / 424 to 124 / 425,
  meadow 114 / 232 the same, edge 111 / 291 to 111 / 293, valley and village the
  same. Windows high: forest 624 / 1590 to 626 / 1614, meadow 689 / 1594.
- Frame time, phone medium, in turn (four runs before, five after), mean of the
  medians: forest 885 to 849 ms, meadow 814 to 763, floor 823 to 847. Runs
  differ by up to 20%, so: no change that can be told.
- Video memory: phone medium 366 to 373 MB, Windows high 420 to 426 MB.

Phone and Windows PC: NOT RUN.

## Realism slice, 2026-12-23

`tools/env_benchmark.sh`, 960 x 540, spring, clear, software Vulkan in the cloud
container. "Before" is commit 3b27ddb. Draw calls / thousand triangles:

| View | Windows high before | after | Phone medium before | after | Phone low before | after |
|---|---|---|---|---|---|---|
| Dense forest | 605 / 1548 | 624 / 1590 | 120 / 404 | 124 / 424 | 119 / 320 | 124 / 346 |
| Tall-grass meadow | 678 / 2370 | 689 / 1593 | 114 / 341 | 114 / 232 | 129 / 408 | 128 / 346 |
| Forest to meadow | 695 / 2120 | 709 / 1569 | 109 / 343 | 111 / 291 | 121 / 386 | 121 / 351 |
| Mountain valley | 624 / 1886 | 636 / 1226 | 220 / 414 | 221 / 352 | 219 / 367 | 220 / 329 |
| Village and fields | 655 / 1870 | 672 / 1630 | 191 / 440 | 194 / 424 | 177 / 406 | 177 / 398 |
| Forest floor | 602 / 1679 | 617 / 1702 | 108 / 360 | 110 / 367 | 96 / 271 | 95 / 278 |

All inside the budgets (phone 300 / 500, Windows 1500 / 3000). Ultra, forest
and meadow: 836 / 2358 and 870 / 2122.

- **Frame time went up a little.** Phone medium, five runs each in turn, median:
  forest 731 to 801 ms (+10%), meadow 682 to 720 ms (+6%). Windows high, two
  runs each: forest 1434 to 1623 ms (+13%), meadow 1525 to 1475 ms. These are
  a processor drawing without a graphics card. They compare with each other
  and say nothing about a phone's frame rate.
- Video memory: phone medium 355 to 366 MB, Windows high 407 to 420 MB.
- An eight-metre walk with the map streaming, worst frame against the median:
  before 1.0 to 1.3 times, after 1.2 to 1.4. No spike of another order.
- Loading is no slower beyond the noise (7 to 13 s before and after).

Phone and Windows PC: NOT RUN.

## Opening Rojan, 2026-12-22 (B19)

Container, 4 cores, software Vulkan, phone settings at medium, 320 x 144,
from choosing Rojan to the loading screen gone. A phone: NOT RUN.

| | Before | After |
|---|---|---|
| Installed package, first launch | 29.6 s | 21.5 s |
| Project, later launches | 23.0 s | 19.4 to 22.7 s |
| Longest time without a frame | 21.7 to 28.2 s | 2.1 to 3.3 s |
| Materials prepared | 106 | 69 to 72 |
| Five houses put together | 101 ms | 17 ms |

Much of what is left here is software graphics preparing materials. The
target of 5 s for the whole load is not met here and not measured on a phone.
Packages grow by about 7 MB (ready-made shaders).

## Vertical slice, stages 2 to 5, 2026-12-22

Draw calls / triangles, same cameras as stage 1, llvmpipe (counts only, no
timings, no device).

| View | Preset | After stage 1 | After stage 5 |
|---|---|---|---|
| Forest edge | high | 316 / 1.54M | 316 / 1.54M |
| In the forest | high | 490 / 1.72M | 490 / 1.72M |
| Village from the hill | high | 583 / 1.63M | 584 / 1.63M |
| Valley | high | 463 / 1.08M | 463 / 1.08M |
| Village from the fields | low | 187 / 394k | 187 / 394k |
| Village square | low | 205 / 509k | 206 / 514k |
| Ford | low | 220 / 285k | 220 / 285k |
| The elder's square | low | - | 219 / 394k |
| Village from the fields | medium | - | 327 / 1.02M |
| Village square | medium | - | 399 / 1.15M |
| Ford | medium | - | 371 / 0.79M |
| The elder's square | medium | - | 405 / 0.93M |
| Forest edge | ultra | - | 433 / 2.06M |
| Village from the hill | ultra | - | 677 / 2.15M |

The four stages cost nothing in these views. High is within the Windows
budget. **Medium is over the Android budget** (300 draws, 500k triangles) in
all four views; low meets the draws, and its square is 14k triangles over.
Whether medium is too slow on a phone needs a phone. The other two ultra
views did not finish on this software renderer.

## Vertical slice, stage 1, 2026-12-22

Draw calls / triangles, same cameras, llvmpipe (counts only).

| View | Preset | Before | After |
|---|---|---|---|
| Forest edge | high | 316 / 1.20M | 316 / 1.54M |
| In the forest | high | 485 / 1.38M | 490 / 1.72M |
| Village from the hill | high | 584 / 1.44M | 583 / 1.63M |
| Valley | high | 466 / 0.91M | 463 / 1.08M |
| Village from the fields | low | 181 / 392k | 187 / 394k |
| Village square | low | 201 / 510k | 205 / 509k |
| Ford | low | 219 / 260k | 220 / 285k |

The old low "start" camera stands inside a boulder and is not compared.
Low meets 300 draws in these views; the square is 9k over the 500k
triangles, as before. High costs 13-28% more triangles for the leaves and
the thicker turf.

Longest frame, 1,500 frames of sprinting, headless medium, 4 cores, run
alone: **63 ms before, 22 ms after**. Grass cells grew on the main thread
(now a worker), and joining the nine chunks' collision heights took 4 ms
(now 2.5). Not a phone's number.

## Lived-in places, 2026-12-22: draw calls / triangles, same cameras

llvmpipe; counts only, timings mean nothing here.

| View | High before | High after | Low before | Low after |
|---|---|---|---|---|
| Village square | 632 / 1.11M | 758 / 1.28M | 416 / 0.69M | 443 / 0.72M |
| Village from the fields | 731 / 1.33M | 905 / 1.91M | 445 / 0.80M | 525 / 0.94M |
| Village from the air | 710 / 1.36M | 883 / 1.80M | - | - |
| Base, start of the game | 896 / 1.41M | 899 / 1.42M | 630 / 0.91M | 625 / 0.91M |

Low is still over the Android budget (300 / 0.5M), and the village adds to
it. Low square and base counts are from just before its field grass was
taken out.

## The look, 2026-12-21: draw calls and primitives before and after

High preset, `tools/look_tour.sh`, llvmpipe. Counts move with what has
streamed in and where the player stands, so read them as "about the same",
not as a gain. **No device was measured.**

| View | Before | After |
|---|---|---|
| street | 574 / 1.24M | 568 / 1.25M |
| interior | 1,008 / 1.44M | 989 / 1.48M |
| base | 824 / 1.60M | 927 / 1.77M |
| vista (player in the village) | 679 / 1.00M | 671 / 1.04M |
| night | 574 / 1.24M | 570 / 1.25M |
| rain | 732 / 1.53M | 846 / 1.74M |
| soldiers | 642 / 1.67M | 639 / 1.67M |

After only: low street 340 / 0.76M, ultra street 634 / 1.49M. Low is still
over the Android budget (300 draw calls, 0.5M triangles), as it was before.
Preparing the eight looks holds the main thread for 0.37 s here, once, while
Rojan loads.

## What was measured, and how

`tools/profile.sh` loads each region at each quality preset (Ultra is now
included), at 11:00 in clear weather. It waits 90 frames and reads Godot's
own counters. The renderer is the Mobile renderer on lavapipe (software
Vulkan) under Xvfb in a Linux container.

**No frame times are given.** A CPU rasteriser says nothing about a phone
GPU. Draw calls, primitives, objects, nodes and memory depend on the scene,
not the GPU, so they are the part that carries over. **Nothing here was
measured on a phone or a Windows PC.**

## Scene cost per region and preset (Phase 1 code)

| Region | Quality | Draw calls | Primitives | Objects | Nodes | Static MB | Video MB | Creatures |
|---|---|---|---|---|---|---|---|---|
| ash | low | 293 | 480,615 | 367 | 1,210 | 138.4 | 150.7 | 9 |
| ash | medium | 498 | 1,046,067 | 572 | 1,200 | 139.2 | 151.5 | 9 |
| ash | high | 511 | 1,036,581 | 585 | 1,216 | 139.9 | 155.5 | 9 |
| ash | ultra | 565 | 1,173,144 | 639 | 1,224 | 140.4 | 164.6 | 9 |
| greece | low | 228 | 268,062 | 298 | 822 | 129.0 | 127.2 | 9 |
| greece | medium | 328 | 462,498 | 398 | 877 | 130.2 | 128.0 | 9 |
| greece | high | 348 | 477,613 | 420 | 902 | 131.4 | 132.1 | 9 |
| greece | ultra | 414 | 613,536 | 484 | 904 | 131.8 | 141.1 | 9 |
| echo | low | 164 | 199,291 | 269 | 829 | 131.5 | 124.0 | 8 |
| echo | medium | 249 | 361,274 | 354 | 850 | 132.4 | 124.8 | 8 |
| echo | high | 228 | 340,240 | 333 | 837 | 132.9 | 128.9 | 8 |
| echo | ultra | 274 | 426,330 | 379 | 853 | 133.4 | 137.9 | 8 |
| frost | low | 169 | 271,610 | 272 | 733 | 126.2 | 123.7 | 6 |
| frost | medium | 258 | 783,999 | 361 | 770 | 126.8 | 124.6 | 6 |
| frost | high | 260 | 769,347 | 363 | 764 | 126.9 | 128.9 | 6 |
| frost | ultra | 311 | 989,354 | 414 | 767 | 127.2 | 137.9 | 6 |

The camera is fixed per region, so presets can differ by what happens to
be in view (echo draws slightly less on high than on medium).

## Against the earlier measurement (2026-12-16, before Stages 1 to 5)

Medium preset, the default:

| Region | Draw calls | Primitives | Nodes | Video MB |
|---|---|---|---|---|
| ash | 450 → 498 (+11%) | 986k → 1,046k (+6%) | 1,068 → 1,200 | 184.4 → 151.5 |
| greece | 330 → 328 (0%) | 377k → 462k (+23%) | 675 → 877 | 149.2 → 128.0 |
| echo | 284 → 249 (−12%) | 341k → 361k (+6%) | 731 → 850 | 151.8 → 124.8 |
| frost | 289 → 258 (−11%) | 814k → 784k (−4%) | 655 → 770 | 160.3 → 124.6 |

What this shows:

- **The new villages and woods cost primitives, not draw calls.** Greece
  rose 23% in primitives, mostly from the Sculta stone houses (Stage 3).
  Its draw calls held steady.
- **Node counts rose 12 to 30%** with the deadwood, houses and woods
  (Stages 3 and 4). Nodes cost CPU time on a phone even when off screen;
  this is the figure to watch as Rojan's villages are added.
- **Video memory is lower** in every region (by 20 to 36 MB). The cause
  was not isolated here; the creature counts also changed (from 6 to 9 in
  ash), so the scenes are not identical.
- **Ultra over high** adds 10 to 20% draw calls, 13 to 28% primitives and
  about 9 MB of video memory (4× MSAA). Ultra is meant for PCs and
  flagship phones.
- **Memory** stays at 126 to 140 MB static and 124 to 165 MB video in
  every case, under the low-tier target of 350 MB. Phone drivers report
  memory differently, so this needs checking on a device.
- **Ash on medium and above draws over a million primitives**, the most
  of any region. It stays the first region to profile on a real phone.

## Build size

Both export presets build a `.pck` headless (no export templates are
installed here, so no APK or EXE). Measured on 2026-12-20 (S7):

| Preset | Before S7 | After S7 | Textures |
|---|---|---|---|
| Android | 402.3 MB | 299.8 MB | ETC2 |
| Windows Desktop | not measured | 299.8 MB | S3TC/BPTC |

The phase-1 figure (109.7 MB, 338 textures) predates the Rojan map and its
assets. The S7 drop comes from importing the 212 Rojan textures as
VRAM-compressed with mipmaps instead of lossless (one 1k texture: 2.58 MB
lossless, 0.70 MB compressed; DECISIONS F10). A finished APK or EXE also
carries the engine itself; its size was not measured here, and the owner
has not set an APK size target yet.

## Rojan S7: load time, draw calls and video memory (2026-12-20)

All numbers are from this container (software renderer, llvmpipe, through
`tools/screenshot.sh --perf`), not from a phone or a PC. They compare
code before and after S7 on the same machine and views.

### Map load on the main thread

`Rojan.load_ms` records each building step; `screenshot.sh --perf` prints
it as `PERF load_ms`.

| Step | Before | After |
|---|---|---|
| Terrain | 1.55 s | 1.41 s |
| Forces | 0.73 s | 0.44 s |
| Settlements | 2.95 s | 0.92 s |
| Scatter | 1.11 s | 0.26 s |
| Trees | not recorded | 0.23 s |
| Wildlife | 0.83 s | 0.15 s |
| Player, HUD and net | 0.47 s | 0.48 s |
| **Total** | **8.07 s** | **3.98 s** (4.1 to 4.5 s in earlier runs) |

The "after" column is one run (medium, start view, 2026-12-20); the
totals of runs on this container varied by about half a second.

What changed: the meshes the settlements, scatter and animals need are
requested on worker threads at the start of `_ready` (`RojanPreload`) and
collected when each step needs them, and the textures load faster once
compressed. In headless runs (tests and smokes) the preload is off,
because the headless renderer's mesh storage is not safe to use from
worker threads; those runs load the same way as before.

### Draw calls per view and preset

| View | Low | Medium | High | Ultra |
|---|---|---|---|---|
| Village (before and after) | 329 | 567 | 690 | 822 |
| Citadel (before and after) | 342 | 473 | 536 | 651 |
| Start, at the Peshmerga base, before | 892 | 1398 | 1498 | 1584 |
| Start, at the Peshmerga base, after | 684 | 982 | 1056 | not measured |

The start view was the worst: the base fence alone was 530 draw calls and
the power-line poles about 280. Both are now one MultiMesh each (the fence
per base, the poles per 256 m cell). **Medium is still over the 300 draw
call planning budget in every view**; the next candidates are the soldiers
(72), the car (26) and the scatter cells.

### Video memory

| | Before | After |
|---|---|---|
| Video memory in use (village, medium) | about 921 MB | 273 to 283 MB |

Static memory stayed at about 188 to 204 MB.

Triangles: the start view on medium still draws about 1.21 million
primitives (the latest run), over the 500k planning budget.

## Forest slice: cost of the stand and the meadow (2026-12-20)

Container only (llvmpipe), not a phone or a PC. Four fixed views at
10:00 on spring day 4, clear weather, 120 frames each
(`tools/screenshot.sh --cam`), on `main` (before) and the forest branch
(after):

- edge: on the meadow, looking west at the stand's edge (-1180, 380)
- inside: in the stand, 1.8 m up (-1600, 420)
- base: from 6 m above the ground north of the Peshmerga base (-1300, 800)
- air: 160 m above the meadow, looking down at the stand

| View | Preset | Draw calls before | after | Primitives before | after |
|---|---|---|---|---|---|
| edge | low | 358 | 388 | 1.15M | 1.28M |
| edge | medium | 430 | 483 | 1.32M | 1.58M |
| edge | high | 528 | 628 | 1.49M | 1.94M |
| edge | ultra | 611 | 830 | 1.73M | 2.56M |
| inside | low | 252 | 269 | 0.99M | 1.12M |
| inside | medium | 316 | 352 | 1.17M | 1.62M |
| inside | high | 386 | 474 | 1.40M | 1.85M |
| inside | ultra | 421 | 563 | 1.58M | 2.05M |
| base | low | 383 | 394 | 0.90M | 0.90M |
| base | medium | 449 | 467 | 1.10M | 1.11M |
| base | high | 521 | 577 | 1.29M | 1.43M |
| base | ultra | 583 | 691 | 1.60M | 1.89M |
| air | low | 237 | 259 | 0.48M | 0.57M |
| air | medium | 272 | 302 | 0.56M | 0.73M |
| air | high | 328 | 414 | 0.66M | 1.00M |
| air | ultra | 379 | 568 | 0.85M | 1.31M |

A first version cost more on medium (inside the stand 452 draw calls and
1.77M primitives; load 4.6 s). Three causes were found and fixed: every
species drew two or three shapes (now one on low and medium), the stand
cast shadows to 260 m (now only within 120 m, bushes never), and the
forest mask scanned the whole map (now only round the stand and meadow).

Map load (medium, start view): 3.6 s before, 3.9 and 4.0 s after in two
quiet runs; the tree step grows from 0.17 s to 0.35 s (the stand's edge
near the start is planted at load). Video memory: +2 MB (the leaf litter
texture).

**Medium stays over the 300 draw call and 500k primitive planning
budgets in every view, as it was before the slice.** The stand adds about
36–53 draw calls and up to 0.45M primitives on medium.

## Forest spread: stands across the whole map (2026-12-20)

Container only (llvmpipe), not a phone or a PC. Medium and high only (the
presets players use most), same views and settings as the slice, plus
one new view:

- crossing: 8 m above the river crossing (120, 200), looking north-east
  up the valley side with new stands

"Before" for edge, inside, base and air is the slice's "after" run above
(the code merged as PR #43, unchanged on `main`); "before" for crossing
was measured on `main` (cd59cb7) in this run.

| View | Preset | Draw calls before | after | Primitives before | after |
|---|---|---|---|---|---|
| edge | medium | 483 | 475 | 1.58M | 1.59M |
| edge | high | 628 | 623 | 1.94M | 1.94M |
| inside | medium | 352 | 351 | 1.62M | 1.62M |
| inside | high | 474 | 471 | 1.85M | 1.89M |
| base | medium | 467 | 453 | 1.11M | 1.13M |
| base | high | 577 | 571 | 1.43M | 1.45M |
| air | medium | 302 | 287 | 0.73M | 0.73M |
| air | high | 414 | 426 | 1.00M | 1.02M |
| crossing | medium | 476 | 480 | 1.14M | 1.16M |
| crossing | high | 571 | 585 | 1.38M | 1.54M |

The forest now covers about 28% of the map, yet draw calls hardly move:
a far forest cell is now one batch (one crown card set for every kind,
sized and tinted per instance) instead of one batch per kind. Primitives
grow most on high, where more far crowns are in reach (crossing +0.16M).

Map load (medium, start view, `--perf` in the screenshot tool, one run
each): the terrain step grows from 1.87 s to 2.08 s (the forest mask over
38 stands; it was 0.8 s at 8 m a pixel, so it is now 16 m a pixel), the
tree step from 0.57 s to 0.78 s. The totals of these runs (5.45 s before,
5.09 s after) move more with other steps' noise than with the forest.

Streaming (B13): a forest cell took 0.25-0.4 s to plant and 0.1 s for its
trunk colliders, on the main thread. It is planted on a worker thread now
and put in the scene in 1-3 ms (near cell 3 ms, full 1 ms, far 3 ms, timed
in a test here). Draw calls and primitives do not change with this.

Past the far crowns' reach (1.1 km on medium) the woods are drawn by the
ground alone: the terrain shader gives the ground under a stand the
canopy's colour there. It costs no draw calls or primitives (a few more
shader instructions on the ground; the measurements above were taken
before it was added).

**Medium stays over the 300 draw call and 500k primitive planning budgets,
as it was before.**

## Test timing (a CPU figure, not a frame time)

The full suite takes about 110 s on a fixed frame time and about 420 s on
the wall clock in this container. This shows the container is slow, not
how the game runs.

## Still needed from real hardware

- Frame times per region and preset on one low and one mid Android phone
  (Godot's remote profiler, or `adb shell dumpsys gfxinfo`).
- GPU memory and thermal throttling over a 10-minute session.
- The same on a Windows PC with a mid-range GPU, including Ultra.
- Whether the eagle (about 28,800 vertices) needs a lighter mesh.
- Load time from the title screen into Ash, on a phone.

## Device profiles and forest composition (2026-12-21)

Container only (llvmpipe), not a phone or a PC. Same views and settings
as the forest slice (120 frames, 10:00, spring day 4, clear).

The first run now picks a preset from the device (`core/device_profile.gd`,
F14). What each profile sets:

| Profile | Preset | Render scale | FPS cap |
|---|---|---|---|
| Android low (RAM under 4.5 GB, or an older GPU) | low | 0.7 | 30 |
| Android mid | medium | 0.8 | 60 |
| Android high (Adreno 730+, Immortalis, Xclipse, Mali-G710+; 7 GB RAM or more) | high | 0.9 | 60 |
| PC low (software renderer) | low | 1.0 | 60 |
| PC mid (integrated GPU) | medium | 1.0 | 60 |
| PC high (discrete GPU) | high | 1.0 | 60 |
| PC ultra (discrete GPU, 15 GB RAM or more) | ultra | 1.0 | 60 |

Forest composition (groves, glades, sizes, shrub belt; the same trees):

| View | Preset | Draw calls before | after | Primitives before | after |
|---|---|---|---|---|---|
| edge | low | 388 | 384 | 1.28M | 1.28M |
| edge | medium | 475 | 475 | 1.59M | 1.58M |
| edge | high | 628 | 621 | 1.94M | 1.90M |
| edge | ultra | 830 | 835 | 2.56M | 2.50M |
| inside | medium | 351 | 351 | 1.44M | 1.39M |
| crossing | low | not measured | 406 | not measured | 0.90M |

"Before" for edge low, high and ultra is the forest slice's table above;
for medium it is the same session's run on the spread forest. The change
costs nothing measurable: glades remove a few trees, the shrub belt adds
a few bushes.

**Low is still over the 300 draw call and 500k primitive planning
budgets** (edge 384 and 1.28M, crossing 406 and 0.90M), as it was before
this change. Low already has no sun shadows, so this is geometry. Not
changed here: it needs a per-system breakdown (terrain, grass, scatter,
trees) and frame times from a real low-end phone, which the owner will
provide (F16).


## Low-end speed: light copies of far rocks and props (2026-12-22)

**Correction.** The picture and measuring tools ran Godot's Forward+
renderer: `--rendering-driver vulkan` alone selects it. The game ships with
the Mobile renderer. The tools now pass `--rendering-method mobile`. Tables
above this one were taken on Forward+ and must not be compared with this one.

Mobile renderer, software Vulkan in the cloud container, 640 x 360, clear,
11:00, fixed cameras. Draw calls / triangles:

| View | Preset | Before | After |
|---|---|---|---|
| fields | low | 366 / 1.27-1.32M | 180 / 0.38M |
| village square | low | 215-300 / 0.74-0.92M | 213 / 0.53M |
| start | low | 317-351 / 1.03-1.06M | 217 / 0.46M |
| fields | medium | 434 / 1.53M | 327 / 0.95M |
| village square | medium | 414 / 1.30M | 394 / 1.04M |
| fields | high | 489 / 1.70M | 434 / 1.28M |
| village square | high | 448 / 1.45M | 430 / 1.22M |

On low, part of the gain is the light copies (fields without them: 290 /
1.00M) and part is thinner grass (18 m at 0.4 density, on any device) and one
kind of bush a cell. Low now meets the 300 draw budget in all three views and
the 500k triangle budget in two of three. Medium on a PC is still over the
Android medium budget; phones draw less grass than measured here.

Holding a rifle costs about 11 microseconds a soldier a frame on this machine.
Frame times on a phone: NOT RUN.

## Medium on a phone (2026-12-22)

Mobile renderer, software Vulkan in the cloud container, clear, 11:00, fixed
cameras at eye level, `Settings.as_phone` set by hand. Draw calls / triangles.
**These are counts, not frame times; no phone was used.** The first column was
taken at 640 x 360, the last at 1600 x 720, a phone's wide shape, which shows
more to each side and so costs more.

| View | Medium before (and on a computer now) | Medium on a phone now |
|---|---|---|
| village square | 465 / 1.21M | 220 / 0.38M |
| fields | 364 / 1.11M | 189 / 0.40M |
| elder's square | 399 / 0.90M | 286 / 0.46M |
| ford | 371 / 0.75M | 231 / 0.29M |
| base (start) | not measured | 221 / 0.49M |
| North Hamlet | new | 180 / 0.29M |
| Mill Hamlet | new | 263 / 0.36M |
| Pasture Hamlet | new | **303** / 0.42M |

Budget: 300 / 0.50M. Seven of eight are inside it; Pasture Hamlet is 3 draws
over.

**Correction, same day:** these counts leave out the touch controls and the
map, which cost 129 draw calls more on a phone. With them, most views were over
300. The controls now draw their circles and rings together (`DiscBatch`) and
cost 58. As a player sees it, controls included, looking at the houses (average
over a few seconds, 1600 x 720): elder's square 247, Pasture Hamlet 317,
starting base 244. Pasture Hamlet is still over by 17.

**With everyday life added** (same day; phone medium, 1600 x 720, controls
on, looking at the square from its edge, one frame): people and their things
cost 9 to 18 draw calls. Far ground drawn by fours gave more than that back.

| Place | People added | and far ground joined |
|---|---|---|
| Old Village | 261 | 261 |
| Pasture Hamlet | 330 | 299 |
| Riverside Hamlet | not measured | 300 |
| Spring Hamlet | not measured | 276 |
| Mill Hamlet | not measured | 272 |

Counted on software Vulkan. Frame rate on a phone: NOT RUN.

**With the baked relief** (same day): phone medium is unchanged, Old Village
261, Pasture 299, Riverside 300. A pixel of ground now reads one more texture
and has its own light function; what that costs a phone's GPU: NOT RUN.
On a computer at high, grass adds triangles: valley view 1.77M to 2.16M,
meadow 0.96M to 1.34M (budget 3M), draw calls the same.

Top cost found: near props at full scan detail (3-5k triangles a pot). Their
baked detail levels carry an error of 12, 24 and 48 metres, so the engine never
switches to them, on any preset. A phone at medium now builds from the quarter
level. Mending the scale in the baker would help every preset, but changes how
a computer looks: not done, for the owner to decide.

What a phone at medium loses: shadows of small props and of hillsides, shadows
past 40 m, some grass, shrubs and loose stones, rocks past 245 m, small props
past 80 m, full-detail trees in villages past 80 m, and people's finest detail
sooner. Seen on a phone: NOT RUN.

For every preset: small parts of a car and rugs indoors are no longer drawn
from far away.

## Branching trees, near trees and stones (2026-12-22)

Mobile renderer, software Vulkan in the cloud container, clear, day 40, eye
height, same cameras. "Before" is commit 0d554e6 (round crowns).

| View, phone at medium | Draws before | after | Triangles before | after |
|---|---|---|---|---|
| Edge of the Old Village's wood | 111 | 124 | 379k | 373k |
| Inside the first wood | 68 | 80 | 562k | 540k |
| Spring Hamlet and its orchard (before woods went by quarters) | 222 | 226 | 402k | 489k |

The first try cost 646k at the wood's edge and 906k inside it. Woods are now
drawn by quarters of a cell with far crowns past 145 m, and a phone's trees
leave their inner branches to the ones near by. Inside the wood is still over
the 500k budget, as it was. High on a computer: 1.9M to 2.3M in the woods
(budget 3M), 293 to 413 draw calls.

Frame rate on a phone and on a Windows PC, and what Forward+ costs a real
graphics card: NOT RUN.

Other settings, same cameras (wood's edge, then hamlet):

| Setting | Draws before | after | Triangles before | after |
|---|---|---|---|---|
| Phone at low | 114, 219 | 130, 221 | 344k, 415k | 391k, 455k |
| Windows, Forward+, high | not measured | 721, 864 | not measured | 1,938k, 2,035k |

Low costs 10 to 14% more triangles than before, inside the budget. Forward+
counts more draw calls than Mobile at high (413, 483) for the same picture; the
budget is 1,500. Opening Rojan, two runs each in turn: before 29.8 and 25.9 s,
after 25.8 and 24.4 s in the container, so no slower.

### Grass, yards, rooms and night (2026-12-26)

`tools/env_benchmark.sh OUT android-high`, a software renderer: counts only, **no phone was
used**. Draws / thousand triangles, before to after: forest 133/451 to 133/452, meadow
119/237 to 119/237, valley 225/393 to 225/397, village 202/438 to 199/402 (wheat is
lighter now).

Moving faces (same day, same tool): village 199 to 213 draws, forest unchanged at 133.
Giving everybody the moving head all the time cost 34 draws, so only people within 6 m
have it; everybody else stays at two draws.

### The larger land on a phone's settings (2026-12-28, 0.15.0zzb)

`play_shots.tscn --phone=1 --quality=medium`, the same two places as in 0.15.0zza, a software renderer:
counts only, **no phone was used**. `--parts` hides one part of the world after another and tells what each costs.

| Place | Draws before | after | Triangles before | after |
|---|---|---|---|---|
| River valley, looking far | 312 | 319 | 498k | 564k |

The first try had 339 draws there; 22 of the 27 added were far ground, which is now drawn sixteen squares at a time
(`RojanChunks._join_wide`). The triangles added are mostly trees that stand elsewhere since the map's size
changed. The budget of 300 and 500k is passed a little here, as it was before. Peak memory with Rojan open: 5,890 to 6,183 MB
in the container (it holds the graphics memory too); opening it 67 to 77 s there with software drawing.
