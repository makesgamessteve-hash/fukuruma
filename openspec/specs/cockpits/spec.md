# cockpits Specification

## Purpose

The cockpit or bridge around every doll's seat: windows, screens, controls and how far the Commander's head turns.

## Requirements

### Requirement: A cabin at every doll's controls
Every doll steered from a seat SHALL have a cabin around it, sized for the Exosuit. The cabin SHALL have windows to
look out of, a console with screens, and control sticks with the Commander's hands on them.

#### Scenario: Seats up the chain
- **WHEN** the Commander sits at the controls of the Walker, the Land Explorer and the Continental Explorer
- **THEN** each view shows its cabin and the world through its windows, matching the reference images

### Requirement: Screens
A doll's screens SHALL show its name, what it holds docked, the dolls around it and how far away they are, its
altitude, and the controls. Their text SHALL appear on the screens and fit them. At a doll's controls, the screens
SHALL replace the visor HUD.

#### Scenario: What the Walker knows
- **WHEN** the Commander sits in the Walker
- **THEN** its screens name it, show an empty hold and the Land Explorer's distance, and all three can be read

### Requirement: The seat rig
In a seat, the Commander's head SHALL turn at most 110° to either side of the doll's front.

#### Scenario: Looking back
- **WHEN** the Commander tries to look straight back from a seat
- **THEN** the view stops at the limit

### Requirement: Detailed cabins
Each cockpit SHALL have the following, with the lights drawn glowing:
- a seat with a pedestal, headrest and armrests;
- a sloped console;
- side consoles with lit button rows;
- an overhead panel;
- wall ribs, floor grating and strip lights.

#### Scenario: At the Walker's controls
- **WHEN** the Commander sits at the Walker's controls
- **THEN** the cabin shows its seat, consoles, buttons and screens

### Requirement: Screens wrap their text
The text on cockpit screens SHALL wrap by words to the screen's width and height. A word longer than a line SHALL break
with a hyphen at the end of the line. Bridges with many screens SHALL have a console wide enough for them.

#### Scenario: A long line
- **WHEN** a screen shows "EXPLORATION WALKER" and it is too narrow for the whole line
- **THEN** the screen shows it on two lines, without cutting a word that fits a line

#### Scenario: A word longer than the screen
- **WHEN** a screen nine letters wide shows "CONTINENTAL"
- **THEN** it shows "CONTINEN-" and "TAL"

### Requirement: Hand-made bridges
The big dolls' bridges SHALL each have their own furniture behind the seat, suited to what the doll does: a star map
on the Jump Ship, an operations table on the station, a navigation table on the Continental Explorer, a chart table on
the Land Explorer. They SHALL be lit.

#### Scenario: Looking back from the seat
- **WHEN** the Commander stands by the Jump Ship's seat and looks back
- **THEN** the star map glows over its table on the lit bridge
