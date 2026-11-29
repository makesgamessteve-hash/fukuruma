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
A world SHALL offer up to three landing sites on land, far apart, each described by its terrain and height. Each site
SHALL have its own hazards, settlements and ruins; the first site SHALL be the one the game chose before.

#### Scenario: A second site
- **WHEN** the Commander chooses the second site of a world
- **THEN** the world's key names the site, and its contents differ from the first site's
