# interior-transit Specification

## Purpose

The way from the Harbour to the Jump Ship: a tram car waits at every stop, and a waypoint on the visor points to what the journal asks for next.

## Requirements

### Requirement: The tram waits and is shown the way to
A tram car SHALL wait at every tram stop and SHALL be drawn carrying the Commander while they ride; rails SHALL run
between the stops. At Harbour, the visor SHALL point to what the journal asks for next on foot: the mission board
without a contract, then the tram stop, then the Jump Ship's boarding lift once it is nearer, with the distance, and at the
visor's edge with an arrow when it lies outside the view.

#### Scenario: Finding the tram
- **WHEN** the Commander has taken a contract at Harbour's mission board
- **THEN** the visor points to the tram stop, and a car waits there

#### Scenario: Riding
- **WHEN** the Commander rides the tram to the Jump Ship's berth
- **THEN** a car carries them, the berth's car waits, and the visor then points to the boarding lift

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

### Requirement: Boarding lifts
A docked doll SHALL stand on its hangar's floor, and a lift under it SHALL carry the Commander between the floor and the
door in its hull, up and down, in at most 20 seconds, with the hall and the doll in view until the lift is inside the hull.

#### Scenario: Up into the Jump Ship
- **WHEN** the Commander uses the boarding lift in the Jump Ship's berth
- **THEN** the lift rises from the floor to the ship's keel deck, and only then is the Commander aboard

#### Scenario: Down again
- **WHEN** the Commander uses the lift down from a docked doll
- **THEN** it carries them down to the hangar's floor beside the lift

### Requirement: The way between two dolls is seen
In a story game, changing from one doll to another out in the world SHALL be shown as a shuttle's flight from where the
Commander was to where they are, never as a cut, with where to and how far; the controls SHALL rest until it is over.
It SHALL be presentation only, and SHALL be left out in a VR headset.

#### Scenario: Up to the Continental Explorer
- **WHEN** the Commander boards the Continental Explorer from the Land Explorer's seat
- **THEN** the view flies there in a shuttle's cabin, both dolls seen from outside, and ends at the seat
