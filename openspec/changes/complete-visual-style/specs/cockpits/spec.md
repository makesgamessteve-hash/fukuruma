## MODIFIED Requirements

### Requirement: Screens wrap their text
The text on cockpit screens SHALL wrap by words to the screen's width and height. A word longer than a line SHALL break
with a hyphen at the end of the line. Bridges with many screens SHALL have a console wide enough for them.

#### Scenario: A long line
- **WHEN** a screen shows "EXPLORATION WALKER" and it is too narrow for the whole line
- **THEN** the screen shows it on two lines, without cutting a word that fits a line

#### Scenario: A word longer than the screen
- **WHEN** a screen nine letters wide shows "CONTINENTAL"
- **THEN** it shows "CONTINEN-" and "TAL"
