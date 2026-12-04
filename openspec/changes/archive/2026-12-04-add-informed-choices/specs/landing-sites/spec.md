## ADDED Requirements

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
