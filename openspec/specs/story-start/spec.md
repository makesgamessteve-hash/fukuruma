# story-start Specification

## Purpose

How a game begins: the title screen, a new game (sibling, death mode, a new universe) and the start in the field, with Harbour, where the Jump Ship berths, up the chain; the sandbox for tests.

## Requirements

### Requirement: Title screen and new game
A game started by a player SHALL open on a title screen offering to continue a saved game or to start a new one. A
new game SHALL ask for the Commander's sibling (brother or sister) and the death mode, and SHALL start in a new
random universe. Scenarios, tests and the sandbox option SHALL start on the range as before.

#### Scenario: A new game
- **WHEN** the player chooses a new game and a sister
- **THEN** the game starts in the field in a universe of a new seed, and the story remembers the sister

#### Scenario: The sandbox
- **WHEN** the game is started with the sandbox option
- **THEN** there is no title screen and the Commander stands on the range with every doll out

### Requirement: Docking at Harbour
In Harbour's system the Commander SHALL dock the Jump Ship at Harbour from its seat, and SHALL then be on foot in the
docked ship. The docked Jump Ship SHALL keep its hold, its modules and its identity.

#### Scenario: Home again
- **WHEN** the Commander, back in Harbour's system with one station left behind in another, docks
- **THEN** the Commander stands at the seat in the berth, and on the next launch the Jump Ship still lacks that station

### Requirement: A busy station
Harbour's concourse and corridor SHALL show suited, helmeted crews walking them.

#### Scenario: The concourse
- **WHEN** the Commander enters the concourse
- **THEN** crews are walking in view

### Requirement: The start in the field
A new game SHALL start in a star system of nine planets, with the Jump Ship in orbit of its home world and one of the
Jump Ship's Space Stations at each planet. On the home world that station's Drop Ship SHALL have landed, its Continental
Explorer SHALL be out, and a Land Explorer SHALL be out of that, with the Commander at its controls.

#### Scenario: Where everything is
- **WHEN** a new game starts
- **THEN** nine stations are out, one at each planet, eleven are aboard the Jump Ship, and the Commander sits in the Land
  Explorer on the home world's ground

#### Scenario: Up the chain
- **WHEN** the Commander follows the journal from the start
- **THEN** it leads up through the Continental Explorer, the Drop Ship, the station and the Jump Ship to Harbour's mission board
