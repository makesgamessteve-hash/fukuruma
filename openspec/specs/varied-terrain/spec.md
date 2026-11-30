# varied-terrain Specification

## Purpose

Relief at walking and driving scale on every rocky world (hills, valleys, mountain ranges, canyons, dunes, craters), rock on steep ground, low shores, and the grade the legged dolls can climb.

## Requirements

### Requirement: Local relief
Every rocky world SHALL have relief at walking and driving scale: hills about 3 km across, valleys and ridges about
12 km across (higher in rugged regions), and, in rugged regions only, mountain ranges about 60 km across, measured in
metres so that every world size gets the same scales. The local relief SHALL fade out at the shore, so seas and coasts
keep their shape; comets and moonlets keep their own shapes.

#### Scenario: Hills on land
- **WHEN** heights are sampled within 2 km of points on the land of a terran, desert, ice or airless world
- **THEN** most of them rise and fall by more than 20 m, and some by much more

### Requirement: Recipes control their relief
A planet recipe SHALL be able to change the amounts of local relief or have none, and the descriptor's relief SHALL
bound the highest ground.

#### Scenario: A recipe without local relief
- **WHEN** a recipe sets terrain = false
- **THEN** its ground has only the recipe's own shapes

### Requirement: Rock on steep ground
Ground steeper than about 15 degrees SHALL show rock, near and far, so slopes read as slopes.

#### Scenario: A mountainside seen from afar
- **WHEN** a steep slope lies beyond the reach of the near terrain material
- **THEN** its colour is rock, not the grass of the level ground around it

### Requirement: Shores a few metres high
Beaches SHALL reach a few metres above the sea and wet shores a few tens of metres, so coastal land shows its climate's
colour above them.

#### Scenario: A coastal plain
- **WHEN** land lies 20 m above the sea
- **THEN** it is coloured as land, not as beach

### Requirement: Slopes
A legged doll SHALL not climb a grade steeper than its own; it SHALL stop at the foot of the slope, the ship AI SHALL
say so once with its feedback bundle, and an autopilot SHALL hand back control. It SHALL move away freely. Houses,
towers and ruins SHALL stand on the ground under each of them.

#### Scenario: A wall of rock
- **WHEN** the Commander drives the Walker at a slope twice as steep as it is high
- **THEN** the Walker stops before it, the ship AI says it is too steep, and it backs away when driven back

### Requirement: Shared nodes once per point
A noise graph SHALL evaluate a node used by several others once for each point, with the same results as evaluating it
each time.

#### Scenario: The continents used twice
- **WHEN** a height graph uses its continents node for the height and for the land mask
- **THEN** the continents are computed once for each point, and the heights are unchanged
