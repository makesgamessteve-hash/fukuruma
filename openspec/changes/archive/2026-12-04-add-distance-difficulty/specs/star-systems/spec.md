## ADDED Requirements

### Requirement: A star's tier
Every star SHALL have a tier from 1 to 5, from its distance to Harbour's star: under 8 ly tier 1, 8 to 16 tier 2, 16
to 28 tier 3, 28 to 42 tier 4, and 42 or more tier 5. Harbour's star SHALL be tier 1.

#### Scenario: Harbour's own star
- **WHEN** the tier of Harbour's star is asked
- **THEN** it is 1

#### Scenario: A band's edge
- **WHEN** a star lies 16 ly from Harbour's star
- **THEN** its tier is 3
