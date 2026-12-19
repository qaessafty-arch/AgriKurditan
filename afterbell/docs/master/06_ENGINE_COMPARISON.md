# Engine comparison: Godot 4.7 against Unity 6 URP (and Unreal, PC only)

Status: PLANNED. Nothing has been measured yet. The comparison was requested
on 2026-12-18.

## Why this is not done in the build container

- The Unity and Unreal download hosts (`download.unity3d.com`,
  `public-cdn.cloud.unity3d.com`, `unrealengine.com`) are refused by this
  session's network proxy. Neither editor can be installed here.
- The container has 4 CPUs, 15 GB RAM and no GPU. Any frame time measured
  here would be software rendering and would say nothing about a phone.
- No phone is attached to this session.

So the comparison has to be run on a machine with a GPU, and on the
Galaxy S25 Ultra and one lower-tier Android phone.

## Decision rule

Switching engines is a stage-0 change in the Living World directive, so it
needs owner approval. The comparison only recommends. Move off Godot only if
at least one of these holds on the lower-tier phone:

1. The Ash coast scene cannot hold 30 fps at the quality target after the
   lighting and material work in the plan.
2. The engine blocks a stage in 05_LIVING_WORLD_PLAN.md (for example,
   streaming or mount physics) and the fix is larger than the rewrite.

## Test scene (same content in every engine)

- Ash coast, the region at `--at=10,58` (beach and cliff), at 15:00 clear.
- The sea surface with the swell (equal wave count and amplitude).
- Same character model and animations (Quaternius UBC, already in the
  project).
- Same tree and grass density (from the Ash vegetation pass).
- Same light: one directional sun with shadows, the sky, height fog. Baked
  lightmaps are allowed in both engines and must be the same bake budget.
- A fixed camera path of 60 s: walk the beach, turn to the sea, dive, come
  up. The path is recorded once and replayed in each engine.

## Metrics

| Metric | How | Target |
|---|---|---|
| Frame time, p50 and p95 | Profiler on Android (Godot: `--profile`, Unity: Profiler over USB, or Android GPU Inspector) | p95 under 33 ms on the lower-tier phone |
| CPU and GPU time per frame | Engine profiler | Record both; GPU is usually the limit on phones |
| Memory | Android Studio memory view | Under 1.5 GB resident on the lower tier |
| APK size | `ls -l` of the release APK | Record only; the current APK is 91.5 MB |
| Build time, clean | Stopwatch | Record only |
| Visual quality | Same screenshot viewpoint, side by side, judged by the owner | Owner's judgement, recorded in the doc |

Use the same device, the same brightness and the same thermal state for each
run. Run each path three times and report the median.

## Steps to run

1. Godot: `godot --headless` is not enough for this. Use a device build from
   the current branch and the profiler over ADB.
2. Unity 6 URP: build the same scene with the URP mobile asset set and
   baked lighting. Use the Unity Profiler and Frame Debugger.
3. Unreal (PC only, optional): the Mobile renderer is the only realistic
   phone path, and it drops Nanite and Lumen. Only compare the PC build, so
   it measures the visual ceiling rather than phone cost.
4. Record numbers in this file, in a results table, with device model,
   OS version, engine version and build settings.

## Results

Not run yet.

## Notes for the owner

- Realism on phones usually comes from baked lighting, PBR materials and
  the quality of the assets more than from the engine. The comparison should
  check that the Godot scene is set up properly before judging the engine.
- Asset checks from the Living World directive (licence, rig, poly budget,
  mobile cost) apply to every engine. They are not part of this comparison.
