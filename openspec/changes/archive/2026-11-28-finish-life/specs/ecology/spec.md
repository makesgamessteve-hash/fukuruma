## ADDED Requirements

### Requirement: Creatures by biome, skinned, falling as ragdolls
A world's creatures SHALL be drawn from its class's body plans. Each SHALL be drawn as one skinned mesh whose legs move
with their bones. A killed creature SHALL fall as a ragdoll and lie still.

#### Scenario: An ice world
- **WHEN** a world of the ice class makes its species
- **THEN** its grazers are pale and four-legged

#### Scenario: A kill
- **WHEN** a predator is killed
- **THEN** it topples onto its side and its legs come to rest; it no longer moves or hunts
