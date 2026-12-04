# exosuit-survival Specification

## Purpose

What the worlds do to the Commander: the environment model (air, temperature, toxins, radiation, fire), the Exosuit's systems and doll damage, and what happens on death (Clone mode or Legacy mode with the codex).

## Requirements

### Requirement: The environment model
The game SHALL be able to tell, for any point of a world, its temperature, pressure, breathable air, toxins,
radiation and fire. These SHALL come from the world, from its toxic zones (from its seed) and from hazards nearby.

#### Scenario: A toxic zone
- **WHEN** the suit stands inside one of the world's toxic zones
- **THEN** the environment there has toxins

### Requirement: The suit's systems
The Exosuit SHALL track oxygen, filter, power, integrity and radiation dose. Outside, they SHALL run down with the
environment. Toxins SHALL breach the suit once the filter is saturated. Inside a doll, everything SHALL be restored.

#### Scenario: Without a filter
- **WHEN** the suit stands in a toxic zone with a saturated filter
- **THEN** its integrity falls until the Commander dies

### Requirement: Death modes
Each new game SHALL be in Clone mode or Legacy mode, chosen in the settings.
- In Clone mode, a dead Commander SHALL wake in the Jump Ship's clone bay. The suit is lost, and a spare waits in its
  doll's hold.
- In Legacy mode, the run SHALL end, and the discoveries SHALL be added to a codex kept across runs.

#### Scenario: Clone mode
- **WHEN** the Commander dies in Clone mode
- **THEN** the Commander is on foot in the Jump Ship's clone bay, and the Walker holds a spare suit

#### Scenario: Legacy mode
- **WHEN** the Commander dies in Legacy mode
- **THEN** the run ends, the codex counts one more Commander and what was found, and F starts a new run

### Requirement: Doll damage
Ground that gives way SHALL damage the doll or suit standing on it.

#### Scenario: A sinkhole under the Walker
- **WHEN** the Walker stands on a sinkhole
- **THEN** the sinkhole collapses and the Walker is damaged

### Requirement: Needs, and the rooms that meet them
The Commander's hunger and fatigue SHALL rise over time. A galley SHALL feed the Commander, from the doll's stores and
then from rations. Quarters SHALL let the Commander sleep, and a med bay clear the dose and mend the suit. A starving
or exhausted Commander SHALL not mend aboard, and SHALL slowly wear down outside. The visor SHALL warn as needs near
full.

#### Scenario: A meal and a night
- **WHEN** a hungry and tired Commander uses a galley and then quarters
- **THEN** hunger and fatigue are back to zero, with a feedback bundle each time

### Requirement: Dolls need upkeep
Each doll SHALL have one upkeep meter. Its wear SHALL grow while the doll moves, and while the Commander is aboard a
doll with life support. Above half, the wear SHALL cost top speed; when it is full, the doll SHALL no longer restore
the suit. The engine room SHALL reset the wear. A biotope's crop SHALL ripen, and harvesting it SHALL give rations. The
cockpit screens SHALL show the upkeep. A save's separate air plant wear SHALL be merged into the doll's wear.

#### Scenario: An overhaul
- **WHEN** a worn doll's engine room is used
- **THEN** its wear is zero and it reaches its full speed again

#### Scenario: Worn out
- **WHEN** a doll's wear is full
- **THEN** it no longer restores the suit of the Commander aboard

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
