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
Each cockpit SHALL have a seat with a pedestal, headrest and armrests; a sloped main instrument panel below the windows
with the screens set into it; a glare shield; a centre pedestal; side consoles; an overhead panel; wall ribs, floor
grating and strip lights. The lights SHALL be drawn glowing.

#### Scenario: At the Walker's controls
- **WHEN** the Commander sits at the Walker's controls
- **THEN** the cabin shows its seat, panel, consoles, buttons and screens, and the view ahead is clear of screens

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

### Requirement: Instruments as data
Each steered doll's cockpit SHALL list its instruments in Lua (`cockpit.instruments`), each placed on a surface of
the cabin, from a kit of buttons, switches, knobs, gauges, bars, annunciators, lamps, breakers, keyboards, monitors,
radar and attitude displays, levers, sticks, a yoke, pedals, telegraphs, a jump lever and a head-up display. An
unknown kind or surface SHALL be an error naming the instrument.

#### Scenario: A cockpit full of controls
- **WHEN** each steered doll's cockpit is built
- **THEN** it has many buttons and switches, at least one moving control and several gauges or displays

#### Scenario: A mistake in a mod's cockpit
- **WHEN** a cockpit lists an instrument of an unknown kind
- **THEN** building it fails with an error that names the instrument

### Requirement: Each doll its own cockpit
The cockpits SHALL suit their dolls: twin sticks and a slope lamp in the Walker; engine telegraphs and a leg status
board on the Land Explorer; a yoke, throttle quadrant, HUD and attitude display on the Continental Explorer; a side
stick and gear lever in the Drop Ship; station-keeping sticks and a guarded bay-door lever on the Space Station; the
jump lever and the station rack board on the Jump Ship.

#### Scenario: The six seats
- **WHEN** the Commander sits in each doll's seat in turn and looks ahead and down at the console
- **THEN** each cockpit looks different and matches its reference images

### Requirement: Living controls
The controls SHALL show the doll's steering and state, without changing the simulation: levers, sticks, the yoke and
pedals follow throttle, turn and lift; needles and bars show speed, altitude, climb and heading; the attitude display
banks with turns; radar sweeps turn; lamps show what the doll holds, the autopilot, a slope too steep; annunciators
blink.

#### Scenario: Pushing the throttle
- **WHEN** the Commander drives the Walker ahead at full throttle
- **THEN** its sticks lean forward and its speed needle rises; the state hash is the same as without the cockpit drawn

#### Scenario: The rack board
- **WHEN** the Jump Ship has nineteen stations aboard
- **THEN** nineteen of the rack board's twenty lamps are lit

### Requirement: Cockpits at human scale
Every cockpit's seat, eye height, panels and instruments SHALL be sized for a person of 1.77 m, the Commander as they
walk the dolls.

#### Scenario: Sitting down in the Walker
- **WHEN** the Commander takes the Walker's seat
- **THEN** the panel lies at a seated person's arm's length and the instruments are a person's size
