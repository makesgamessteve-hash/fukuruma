# ecology Specification

## Purpose

Each world's living creatures: species from the seed through a body-plan grammar, herds and packs with low-rate behaviours, passive stealth against predators, and the Exosuit's defensive tools (flares as decoys, the stun).

## Requirements

### Requirement: Species from the seed
Each world SHALL have species made from its seed by a body-plan grammar, the same every time. Its herds and packs
SHALL be sensor hazards. Its predator packs SHALL number 1, 2, 2, 3 and 4 for its star's tiers 1 to 5.

#### Scenario: The same world twice
- **WHEN** a world's species are made twice
- **THEN** they are the same

#### Scenario: Harbour's own world
- **WHEN** the Commander walks the world of Harbour's star (tier 1)
- **THEN** one predator pack roams it

### Requirement: Passive stealth
A predator SHALL notice the suit only close by while it walks, farther while it runs, and from far away after a ping.

#### Scenario: Walking past a pack
- **WHEN** the Commander walks past a predator pack 40 m away
- **THEN** none of them hunts the suit

### Requirement: Decoys and the stun
A flare SHALL draw predators within its range away while it burns. The stun SHALL stop the creatures close in front
for a while.

#### Scenario: A flare
- **WHEN** a predator hunts the suit and the Commander throws a flare
- **THEN** the predator goes for the flare and leaves the suit

### Requirement: Creatures are easy to see
A creature's body SHALL fill its size: a torso, a head, legs and a tail, with markings for its role. Its eyes SHALL glow,
red for predators.

#### Scenario: A predator nearby
- **WHEN** a predator stands 10 m from the Commander
- **THEN** its body and glowing eyes are clearly seen over the grass

### Requirement: A burning flare is seen
A burning flare SHALL be drawn as a glowing stick that sparks and smokes, as well as its light.

#### Scenario: Throwing a flare
- **WHEN** the Commander throws a flare
- **THEN** a glowing, sparking flare is seen where it landed until it burns out

### Requirement: Creatures by biome, skinned, falling as ragdolls
A world's creatures SHALL be drawn from its class's body plans. Each SHALL be drawn as one skinned mesh whose legs move
with their bones. A killed creature SHALL fall as a ragdoll and lie still.

#### Scenario: An ice world
- **WHEN** a world of the ice class makes its species
- **THEN** its grazers are pale and four-legged

#### Scenario: A kill
- **WHEN** a predator is killed
- **THEN** it topples onto its side and its legs come to rest; it no longer moves or hunts
