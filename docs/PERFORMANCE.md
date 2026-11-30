# Performance

## Budgets checked on every push

`tests/game/budgets.lua` puts the game in its heaviest scenes, on the Ultra level's lights and shadows, and checks what
a frame asks of the GPU. It counts draws and triangles, not milliseconds, so it gives the same answer on every machine:

| Scene | Measured (2026-11-28) | Budget |
|-------|-----------------------|--------|
| On foot at the range (flora, creatures, dolls) | 51 draws, 80k triangles | 400 draws, 600k triangles |
| The Jump Ship's Bow concourse (2026-11-30: the hull and its stations seen from within) | 134 draws, 141k triangles | 400 draws, 600k triangles |
| The Jump Ship's gallery among the stations (2026-11-30) | 143 draws, 145k triangles | 400 draws, 600k triangles |
| The Jump Ship's Crown (2026-11-30) | 78 draws, 148k triangles | 400 draws, 600k triangles |
| The Continental Explorer's biotope | 105 draws, 99k triangles | 400 draws, 600k triangles |
| At the Continental Explorer's controls | 69 draws, 109k triangles | 400 draws, 600k triangles |

The descent from orbit has its own budget (`tests/game/descent.lua`: 700 draws, 1.6 million triangles at every
height).

## The device pass (by hand)

Frame times depend on the device, so they are measured on the devices themselves. Press **F3** in the game for the
performance overlay: frame time (smoothed), frames a second, draws, triangles and the internal resolution.

| Device | Level | Target |
|--------|-------|--------|
| Desktop or laptop with a discrete GPU | High | 60 fps |
| Laptop with integrated graphics | Medium | 60 fps (30 at worst) |
| Desktop browser (Chrome, Firefox, Safari) | Medium | 60 fps |
| Phone or tablet browser | Low | 30 fps |
| VR headset (WebXR) | Medium, per eye | the headset's rate |

For each device, visit these places and note the frame time:
- the range on foot;
- the Jump Ship's Bow concourse and a gallery among the stations;
- the Crown;
- a biotope;
- the descent from orbit;
- a storm.

Where a target is missed, lower that device's starting level (`settings/graphics.lua: default_level`) or the
level's settings, then check again.
