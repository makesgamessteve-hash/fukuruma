## MODIFIED Requirements

### Requirement: Watching the chain
At a doll's controls, the survey drone SHALL circle that doll at a distance scaled to its size, and SHALL see it and
what rides in its open bays. The ship AI SHALL name each deploy, recall, boarding, teleport and autopilot event in a
line of text. A deployed doll SHALL be seen easing out of its parent. Dolls SHALL be drawn at any distance.

#### Scenario: From the Walker and the Land Explorer
- **WHEN** the Commander boards the Walker, looks through the drone, then deploys a Walker from the Land Explorer
- **THEN** the ship AI greets the Commander, the drone circles the Walker, the new Walker eases out of the Land
  Explorer, and the views match the reference images

#### Scenario: The Jump Ship from its drone
- **WHEN** the Commander at the Jump Ship's controls looks through the drone
- **THEN** the Jump Ship is in view with its folded stations in their racks

### Requirement: The Jump Ship is a carrier
The Jump Ship SHALL carry twenty folded Space Stations, one per world it may survey in a system, and a Drop Ship;
each Space Station SHALL hold one Drop Ship in its hangar drum. The folded stations SHALL be seen in their racks at
any distance.

#### Scenario: The counts
- **WHEN** the dolls are listed
- **THEN** the Jump Ship carries twenty Space Stations and the Space Station one Drop Ship

#### Scenario: The carrier's open racks
- **WHEN** the Jump Ship is drawn with nineteen stations aboard
- **THEN** nineteen folded stations are drawn in its racks, and never more than its twenty bays

#### Scenario: A station unfolds
- **WHEN** a Space Station is deployed from the Jump Ship
- **THEN** it eases out folded, then its rings and command arm open over six seconds, without changing the simulation

#### Scenario: The racks from the Crown
- **WHEN** the Commander looks aft from the Crown's balcony
- **THEN** the folded stations stand in their racks below
