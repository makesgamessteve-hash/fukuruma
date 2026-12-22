# doll-models Specification

## Purpose

The dolls as real 3D models: which model each doll is drawn from, how it stands, walks and folds, and what hides from the seat.

## Requirements

### Requirement: Dolls drawn from models
A doll that names a glTF model SHALL be drawn from it, at the doll's real size, both out in the world and docked. From the
Commander's own seat the model's cab SHALL be hidden, as the cockpit stands in for it.

#### Scenario: The Walker's model
- **WHEN** the survey drone looks at the Walker
- **THEN** its model is seen, matching the reference image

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
