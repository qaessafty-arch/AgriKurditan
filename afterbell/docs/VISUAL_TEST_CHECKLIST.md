# Visual checklist

For every change that can be seen. Pictures prove a look, never a speed.

## In the container (automatic pictures)

- [ ] `tools/look_tour.sh OUT --quality=medium --only=hero,street,forest,vista,base,combat,night,interior,fields` before and after, one run at a time
- [ ] The same on `high` if the change depends on the preset
- [ ] People: the lines in `CHARACTER_PIPELINE.md`
- [ ] Light: morning, noon, dusk, night, rain, indoors
- [ ] The tour's draws and triangles against `GRAPHICS_PRESETS.md`
- [ ] Import, script errors and missing resources: 0
- [ ] Full test suite; the co-op checks if a person, ride or gun changed

## Look for

- [ ] A face can be read in shade, at dusk and under a scarf
- [ ] Hands on the gun, on the reins, on the wheel; feet on the ground, none sliding
- [ ] No cloth through cloth, no hole at collar, cuff or hem
- [ ] Jacket, trousers, sash and gear can be told apart at 15 m
- [ ] The far ridge is paler than the near one
- [ ] No row, grid or copy to be noticed in trees, grass or stones
- [ ] Nothing glows, nothing is pure black or pure white but the sun

## By a person (mark VERIFIED with name, device and date)

| Check | Phone | Windows |
|---|---|---|
| Menu hero, close | NOT RUN | NOT RUN |
| Walk, run, stop, turn: no jump between movements | NOT RUN | NOT RUN |
| Ten minutes in the valley: speed and heat (`DEVICE_TEST.md`) | NOT RUN | NOT RUN |
| Two players see each other's looks and movement | NOT RUN | NOT RUN |
| Clothing seen by a reviewer | NOT RUN | - |
