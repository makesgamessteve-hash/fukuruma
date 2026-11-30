# phased-planets Specification

## Purpose

Planet generation in phases: a world plan seen from afar, a region with only the great landmarks seen from orbit, and full-detail ground in zones around the landing site and wherever the player goes.

## Requirements

### Requirement: Phased generation
A rocky world SHALL be generated in three phases: the plan (its continents) for chunks seen from afar, the region (the
continents and the great landmarks: mountain ranges and canyons) for the view from orbit, and the ground (every
layer) in detail zones. A coarser phase SHALL leave a finer layer out at its mean, so the phases agree on average.
The simulation SHALL use the ground everywhere.

#### Scenario: From the Space Station
- **WHEN** a world is drawn from 400 km up
- **THEN** its chunks come from the plan and the region only

#### Scenario: On the ground
- **WHEN** the Commander stands on the ground
- **THEN** the chunks around them come from the ground, with its hills

### Requirement: Detail zones
A detail zone SHALL be planned round the landing site as soon as the site is chosen, and one SHALL be added wherever
the eye comes below 25 km and no zone covers it. A zone SHALL reach about as far as the eye can see from a doll on
the ground (80 km) and SHALL stay. While a zone's detailed chunk is built, the region's chunk SHALL stand in.

#### Scenario: Going somewhere new
- **WHEN** the Commander comes down far from every zone, and later returns to the first
- **THEN** a new zone is added there, and none on returning
