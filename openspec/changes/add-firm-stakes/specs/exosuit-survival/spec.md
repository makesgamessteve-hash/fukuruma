## MODIFIED Requirements

### Requirement: Sidearm and shield
The suit SHALL have a sidearm and a shield, both drawing on its power. The sidearm SHALL hit the nearest creature in
front of the suit, and three hits SHALL kill it. Each shot SHALL cost 15 % of the suit's power, and its report SHALL
carry 80 m: every hostile there is alerted, and predators there hunt the Commander. The shield SHALL take most harm
while on, and SHALL drop when the power is spent.

#### Scenario: Shooting a stunned predator
- **WHEN** the Commander stuns a predator and shoots it three times
- **THEN** it dies, and the suit's power is lower by nearly half

#### Scenario: The report carries
- **WHEN** the Commander shoots with a predator 60 m away and another 200 m away
- **THEN** the near one is alerted and hunts; the far one does not hear it

#### Scenario: A bite on the shield
- **WHEN** something harms the suit while its shield is on
- **THEN** only part of the harm reaches the suit, with a ripple of light
