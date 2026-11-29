# Style guide

How Fukuruma looks, sounds and speaks, so that new content fits what is there.

## Look

The full visual contract, with rule IDs, tokens and reference scenes, is `docs/visual-style/03-style-guide.md`
(decision 20: sleek hard sci-fi). In short:

- **Modern light, retro resolution.** PBR materials, shadows, ambient occlusion, faint bloom and volumetrics, all
  rendered at a low internal resolution (the "Classic" 480×270 by default). Only the resolution is retro.
- **Thin ink lines and soft cel shading.** One-pixel lines at silhouettes and sharp creases close by, light in three
  soft bands; both on by default and switchable. Grass and shrubs are drawn without lines (`ink = false`).
- **White and grey machines, one accent each.** Hulls are built from parts (`dolls/hull.lua`) in white, light grey,
  trim grey and glass, plus one accent colour a doll. People's interiors are pale, the Makers' shell is pale ribbed
  titanium, lamps are soft and cool over a bright fill.
- **Palette roles** (`data/scripts/look.lua`): no large surface darker than the trim grey. Natives and creatures keep
  their earth tones, lifted where they are drawn (`look.lift`; the simulation's values stay). Rivals and thieves are
  gunmetal with red accents; ruins are pale stone with cyan glyphs.
- **Light tells you what matters.** Room lights are cool white, fires and flares orange, scans and the Makers' light
  cyan, danger red (and red is kept for danger), the story's moments violet.
- **Visor and screens.**
  - Text is the 8-pixel font with a dark drop shadow, centred where it belongs: markers where things are, the ship AI
    at the bottom, menus and dialogue on glass panels with a thin cyan rule (`fk/ui.lua`).
  - White is the text, cyan is information and highlights, amber a warning, red danger, grey old data
    (`ui.COLORS`). The visor shows thin corner brackets, never a dark frame.
  - Scan labels keep off the cockpit screens and the hint lines; screens break over-long words with a hyphen.

## Sound

- Generated with ElevenLabs (`tools/audio/prompts.json`): short, close and physical for actions, and wide, calm loops
  for ambience. Each sound's prompt is kept with it, so it can be generated again.
- Every player action has a sound in its feedback bundle (`feedback.lua`), together with rumble, camera shake and,
  where it fits, light and particles.

## Voice

- **The ship AI** speaks in short capitals: what happened, then what to do. For example: "INTRUDER ALERT: BOARDERS
  IN THE JUMP SHIP. SEAL THE SECTORS (L)."
- **Natives** speak in quotes, plainly, without modern words: "'The takers live far from here.'"
- **Names** of species, factions and people are made from syllables by seeded streams. Players can rename species
  in the codex.
- All of the ship AI's lines are in `data/scripts/strings/en.lua`; new lines go there too.

## Accessibility

- Every action can be rebound in the settings (keys). Touch and gamepad have their own layouts.
- Everything the ship AI says is on screen; there is no spoken line without text.
- Camera shake, light flashes, rumble, head bob, field of view and the turning vignette can be turned down. The
  colour vision setting corrects for protanopia, deuteranopia and tritanopia.
