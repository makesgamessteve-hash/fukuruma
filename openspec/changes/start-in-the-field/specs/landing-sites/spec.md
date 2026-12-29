## MODIFIED Requirements

### Requirement: Surveying a world
The Commander SHALL choose a world of the system on the system map at the Jump Ship's controls, and the Jump Ship SHALL
cruise there: to every planet, those without ground too. What it deployed SHALL stay behind. Where nothing of the chain is
on the ground or in the sky of that world, its landing sites SHALL be offered; else its site is the one they stand at.

#### Scenario: Another world
- **WHEN** the Commander, at the Jump Ship's controls, chooses another world with ground on the system map
- **THEN** the range is at that world and its landing sites are offered

#### Scenario: A giant
- **WHEN** the Commander chooses a planet without ground
- **THEN** the Jump Ship is over it, the planet is seen below, and no landing site is offered

#### Scenario: The chain is down
- **WHEN** the Commander chooses another world from any other doll, or another site while a doll of the chain is down on this one
- **THEN** a survey is refused, and the game says why
