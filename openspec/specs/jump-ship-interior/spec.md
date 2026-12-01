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
its station. The platform SHALL have the station's status and a ramp into it while it is stowed, and show the empty
cradle when it is deployed.

#### Scenario: Inspecting a station
- **WHEN** the Commander rides the gallery tram to a collar and takes the clamp lift
- **THEN** they stand under the folded station's hull, its status shows READY, and the ramp leads inside it

### Requirement: Decks by district
Each stop SHALL have decks below the keel deck with a theme of its own, joined to it by lifts that take time to ride.

#### Scenario: Down a deck
- **WHEN** the Commander takes a district lift down
- **THEN** the cabin travels to the deck below and they step out beside the same lift there

### Requirement: The Crown
The Jump Ship's bridge SHALL be a round hall with glass walls and a dome all round, on top of the bow tower, reached by
an express lift from the Bow stop. Its seat SHALL be the Jump Ship's controls.

#### Scenario: The view from the bridge
- **WHEN** the Commander stands in the Crown and looks aft
- **THEN** the whole length of the ship and its racks are in view
