# jump-ship-interior Specification

## Purpose

The Jump Ship's interior, laid out in its own hull (the Keel Line): a keel deck with seven stops, glass galleries among the folded stations, a platform beside each station, districts under each stop, the Drop Ship's hangar, and the Crown, a round glass bridge on the bow tower; rides and lifts that take their time.

## Requirements

### Requirement: A hull-true Jump Ship
The Jump Ship's interior SHALL be laid out in the hull's own frame, inside its spine, keel plate, frames and tower. While
the Commander is inside, the ship's hull and its stowed stations SHALL be drawn, so its windows show the real ship, the
world and the stars.

#### Scenario: Looking out
- **WHEN** the Commander looks through a gallery's roof at a rack that holds a station
- **THEN** the folded station is seen where its bay is

### Requirement: The keel line
A seated maglev SHALL run along the keel from the Stern to the Bow, stopping at the Stern, at Frames 1 to 5 and at the
Bow. It SHALL accelerate and brake at about 1 g up to 1 km/s, taking about two minutes from frame to frame.

#### Scenario: A ride
- **WHEN** the Commander takes the keel line from the Bow to Frame 3
- **THEN** they arrive at Frame 3's platform, having been carried in a car with windows, and nothing else in the
  simulation has changed

### Requirement: Stations to inspect
Every one of the twenty bays SHALL have a collar stop in its frame's gallery, with a lift to a glass platform beside
its station. The platform SHALL have the station's status and a boarding lift into it while it is stowed, and show the empty
cradle when it is deployed.

#### Scenario: Inspecting a station
- **WHEN** the Commander rides the gallery tram to a collar and takes the clamp lift
- **THEN** they stand under the folded station's hull, its status shows READY, and the boarding lift leads inside it

### Requirement: Decks by district
Each stop SHALL have decks below the keel deck with a theme of its own, joined to it by lifts that take time to ride.

#### Scenario: Down a deck
- **WHEN** the Commander takes a district lift down
- **THEN** the cabin travels to the deck below and they step out beside the same lift there

### Requirement: The Crown
The Jump Ship's bridge SHALL be a round hall with glass walls and a dome all round, on top of the bow tower, raised
above the dorsal plates, reached by an express lift from the Bow stop riding in a closed, lit shaft: none of the hull's
own plates SHALL be seen passing through the car. Its seat SHALL be the Jump Ship's controls.

#### Scenario: The view from the bridge
- **WHEN** the Commander stands on the Crown's observation balcony and looks aft
- **THEN** the length of the ship, its racks and its jump ring lie below

#### Scenario: Up the shaft
- **WHEN** the express lift climbs from the Bow to the Crown
- **THEN** the shaft's walls and lit rings are round the car the whole way, never the inside of the hull

### Requirement: Lifts and ramps are seen
Every lift on the Jump Ship's decks SHALL be drawn: a car in a frame with a lit doorway, the express lift's
shaft round the rider with the height shown, the Drop Ship's boarding lift and the one up into the Jump Ship at Harbour.

#### Scenario: The Bow's express lift
- **WHEN** the Commander walks up to the Crown's lift at the Bow stop
- **THEN** its car and lit doorway are in view, and its way runs out through an opening in the wall, never into one

### Requirement: A sense of place and speed
The keel line, the galleries and the concourses SHALL have structure near the eye at regular steps (ribs, lamps,
columns), a colour for each frame, signs with the distances to the ends, and a speed and distance readout while
riding.

#### Scenario: Riding the keel line
- **WHEN** the keel car runs at speed between two frames
- **THEN** ribs and lamps stream past and the visor shows the speed and the distance to the next stop

### Requirement: The racks seen while docked
Aboard the Jump Ship docked at Harbour, the stations it holds SHALL be seen in their racks and shown as aboard, and the
hall SHALL be seen round the ship.

#### Scenario: A concourse in the berth
- **WHEN** the Commander stands in a frame's concourse of the docked Jump Ship and looks up
- **THEN** the folded stations hang in their racks, with the hall behind them
