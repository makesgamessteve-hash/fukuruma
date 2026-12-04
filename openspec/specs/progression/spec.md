# progression Specification

## Purpose

How the Commander grows: samples, research and upgrades, markets, crafting, outposts and the codex.

## Requirements

### Requirement: Samples and research
The Commander SHALL be able to take samples on foot and put them into research projects. Done projects SHALL upgrade
the dolls, including their sensor suites, and the suit. The drive's range SHALL NOT be researched: it is bought at the
Harbour yard.

#### Scenario: Bio-sensors
- **WHEN** a grazer's sample is researched into bio-sensors
- **THEN** the Exosuit sees a predator 160 m away that it could not see before

### Requirement: Markets
Each friendly settlement SHALL be a market whose prices come from the seed, rise as it is bought from, fall as it is
sold to, and fall with good reputation.

#### Scenario: Buy low, sell high
- **WHEN** the Commander buys a good where it is cheap and sells it where it is dear
- **THEN** the credits grow by the difference

### Requirement: Crafting and outposts
The workshop SHALL craft items from recipes. An outpost kit SHALL build an outpost that takes modules and stays as
built on its world.

#### Scenario: Leaving and coming back
- **WHEN** the Commander builds an outpost with a power module, jumps to another system and back
- **THEN** the outpost is where it was, with its module

### Requirement: The codex
The codex SHALL list what is known, and the Commander SHALL be able to name the species found. Names SHALL be kept
for every Commander after.

#### Scenario: Naming a species
- **WHEN** the Commander names a species found
- **THEN** the codex keeps its name

### Requirement: The Harbour yard
Harbour's concourse SHALL have a yard desk whose menu sells, for credits: the repair of each damaged doll of the chain
(its size's price times its damage), the drive's next range step (three steps: ×1.5 for 600, ×1.4 for 2 000, ×1.3 for
5 000), and the next contract licence. Each SHALL be bought only with enough credits. A save whose drive steps were
researched SHALL keep them.

#### Scenario: A drive step
- **WHEN** the Commander with 10 000 credits buys the first drive step at the yard
- **THEN** 600 credits are spent and the jump reaches half as far again

#### Scenario: A repair
- **WHEN** the Commander repairs a Walker 60 % damaged
- **THEN** 120 credits are spent and the Walker is whole

### Requirement: Credits keep a use
The yard's prices SHALL be set so that a careful player, taking the farthest tier they may, has something left to buy
at contract 15, gets the first licence within three contracts and reaches tier 4 within twenty.

#### Scenario: The model
- **WHEN** the balance test plays twenty contracts with the game's prices and pay
- **THEN** those three things hold
