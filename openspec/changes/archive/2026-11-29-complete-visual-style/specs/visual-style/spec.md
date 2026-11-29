## ADDED Requirements

### Requirement: Every family on the palette
Every content family SHALL take its colours from the look's palette roles: people's machines white and grey with one
accent, natives and creatures in lifted earth tones, rivals and thieves gunmetal with red accents, ruins pale stone
with cyan glyphs. No large surface SHALL be darker than the trim role, and red SHALL be kept for danger. Colours stored
in the simulation SHALL be lifted only where they are drawn, so the simulation's state is unchanged.

#### Scenario: A native village
- **WHEN** the Commander stands by a native village
- **THEN** its huts show their own hue, lifted, and the world's state hash is the same as before the lift

#### Scenario: Ruins
- **WHEN** the Commander sees a ruin
- **THEN** its pylons are pale stone with cyan glyphs, and only the guardian's eye is red

### Requirement: Ink where it reads
A draw SHALL be able to opt out of the ink lines. Grass and shrubs SHALL be drawn without ink lines; larger shapes
keep them.

#### Scenario: A meadow
- **WHEN** the Commander looks across a meadow
- **THEN** the grass tufts have no ink lines and the trees and rocks among them do
