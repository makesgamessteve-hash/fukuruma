## ADDED Requirements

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

## MODIFIED Requirements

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
