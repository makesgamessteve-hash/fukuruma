## ADDED Requirements

### Requirement: Choosing a stop
At a stop of a tram line with more than two stops, the use command SHALL ask where to, listing the line's other
stops in order, and the tram SHALL go straight to the stop chosen. Lines of two stops SHALL go on to the other stop.

#### Scenario: Out to the frame ring
- **WHEN** the Commander takes Frame 3's starboard gallery tram at its concourse and chooses the end lounge
- **THEN** the tram passes the station collar and stops at the end lounge

#### Scenario: Staying
- **WHEN** the Commander asks the keel line where to and chooses to stay
- **THEN** the menu closes and no ride starts
