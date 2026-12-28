## MODIFIED Requirements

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

## ADDED Requirements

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
