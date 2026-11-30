## MODIFIED Requirements

### Requirement: Detailed cabins
Each cockpit SHALL have a seat with a pedestal, headrest and armrests; a sloped main instrument panel below the windows
with the screens set into it; a glare shield; a centre pedestal; side consoles; an overhead panel; wall ribs, floor
grating and strip lights. The lights SHALL be drawn glowing.

#### Scenario: At the Walker's controls
- **WHEN** the Commander sits at the Walker's controls
- **THEN** the cabin shows its seat, panel, consoles, buttons and screens, and the view ahead is clear of screens

## ADDED Requirements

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
