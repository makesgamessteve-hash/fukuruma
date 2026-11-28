## ADDED Requirements

### Requirement: Decks joined by lifts
Dolls of about 1.4 km and more SHALL have decks below the main deck, more the bigger the doll. Each deck's rooms SHALL
follow a theme, the same in every game for that kind of doll. A lift lobby SHALL join each deck to the ones above and
below it.

#### Scenario: Down a deck
- **WHEN** the Commander uses the lift down on the Continental Explorer's main deck
- **THEN** the Commander stands on deck 2 beside its lift, and that deck's rooms stream in around the Commander

### Requirement: Changes kept per deck
A door's state SHALL be kept for its deck. Only changed doors SHALL be stored.

#### Scenario: A door on a lower deck
- **WHEN** the Commander shuts a door on deck 2
- **THEN** it stays shut on deck 2, and the door of the same name on the main deck stays open
