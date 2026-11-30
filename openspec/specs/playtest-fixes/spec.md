# playtest-fixes Specification

## Purpose

What the playtest bots got stuck on, fixed: the Drop Ship reaching and staying with its station, boarders of recalled dolls, contracts and threads leading to ground, and journal warnings for heat and theft.

## Requirements

### Requirement: The Drop Ship reaches and stays with its station
On autopilot to an orbiting doll, a Drop Ship SHALL fly at no less than six times that doll's orbital speed. On
arrival it SHALL keep pace beside it until the Commander steers, boards another doll or leaves. High above the ground
with no Continental Explorer out, the autopilot SHALL target the Drop Ship's station.

#### Scenario: Station on the far side
- **WHEN** the Drop Ship takes the autopilot to its station while the station is on the far side of the world
- **THEN** it arrives within a quarter of an hour of game time, and twenty seconds later it can still board the station

### Requirement: Recalled dolls take their boarders with them
A boarding party whose doll is no longer in the chain SHALL be dropped without an error.

#### Scenario: Recall with boarders
- **WHEN** a doll with boarders aboard is recalled
- **THEN** the game goes on and the party is gone

### Requirement: Contracts and threads lead to ground
Contract offers and the stars the story's threads pick SHALL be stars whose range world has a surface to land on,
unless no star within reach has one.

#### Scenario: Offers
- **WHEN** the mission board lists its offers
- **THEN** every offered star has a world to come down on

### Requirement: The journal warns before it is too late
On foot, when the temperature differs from 293 K by more than 60 K and suit power is below half, the journal SHALL
name the temperature and power and say to get back inside. While a doll of the Commander's is stolen, the journal
SHALL say to follow its beacon and take it back on foot.

#### Scenario: Heat
- **WHEN** the Commander stands at 430 K with 30% suit power
- **THEN** the journal's line names 430 K and says to go back inside

#### Scenario: Theft
- **WHEN** thieves have taken the Land Explorer
- **THEN** the journal says so and how to take it back
