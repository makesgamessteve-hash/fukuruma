## ADDED Requirements

### Requirement: Screens wrap their text
The text on cockpit screens SHALL wrap by words to the screen's width and height. Bridges with many screens SHALL have
a console wide enough for them.

#### Scenario: A long line
- **WHEN** a screen shows "EXPLORATION WALKER" and it is too narrow for the whole line
- **THEN** the screen shows it on two lines, without cutting a word that fits a line
