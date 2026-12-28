# doll-models Specification

## Purpose

The dolls as real 3D models: which model each doll is drawn from, how it stands, walks and folds, and what hides from the seat.

## Requirements

### Requirement: Dolls drawn from models
Every doll of the Fukuruma chain SHALL be drawn from a jointed glTF model at the doll's real size: out in the world, docked in
a hangar, and in the Jump Ship's racks. A doll that names no model (a mod's) SHALL be drawn from its hull parts. From the
Commander's own seat the model's bridge SHALL be hidden, as the cockpit stands in for it. A model SHALL stay inside the
size of its doll's hull parts, so that the dolls still fit into each other.

#### Scenario: The Walker's model
- **WHEN** the survey drone looks at the Walker
- **THEN** its model is seen, matching the reference image

#### Scenario: The models
- **WHEN** the survey drone looks at each doll
- **THEN** its model is seen, matching the reference image

#### Scenario: Nested
- **WHEN** a doll's model is measured, folded where it folds
- **THEN** it fits its bay, where the doll that carries it has one (the Space Station, the Jump Ship)

#### Scenario: The Drop Ship's hold
- **WHEN** the models of the Drop Ship and the Continental Explorer are built
- **THEN** the Drop Ship keeps a ball of 3,390 m radius clear inside, and the Continental Explorer fits into that ball

### Requirement: The Walker walks on its legs
The Walker's legs SHALL be posed from how far it has walked, without changing the simulation. A standing foot SHALL stay
where it is on the ground while the hull moves on, feet SHALL be lifted to step, and each foot SHALL stand on the ground
under it as far as its joints reach. The joints SHALL stay within the limits of the model's parts.

#### Scenario: A foot stands
- **WHEN** the Walker walks at full speed over flat ground
- **THEN** a foot in its standing half of the stride moves less than 5 cm over the ground

#### Scenario: On a slope
- **WHEN** the Walker stands on a gentle slope
- **THEN** every foot is on the ground under it

### Requirement: The Land Explorer walks on six legs
The Land Explorer's legs SHALL be posed as the Walker's are, in two groups of three that take turns, inside the room its
joints have.

#### Scenario: Three feet stand
- **WHEN** the Land Explorer walks at full speed over flat ground
- **THEN** at least three feet are on the ground at any time, and a standing foot moves less than 1 m over it

### Requirement: The Space Station's model folds
The Space Station's rings, spokes and command arm SHALL fold towards its axis in the racks and unfold once it is deployed.

#### Scenario: In a rack
- **WHEN** a Space Station rides in the Jump Ship
- **THEN** its model is drawn folded, lying along the ship

### Requirement: The Drop Ship opens at its belt
The Drop Ship's upper half SHALL lift off at the belt for its Continental Explorer, high enough for it to leave over the
engines, and shut again behind it. The engines and the bridge SHALL stay on the lower hull. This SHALL be presentation only.

#### Scenario: Out
- **WHEN** a Continental Explorer is deployed from a Drop Ship
- **THEN** the lid lifts with it, it leaves over the engines to its place, and the lid shuts

#### Scenario: Back aboard
- **WHEN** a Drop Ship takes a Continental Explorer in
- **THEN** it is seen to fly under the lifted lid and down into the hold, and the lid shuts over it

#### Scenario: Called back on the way
- **WHEN** it is taken in again while it is still on its way out
- **THEN** it turns round where it is, and the lid with it
