# 02 — Five art directions

Baseline: `01-discovery.md` (commit `1aa6364`, decision 20 shipped). The four reference scenes every option is
described against:

- **A — Gameplay:** on foot on a terran plain at mid-afternoon, the Walker 30 m ahead (`chain_from_range`,
  `fukuruma_on_foot`).
- **B — Interior:** the Walker's galley seen from its door (`style_galley`).
- **C — Character:** the Exosuit seen from the survey drone (`first_person_drone`); Harbour's crews
  (`story_concourse`).
- **D — UI:** the visor on foot with scan labels (`sensors_visor`) and the Land Explorer's cockpit screens
  (`chain_seat_land_explorer`).

`concepts/palettes.png` shows each option's palette as swatches. **It is a concept sheet, not a game capture.**
No image generator is available here; the scene examples are text briefs.

---

## 1. Sleek Hard Sci-Fi — *finish the current look* (incumbent)

- **Thesis:** real spacecraft, drawn clean: white and grey machines with one accent each, lit softly, outlined by a
  thin ink line.
- **Experience and mood:** calm competence, wonder at scale; NASA hardware meets a clean anime production.
- **Pillars:** function shows (panel lines, hatches, markings); restraint (one accent a doll); light, never dark;
  one HUD language.
- **Shape language:** hard surfaces, chamfers, tapers, greebles; silhouettes read as tools (legs, booms, bays).
  Proportions as now (sizes in metres are fixed).
- **Palette:** hull white `#E6E8EB`, light grey `#B8BEC7`, trim grey `#6B717A`, glass blue `#2A5577`, doll accents
  (Walker orange `#ED8A3A`, Land Explorer sage `#ADC28F`, Continental blue `#4F9BE0`, Drop Ship red `#D9463B`, Jump
  Ship violet `#8C7CF0`, station teal `#4FC7C0`); HUD white `#F0F7FF`, cyan `#80DBFF`, amber `#FFC252`, red `#FF5C4D`.
- **Materials and texture:** PBR stays; low metalness painted panels; procedural panel seams, decals and hazard
  stripes; no grime darker than mid grey.
- **Lighting, shadows, post:** bright cool fill, soft cool lamps, 3-band soft cel, 1-pixel ink lines fading with
  distance, faint bloom, neutral grade, Bayer dither.
- **Characters:** suits white with the crew's colour on shoulders and helmet; natives and creatures keep their
  shapes, moved onto palette roles (earth tones lifted, outlined).
- **Environments and props:** worlds stay physically lit (the planet is the colour); interiors pale with labelled
  fittings; ruins pale stone with cyan glyph glow.
- **UI and typography:** 8×8 pixel font; glass panels with a cyan rule; corner brackets; one palette.
- **Animation and effects:** unchanged timing; particles take the palette roles (white steam, cyan scans, amber
  sparks, red danger).
- **A:** a white Walker with orange accents on green grass under a blue sky; soft blue-grey shade on its far side;
  a 1-pixel ink line around legs and body; the visor's cyan brackets in the corners.
- **B:** white tiles, pale grey composite table, blue fabric chairs, a cool ceiling panel lit softly, the orange
  livery band at hand height; ink lines along the counters.
- **C:** the Exosuit white with orange plates, a cyan visor; crews' suits white with coloured shoulders.
- **D:** white text on blue-glass screens; cyan scan labels above the console; amber only for warnings.
- **Technical approach:** already in the engine (`OUTLINES`, `CEL`, `fk.ui.COLORS`); remaining work is palette roles
  for natives, rivals, thieves, ruins, outposts, creatures; screen word-wrap; the star's halo; the stale guide.
- **Pipeline:** colour constants and shader parameters only. **Feasibility:** proven on every target (CI run 118).
- **Readability:** high; danger red stays unique; colour-vision matrices unaffected.
- **Performance:** measured: no draw or triangle change; ink pass cost on devices unmeasured.
- **Cost:** low. **Risks:** can read as sterile without more decals and markings.
- **Verdict: feasible** (it is the current specification, `visual-style`).

## 2. Anime Space Opera — *bright hero mecha*

- **Thesis:** every doll is the hero machine of a TV opening: tricolour liveries, hard cel, bold lines, big effects.
- **Experience and mood:** excitement, swagger, readable action; Saturday-morning space opera.
- **Pillars:** bold colour blocks; hard light; motion you can feel (speed lines, impact frames); heroic silhouettes.
- **Shape language:** chunkier shoulders and fins, V-shaped crests on the Exosuit's helmet, exaggerated vents (visual
  parts only; sizes and collision unchanged).
- **Palette:** white `#F4F6FA`, hero red `#E8343C`, hero blue `#2B5FD9`, yellow `#FFC93C`, shadow tint `#5B6BA8`,
  sky top `#3F8CFF` to horizon `#BFE3FF`, HUD white and yellow.
- **Materials and texture:** flat painted plastics, almost no texture; specular as a hard white highlight band.
- **Lighting, shadows, post:** 2 hard bands with a blue-violet shadow tint instead of grey; rim light; 2-pixel
  silhouettes, 1-pixel inner lines; stylised gradient skies; lens-flare stars; stronger bloom on effects only.
- **Characters:** suits in tricolour; crews in team colours; natives with bold markings; creatures with bright
  accents and clear eyes.
- **Environments and props:** saturated grass and seas; ruins with glowing gold glyphs; interiors white with blue
  and red trim.
- **UI and typography:** angular panels with cut corners, yellow headers, bigger titles (a 16-pixel title font);
  impact text ("SCAN!") on big moments.
- **Animation and effects:** speed lines on sprint and jump; impact frames (inverted 2-frame flash) on hits, gated by
  the "Light flashes" comfort setting; glowing trails.
- **A:** a red-white-blue Walker under a gradient sky, a hard violet shadow on its far side, a thick black outline;
  speed lines when the Commander runs.
- **B:** white galley with red and blue trim, hard-banded light pools, yellow signage.
- **C:** the Exosuit with a crest and blue chest, red shoulders; crews in team colours.
- **D:** yellow headers on angular navy-and-white panels, white text, big "SCAN READY".
- **Technical approach:** CEL to 2 hard bands with a shadow tint uniform; silhouette pass widened to 2 pixels; sky
  gradient override in `atmosphere.glsl`; overlay effects (speed lines, impact frames) in `main.lua`; new parts on
  the dolls; a second font atlas.
- **Pipeline:** shaders, constants, a 16-pixel font (CC0 or made here). **Feasibility:** WebGL 2 fine.
- **Readability:** strong silhouettes; risk that saturated liveries compete with danger red; impact frames need the
  flash comfort gate (photosensitivity).
- **Performance:** same geometry budget (+ a few parts); slightly more overlay sprites.
- **Cost:** medium. **Risks:** the physical atmosphere and planets clash with stylised skies; saturated colour is the
  opposite of decision 20's "subtle colour".
- **Verdict: conditional** — needs decision 20 and the `visual-style` spec amended (subtle → saturated colour; soft →
  hard light); keep the physical sky from space.

## 3. Ligne Claire Frontier — *a clear-line graphic novel*

- **Thesis:** space exploration as a European clear-line comic: one even ink line, flat colour fields, no gradients.
- **Experience and mood:** adventure, curiosity, a sunny travelogue; every frame a panel.
- **Pillars:** one line weight everywhere; flat colour; graphic skies; legibility over realism.
- **Shape language:** simplified, rounded silhouettes; fewer greebles; readable contours on terrain (ridgelines
  drawn).
- **Palette:** ink `#1D1F2A`, paper white `#F7F3E8`, sky `#9CC9E3`, sand `#E9D8A6`, sage `#A9C29A`, coral `#E07A5F`,
  ochre `#D9A441`, slate `#6C7A89`.
- **Materials and texture:** PBR replaced by flat albedo with one shadow tone; procedural patterns become sparse
  hatching; no specular except glass.
- **Lighting, shadows, post:** two flat tones (lit, shadow) and cast shadows as flat shapes; skies in 3–4 flat bands;
  clouds as outlined flat shapes; no bloom; no dither (flat fields).
- **Characters:** suits as flat white with ink outlines and coloured panels; natives and creatures simplified.
- **Environments and props:** ridgelines inked at every distance; flora as outlined clumps; water as flat bands with
  white wave lines.
- **UI and typography:** caption boxes (paper white, ink border, black text); speech-balloon dialogue for natives.
- **Animation and effects:** effects as drawn shapes (puffs with outlines, star-burst impacts).
- **A:** a white Walker with coral panels on sage grass, a flat slate shadow, an even ink line around it and around
  the distant ridges, a banded sky.
- **B:** paper-white galley, ochre table, flat light, hatching under the counter.
- **C:** the Exosuit flat white, coral plates, ink outline; crews as flat coloured figures.
- **D:** cream caption boxes with black text for hints; balloons for the ship AI.
- **Technical approach:** replace the lighting model (flat bands), distance-independent edge detection (terrain
  noise risk), flat skies and clouds, new UI text colour path.
- **Pipeline:** shaders and UI; content colours. **Feasibility:** WebGL 2 fine; terrain edge noise unproven.
- **Readability:** very clear shapes; black text on cream conflicts with the `ui` requirement "Text reads on any
  background" (dark drop shadow) — needs a panel rule instead.
- **Performance:** cheaper lighting, costlier edges at distance.
- **Cost:** medium–high. **Risks:** loses the modern light the concept promises; procedural terrain can turn into line
  noise.
- **Verdict: conditional, close to incompatible** — needs decision 9 ("modern light"), the `rendering` PBR lighting
  requirement, AGENTS' "keep PBR materials, shadows and effects to the standard", the `ui` text rule and decision 20
  amended.

## 4. Cassette Futurism — *the future as imagined in 1982, kept light*

- **Thesis:** chunky, tactile spaceflight: off-white plastics, CRT screens, stencilled numbers and hazard stripes.
- **Experience and mood:** hands-on, analogue, trustworthy machines; the hum of fluorescent tubes.
- **Pillars:** tactility (switches, knobs, handles); information on screens, not in the air; stencil and stripe;
  warm-light but light.
- **Shape language:** thick bevels, big radii, handles and latches, exposed cable runs, numbered hatches.
- **Palette:** bone `#E8E2D0`, putty `#C9BFA5`, graphite `#4A4A48` (small parts only), signal orange `#F08A24`,
  hazard yellow `#F2C230`, CRT green `#7CFF8A`, CRT amber `#FFB547`, smoked glass `#2E3B3A`.
- **Materials and texture:** matte plastics and painted metal; stencilled decals; light wear on edges (lighter, not
  darker).
- **Lighting, shadows, post:** soft warm fluorescent, slight film grain, CRT scanlines and phosphor glow **on screens
  only**, a touch of chromatic softness on screens.
- **Characters:** suits bone with orange shoulder blocks and numbered chest plates; natives unchanged in shape.
- **Environments and props:** worlds physical; interiors bone and putty with orange signage; ruins neutral.
- **UI and typography:** green or amber phosphor terminal text on smoked-glass panels; wireframe vector galaxy map;
  blinking cursor in the journal.
- **Animation and effects:** screen flicker on power changes; vector-line effects for scans.
- **A:** a bone-white Walker with orange stripes and stencilled numbers on grass; soft warm light.
- **B:** bone galley, putty cabinets, orange labels, fluorescent tube light, a small CRT menu board.
- **C:** the Exosuit bone with orange blocks and a number on the chest; crews' numbers per team.
- **D:** green phosphor text with scanlines on smoked-glass screens; the visor as a vector overlay.
- **Technical approach:** screen material kind with scanlines and phosphor in `gbuffer.glsl`; decals and stencils as
  shader patterns; grain in `post.glsl`; vector map rendering in `navmap.lua`.
- **Pipeline:** shaders and constants; stencil glyphs from the existing font. **Feasibility:** WebGL 2 fine.
- **Readability:** phosphor green must not clash with "good"/natural greens; grain must be off in palette mode and
  low tiers.
- **Performance:** small cost (grain, screen kind).
- **Cost:** medium. **Risks:** drifts toward warm and dim, which the owner rejected; dated rather than slick.
- **Verdict: conditional** — needs decision 20 amended (warm tone; "realistic white and grey" → bone and putty).

## 5. Pearl Biotech — *the Makers' grace*

- **Thesis:** the dolls were grown, not built: pearl shells, flowing curves and soft inner light.
- **Experience and mood:** awe, mystery, serenity; living ships for a story about the Makers.
- **Pillars:** curves over corners; nacre and glow; light from within; quiet UI.
- **Shape language:** lathe- and torus-heavy hulls, ribs and shells, membranes; arches everywhere (the carving).
- **Palette:** pearl `#F2EEF0`, nacre lilac `#C9B8E0`, seafoam `#9FE3D0`, coral blush `#F2A7A0`, tide `#2E5E73` (small
  accents), glow cyan `#7FF0FF`.
- **Materials and texture:** iridescent thin-film on Maker surfaces (hue shifts with angle), soft wrap lighting,
  glowing veins as emission patterns, no panel lines on Maker parts; people's fittings stay hard and white.
- **Lighting, shadows, post:** wrap diffuse, soft rim light, gentle bloom on veins, pastel grade; outlines thin and
  tinted, not black.
- **Characters:** suits pearl with lilac seams; natives unchanged; the sibling's suit Maker-grown.
- **Environments and props:** worlds physical; marvels and ruins iridescent; interiors pearl shells with white
  fittings.
- **UI and typography:** hairline arcs and circles, translucent holographic panels, a rounded 8-pixel font.
- **Animation and effects:** slow breathing glow on veins; scan pulses as rings.
- **A:** a pearl Walker with lilac sheen and glowing seams on green grass, soft rim light.
- **B:** a galley inside a nacre shell, ribs curving overhead, white human fittings, soft glow strips.
- **C:** the Exosuit pearl with lilac seams; crews alike.
- **D:** hairline circles round labels; translucent rounded panels; a rounded font.
- **Technical approach:** new surface kind (thin-film) and wrap lighting in shaders; hull parts rebuilt with lathes
  and tori (visual only, sizes kept); a new font atlas.
- **Pipeline:** shaders, rebuilt part lists for 8 dolls, a font. **Feasibility:** WebGL 2 fine; triangle counts rise
  (budget has room: 600k vs ~120k).
- **Readability:** pastel low-contrast scenes; danger red must stay saturated; holographic panels need a drop shadow.
- **Performance:** more triangles (curves), cheap shaders.
- **Cost:** high. **Risks:** loses "hard sci-fi"; re-modelling eight dolls is large; furniture shapes must keep their
  footprints (collision).
- **Verdict: conditional** — needs decisions 19 and 20 amended (hard sci-fi → biotech) and a modelling budget.

---

## Comparative matrix

| | 1 Sleek Hard Sci-Fi | 2 Anime Space Opera | 3 Ligne Claire | 4 Cassette Futurism | 5 Pearl Biotech |
|---|---|---|---|---|---|
| Fits decision 20 as written | Yes | No (saturated, hard) | No (flat, no PBR) | No (warm, bone) | No (biotech) |
| Spec/decision amendments | None | Decision 20, `visual-style` | Decisions 9, 20; `rendering`, `ui`; AGENTS PBR rule | Decision 20, `visual-style` | Decisions 19, 20, `visual-style` |
| Shader work | Small (done) | Medium | Large | Medium | Medium |
| Content work | Small (palette roles) | Medium (parts, font) | Medium | Medium | Large (8 hulls, font) |
| Collision/size risk | None | Low (visual parts only) | Low | Low | Medium (furniture footprints) |
| Performance | Measured, flat | ≈ flat | ≈ flat (edges cost) | Small cost | More triangles |
| Readability/accessibility | High | High, flash gate needed | High, text rule change | Medium | Medium (low contrast) |
| Relative cost | Low | Medium | Medium–high | Medium | High |
| Verdict | **Feasible** | Conditional | Conditional (near incompatible) | Conditional | Conditional |

## Recommendation

**Option 1, Sleek Hard Sci-Fi**, finished rather than replaced. It is what the owner chose an hour ago, it is proven
on every target, and it needs no amendments. The remaining work closes the gaps in `01-discovery.md` §6: palette
roles for natives, rivals, thieves, ruins, outposts and creatures (D2), the style guide (D1), screen word-wrap (D4),
the star's halo (D5), and a motion and device check of the ink lines (D6). Option 2 is the strongest alternative if
the owner wants more "anime" energy; its speed lines and impact frames could also be borrowed into option 1 behind
the comfort settings.

**Status: waiting for the owner's selection.** No game implementation changes until a direction is chosen.
