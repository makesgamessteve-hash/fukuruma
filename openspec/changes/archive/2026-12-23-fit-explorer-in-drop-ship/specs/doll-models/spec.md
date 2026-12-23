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
- **THEN** the Drop Ship keeps a ball of 3,395 m radius clear inside, and the Continental Explorer fits into that ball

