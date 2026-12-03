# interior-transit Specification

## Purpose

The way from the Harbour to the Jump Ship: a tram car waits at every stop, and a waypoint on the visor points to what the journal asks for next.

## Requirements

### Requirement: The tram waits and is shown the way to
A tram car SHALL wait at every tram stop and SHALL be drawn carrying the Commander while they ride; rails SHALL run
between the stops. At Harbour, the visor SHALL point to what the journal asks for next on foot: the mission board
without a contract, then the tram stop, then the Jump Ship's ramp once it is nearer, with the distance, and at the
visor's edge with an arrow when it lies outside the view.

#### Scenario: Finding the tram
- **WHEN** the Commander has taken a contract at Harbour's mission board
- **THEN** the visor points to the tram stop, and a car waits there

#### Scenario: Riding
- **WHEN** the Commander rides the tram to the Jump Ship's berth
- **THEN** a car carries them, the berth's car waits, and the visor then points to the ramp

### Requirement: Steady floors in giant halls
Indoor surface patterns SHALL stay fixed to their surfaces however large the room, without swimming as the camera
moves.

#### Scenario: The berth's floor
- **WHEN** the Commander walks on the floor of the hall to the Jump Ship's berth
- **THEN** its plates stay in place

### Requirement: Choosing a stop
At a stop of a tram line with more than two stops, the use command SHALL ask where to, listing the line's other
stops in order, and the tram SHALL go straight to the stop chosen. Lines of two stops SHALL go on to the other stop.

#### Scenario: Out to the frame ring
- **WHEN** the Commander takes Frame 3's starboard gallery tram at its concourse and chooses the end lounge
- **THEN** the tram passes the station collar and stops at the end lounge

#### Scenario: Staying
- **WHEN** the Commander asks the keel line where to and chooses to stay
- **THEN** the menu closes and no ride starts
