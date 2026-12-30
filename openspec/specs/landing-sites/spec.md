# landing-sites Specification

## Purpose

Choosing which world of a system the chain goes down to, from a bridge in orbit, and where on it: up to three landing sites, each its own place.

## Requirements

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

### Requirement: The station's scan of the sites
Before the Commander chooses a landing site, the sites menu SHALL show for each site what the Space Station's survey
finds within 2.5 km of it: the dangers it resolves by kind, how many faint signatures it does not resolve, the nearest
settlement with its distance and its people's attitude, and the ruin's distance; and once for the world, its worst
weather and its marvel.

#### Scenario: A world surveyed
- **WHEN** the Commander surveys a world with land
- **THEN** each offered site lists its resolved dangers, its faint signatures, its settlement and its ruin

### Requirement: The survey's resolution
A hazard SHALL be resolved by the survey only when its size reaches the survey's resolution, which SHALL grow with the
hazard's distance from the site and with its stealth; otherwise it SHALL count as a faint signature.

#### Scenario: Far and small
- **WHEN** a gas pocket lies 2 km from a site
- **THEN** the scan counts it as a faint signature, not as a gas pocket
