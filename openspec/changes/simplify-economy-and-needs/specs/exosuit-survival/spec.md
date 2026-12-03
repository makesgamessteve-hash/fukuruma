## MODIFIED Requirements

### Requirement: Needs, and the rooms that meet them
The Commander's hunger and fatigue SHALL rise over time. A galley SHALL feed the Commander, from the doll's stores and
then from rations. Quarters SHALL let the Commander sleep, and a med bay clear the dose and mend the suit. A starving
or exhausted Commander SHALL not mend aboard, and SHALL slowly wear down outside. The visor SHALL warn as needs near
full.

#### Scenario: A meal and a night
- **WHEN** a hungry and tired Commander uses a galley and then quarters
- **THEN** hunger and fatigue are back to zero, with a feedback bundle each time

### Requirement: Dolls need upkeep
Each doll SHALL have one upkeep meter. Its wear SHALL grow while the doll moves, and while the Commander is aboard a
doll with life support. Above half, the wear SHALL cost top speed; when it is full, the doll SHALL no longer restore
the suit. The engine room SHALL reset the wear. A biotope's crop SHALL ripen, and harvesting it SHALL give rations. The
cockpit screens SHALL show the upkeep. A save's separate air plant wear SHALL be merged into the doll's wear.

#### Scenario: An overhaul
- **WHEN** a worn doll's engine room is used
- **THEN** its wear is zero and it reaches its full speed again

#### Scenario: Worn out
- **WHEN** a doll's wear is full
- **THEN** it no longer restores the suit of the Commander aboard
