# story-start Specification

## Purpose

How a game begins: the title screen, a new game (sibling, death mode, a new universe) and the start at Harbour, where the Jump Ship berths; the sandbox for tests.

## Requirements

### Requirement: Title screen and new game
A game started by a player SHALL open on a title screen offering to continue a saved game or to start a new one. A
new game SHALL ask for the Commander's sibling (brother or sister) and the death mode, and SHALL start in a new
random universe. Scenarios, tests and the sandbox option SHALL start on the range as before.

#### Scenario: A new game
- **WHEN** the player chooses a new game and a sister
- **THEN** the game starts at Harbour in a universe of a new seed, and the story remembers the sister

#### Scenario: The sandbox
- **WHEN** the game is started with the sandbox option
- **THEN** there is no title screen and the Commander stands on the range with every doll out

### Requirement: The start at Harbour
A new game SHALL start with the Commander on foot in Harbour's concourse, the Jump Ship docked in Harbour's hangar
with every other doll in its holds. The Commander SHALL reach the Jump Ship's bridge on foot and launch it from its
seat, in first person and without a cut.

#### Scenario: Aboard and away
- **WHEN** the Commander takes the tram to the Jump Ship's berth, goes up its ramp, walks to its bridge and uses the seat
- **THEN** the Jump Ship is out of Harbour with the Commander at its controls, able to jump

### Requirement: Docking at Harbour
In Harbour's system the Commander SHALL dock the Jump Ship at Harbour from its seat, and SHALL then be on foot in the
docked ship. The docked Jump Ship SHALL keep its hold, its modules and its identity.

#### Scenario: Home again
- **WHEN** the Commander, back in Harbour's system with one station left behind in another, docks
- **THEN** the Commander stands at the seat in the berth, and on the next launch the Jump Ship still lacks that station

### Requirement: A busy station
Harbour's concourse and corridor SHALL show suited, helmeted crews walking them.

#### Scenario: The concourse
- **WHEN** a new game starts
- **THEN** crews are walking in view
