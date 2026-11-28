## ADDED Requirements

### Requirement: Harbour, the eighth doll
The chain SHALL have Harbour above the Jump Ship: a doll in orbit of the home world that holds the Jump Ship docked,
cannot be steered, and is walked like the others.

#### Scenario: The berth
- **WHEN** a story game starts
- **THEN** Harbour holds one Jump Ship and no other doll is out

### Requirement: A doll docked whole
A doll docked at Harbour SHALL be kept as it is and put back as the same doll when it is launched again.

#### Scenario: The same ship
- **WHEN** the Jump Ship is docked and launched again
- **THEN** it has the same ID, hold and modules as before
