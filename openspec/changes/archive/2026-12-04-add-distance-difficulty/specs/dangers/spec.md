## MODIFIED Requirements

### Requirement: Dangers at every scale
Every new world SHALL have micro-swarms that harm a suit near them and beds of snappers that bite within reach, and,
from its star's tier 3, a behemoth that tramples whoever is on foot in its way and damages a Walker or Land Explorer
in its path. Their number SHALL grow with the tier (swarms 1, 2, 3, 4, 6; snapper beds 2, 3, 4, 5, 6; behemoths 0, 0,
1, 1, 2), while the harm of each stays the same. A world SHALL have the same dangers every time.

#### Scenario: A snapper
- **WHEN** the Commander stands within reach of a snapper
- **THEN** the suit's integrity falls every two seconds

#### Scenario: A behemoth and the Walker
- **WHEN** a behemoth reaches the Walker
- **THEN** the Walker is damaged and the trample is felt

#### Scenario: Near Harbour
- **WHEN** a world of a tier 1 star is made
- **THEN** it has one swarm, two snapper beds and no behemoth

#### Scenario: Farther out
- **WHEN** the same world is made at each tier from 1 to 5
- **THEN** each tier has more dangers than the one before
