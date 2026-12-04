# crafting Specification

## Purpose

What the Commander makes from goods and samples in a workshop: recipes, outpost kits and modules, and the doll modules fitted to the doll they are in.

## Requirements

### Requirement: Doll modules
The workshop's list SHALL fit modules to the doll the Commander is in, made from goods: booster engines, armour
plating, a pantry and air scrubbers, each with its effect on that doll.

#### Scenario: Booster engines
- **WHEN** booster engines are fitted to the Walker
- **THEN** the Walker's top speed is a quarter higher

### Requirement: One workshop list
The workshop SHALL offer one list of everything made from goods and samples. Each entry SHALL say where it goes: the
suit's items, the doll the Commander is in, or the outpost at hand. Aboard a doll it SHALL offer the suit's items and
that doll's modules; at an outpost, the suit's items and the outpost's modules. Fitted and built entries SHALL drop
out of the list. Mods SHALL add entries to the same list.

#### Scenario: Aboard and at an outpost
- **WHEN** the Commander opens the workshop at the Walker's controls, and then on foot at an outpost
- **THEN** the first list holds the suit's items and the Walker's modules, the second the suit's items and the
  outpost's modules
