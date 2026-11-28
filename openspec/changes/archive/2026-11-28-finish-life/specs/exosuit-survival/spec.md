## ADDED Requirements

### Requirement: Sidearm and shield
The suit SHALL have a sidearm and a shield, both drawing on its power. The sidearm SHALL hit the nearest creature in
front of the suit, and three hits SHALL kill it. The shield SHALL take most harm while on, and SHALL drop when the power
is spent.

#### Scenario: Shooting a stunned predator
- **WHEN** the Commander stuns a predator and shoots it three times
- **THEN** it dies, and the suit's power is lower

#### Scenario: A bite on the shield
- **WHEN** something harms the suit while its shield is on
- **THEN** only part of the harm reaches the suit, with a ripple of light
