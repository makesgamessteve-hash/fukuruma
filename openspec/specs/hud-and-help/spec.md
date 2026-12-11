# hud-and-help Specification

## Purpose

What the visor tells the player at a glance (money, needs, place, contract, the way on and the keys that work now) and the in-game help pages, so a new player can play without the README. Presentation only: none of it changes the simulation.

## Requirements

### Requirement: Visor panels
The helmet view SHALL show, while no talk, menu, map or help is open, a status panel (credits, the room or doll the
Commander is in, hunger and rest bars), the active contract with its pay, and a minimap of the deck's rooms and the way
on aboard, or of the dolls and contacts round the Commander outside. I SHALL hide and show the panels. The panels SHALL
only read the simulation.

#### Scenario: Status at the Harbour
- **WHEN** a new game starts in the Harbour concourse
- **THEN** the status panel names the concourse and the minimap marks the way on

#### Scenario: Contract shown
- **WHEN** the Commander takes a contract at the mission board
- **THEN** the contract panel shows its name and pay

### Requirement: Key line
On keyboard and gamepad the visor SHALL show a line of the keys that work now, named as currently bound, always ending
with the help key.

#### Scenario: Keys while walking
- **WHEN** the Commander walks aboard
- **THEN** the line names the move, run, map and help keys

### Requirement: Help screen
F1 or the HELP touch button SHALL open five help pages (goal, chain of dolls, on foot, needs and money, keys) with the
keys filled in as bound and the journal's next step. Left, Right and F1 SHALL turn the pages; Escape, or F1 on the last
page, SHALL close it without opening the menu. The simulation SHALL keep running while it is open.

#### Scenario: Paging and closing
- **WHEN** the player presses F1, then Right twice, then Escape
- **THEN** the help opens on page 1, shows page 3, and closes without opening the menu

### Requirement: Crown lift tunnel
The express lift from the Bow concourse to the Crown SHALL run through a lit tunnel drawn the whole way to the shaft.

#### Scenario: Riding the express lift
- **WHEN** the Commander rides the express lift to the Crown
- **THEN** the view shows the tunnel ahead, not a wall or empty space
