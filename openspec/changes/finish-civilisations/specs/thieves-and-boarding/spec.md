## ADDED Requirements

### Requirement: Boarders search every open room
A boarding party SHALL walk the main deck room by room, searching every room whose door is open, before the cargo deck.
A shut room SHALL be passed by.

#### Scenario: A shut room
- **WHEN** boarders pass a room whose door is shut
- **THEN** they do not search it, and go on to the next
