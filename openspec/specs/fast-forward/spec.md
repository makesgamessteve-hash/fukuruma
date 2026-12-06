# fast-forward Specification

## Purpose

Fast-forward and a skip to the arrival while the autopilot flies, alone, so the descent's waiting legs pass quickly; and the return to normal speed whenever something needs the Commander.

## Requirements

### Requirement: Fast-forward during autopilot
The game SHALL offer fast-forward (key U, a touch button) at 1×, 2× and 4×, cycling on each press, while the doll the
Commander sits in flies on autopilot and no co-op link is open. The speed SHALL change how many ticks run, never the
simulation's state. The visor SHALL show the speed while it is above 1×. Each change SHALL play the `warp` feedback bundle.

#### Scenario: Faster leg
- **WHEN** the Commander engages the autopilot and presses U twice
- **THEN** four ticks run per frame and the leg arrives in a quarter of the frames, at the same state as at 1×

#### Scenario: Not on foot
- **WHEN** the Commander presses U with no autopilot engaged, or in co-op
- **THEN** the speed stays 1×

### Requirement: Skip to arrival
The game SHALL offer a skip (key J, a touch button) while fast-forward is allowed: 16× with the view dimmed and
"SKIPPING TO THE <doll>" shown, until the autopilot arrives or the skip is pressed again.

#### Scenario: Skip
- **WHEN** the Commander presses J on autopilot
- **THEN** sixteen ticks run per frame and the view is dimmed until the autopilot arrives

### Requirement: Back to normal speed
Fast-forward and the skip SHALL end, back to 1×, on anything that needs the Commander: the autopilot arriving or ending, a
hazard stop, a slope too steep, an alert, being noticed, a breach, a theft, a raid, boarders, a hit, a hail, a rival, a
story beat, a sibling's log, a new need warning, or a co-op link opening.

#### Scenario: Hazard
- **WHEN** a hazard stops the autopilot during fast-forward
- **THEN** the speed is 1× before the next frame
