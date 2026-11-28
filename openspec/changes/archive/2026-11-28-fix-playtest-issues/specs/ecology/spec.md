## ADDED Requirements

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
