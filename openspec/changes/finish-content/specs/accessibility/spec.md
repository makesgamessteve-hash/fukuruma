## ADDED Requirements

### Requirement: The interface's text in string tables
The cockpit screens, the use hints, the visor's warnings and suit lines and the end screen SHALL take their text from
the string tables.

#### Scenario: A translation
- **WHEN** a string table for another language gives "hint.stand"
- **THEN** that text is shown when the Commander can stand up
