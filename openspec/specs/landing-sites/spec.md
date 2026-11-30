# landing-sites Specification

## Purpose

Choosing which world of a system the chain goes down to, from a bridge in orbit, and where on it: up to three landing sites, each its own place.

## Requirements

### Requirement: Surveying a world
The Commander SHALL choose which world of the system the chain goes down to, from the system map, at the controls of
a doll in orbit, while nothing of the chain is on the ground or in the sky of that system. Worlds without ground SHALL
not be surveyed.

#### Scenario: Another world
- **WHEN** the Commander, at the Jump Ship's controls with the chain up, chooses another world with ground on the system map
- **THEN** the range is at that world and its landing sites are offered

#### Scenario: The chain is down
- **WHEN** a doll of the chain stands on the ground of this system
- **THEN** a survey is refused, and the game says why

### Requirement: Landing sites
A world SHALL offer up to three landing sites on land, far apart, of different kinds where the world has them: by the
water (the sea in sight), on open plains, and in the highlands, in that order; each SHALL be described by its kind and
height and lie on ground gentle enough for the pad. A site by the water SHALL be turned so that the sea lies to the
north, away from where the chain stands. Each site SHALL have its own hazards, settlements and ruins.

#### Scenario: A second site
- **WHEN** the Commander chooses the second site of a world
- **THEN** the world's key names the site, and its contents differ from the first site's

#### Scenario: By the water
- **WHEN** a world with a sea offers its sites
- **THEN** the first is by the water with the sea to its north, and the chain's dolls south of it stand on land
