# ground-marvels Specification

## Purpose

The Wonder Director's marvels as places on the ground: a site near the landing site, on the sensors, with a danger while inside and a reward on the first visit.

## Requirements

### Requirement: Marvels as places
A world holding a ground marvel SHALL have it as a place on dry land 0.7 to 1.8 km from the landing site, drawn on the
ground and found by the sensors.

#### Scenario: A crystal forest
- **WHEN** the Commander lands on a world that holds a crystal forest
- **THEN** its spires stand within two kilometres, and the sensors show it

### Requirement: Danger and reward
Each ground marvel SHALL have a danger that works while the Commander is inside it, and a reward given once, on the
first visit, which also records the marvel in the codex.

#### Scenario: The first visit
- **WHEN** the Commander walks into a crystal forest for the first time
- **THEN** crystal is taken aboard and the forest is in the codex, and a second visit gives nothing more

#### Scenario: Running among the spires
- **WHEN** the Commander runs inside a crystal forest
- **THEN** the suit's integrity falls
