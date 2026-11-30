## MODIFIED Requirements

### Requirement: Dolls are data
Every doll SHALL be defined in Lua: its size, what it carries docked, where it stands once deployed, its seat and its
hull parts. Mods SHALL add dolls the same way. Each doll's hull SHALL be built from its parts at its real size.

#### Scenario: The registry
- **WHEN** the dolls are listed
- **THEN** the Jump Ship is 220 km, the Space Station 31 km, the Drop Ship 12 km, the Continental Explorer 6.7 km,
  the Land Explorer 1.44 km, the Walker 72 m and the Exosuit 3.6 m, and each hull is about its doll's size

### Requirement: Continental Explorers leave stations in Drop Ships
A Space Station SHALL carry one Drop Ship, holding a Continental Explorer. A station SHALL NOT deploy a Continental
Explorer itself. At the start, the Continental Explorer's parent SHALL be the Drop Ship waiting beside it.

#### Scenario: Deploying from a station
- **WHEN** the Commander at a station's controls deploys while its Drop Ship is aboard
- **THEN** the Drop Ship comes out with a Continental Explorer aboard, and a Continental Explorer cannot be deployed
  directly

#### Scenario: One Drop Ship per station
- **WHEN** the station's Drop Ship is already out and the Commander deploys another
- **THEN** nothing comes out

## ADDED Requirements

### Requirement: Every doll fits where it rides
A doll def MAY list bays (`bays[kind] = {size, turn, at, shown}` in hull units) and `folded`. Every carried doll,
folded where it folds, SHALL fit its bay on every axis; a carrier SHALL have a bay for each doll it carries of that
kind, its bays SHALL NOT overlap, and a carried doll without a bay SHALL fit inside its carrier's bounding box.

#### Scenario: The physical fit
- **WHEN** every doll's bays are checked against the stowed hulls of what they carry
- **THEN** each fits, the bays hold the counts and do not overlap

### Requirement: The Jump Ship is a carrier
The Jump Ship SHALL carry twenty folded Space Stations, one per world it may survey in a system, and a Drop Ship;
each Space Station SHALL hold one Drop Ship in its hangar drum.

#### Scenario: The counts
- **WHEN** the dolls are listed
- **THEN** the Jump Ship carries twenty Space Stations and the Space Station one Drop Ship

#### Scenario: The carrier's open racks
- **WHEN** the Jump Ship is drawn with nineteen stations aboard
- **THEN** nineteen folded stations are drawn in its racks, and never more than its twenty bays

#### Scenario: A station unfolds
- **WHEN** a Space Station is deployed from the Jump Ship
- **THEN** it eases out folded, then its rings and command arm open over six seconds, without changing the simulation
