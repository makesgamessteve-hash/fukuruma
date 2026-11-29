# visual-style Specification

## Purpose

The common look of the whole game (decision 20): sleek hard sci-fi, pale and soft-lit, with thin ink lines, soft cel shading and one HUD palette.

## Requirements

### Requirement: One look
Every doll, room, cockpit and station SHALL share one sleek look: white and light grey hulls with one accent colour
each, pale Maker shells and arches, light cladding, floors and furniture, pale consoles with blue glass screens.
Colour grading SHALL stay close to neutral.

#### Scenario: A styled room
- **WHEN** the Commander stands in the Walker's galley
- **THEN** its walls, floor and ceiling are pale, and no surface but small details is darker than mid grey

### Requirement: Ink lines and soft cel shading
The renderer SHALL draw thin ink lines on the near side of depth steps and at sharp creases close by, fading out with
distance, and SHALL light surfaces in a few soft bands instead of a smooth ramp. Both SHALL be on by default and each
SHALL be switchable in the graphics settings.

#### Scenario: Switching them off
- **WHEN** the player switches the ink outlines and the cel shading off
- **THEN** the renderer's settings report both off and the next frame is drawn without them

### Requirement: Soft light
Lamps inside the dolls SHALL be soft and cool white over a bright fill, and the bloom SHALL be faint. A seated cabin
SHALL be lit by its own fill, which follows the daylight outside.

#### Scenario: At the controls by day
- **WHEN** the Commander sits at the Walker's controls in daylight
- **THEN** the cabin's panels show their own pale grey, not the sky's blue

### Requirement: One HUD
Every screen SHALL use one palette (white text, cyan accents, amber warnings, red for danger) and glass panels with a
thin rule along the top. Scan labels SHALL keep off the cockpit screens' lines and off the hint and ship AI lines.

#### Scenario: Labels in a cockpit
- **WHEN** the Commander sits at the controls with contacts in view
- **THEN** no scan label is drawn over the screens' text or the lines at the bottom
