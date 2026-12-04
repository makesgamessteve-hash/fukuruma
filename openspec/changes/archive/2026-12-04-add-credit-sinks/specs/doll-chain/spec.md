## ADDED Requirements

### Requirement: Doll damage
A doll's damage (0 to 1, from sinkholes and behemoths) SHALL slow it and shorten its sensors' range, both by half its
damage. A damaged doll SHALL still deploy and drive. Its damage SHALL be kept when it is recalled into a hold and
deployed again, until the Harbour yard repairs it.

#### Scenario: A damaged Walker
- **WHEN** a Walker 60 % damaged is recalled and deployed again
- **THEN** it is still 60 % damaged, moving and seeing at 70 %
