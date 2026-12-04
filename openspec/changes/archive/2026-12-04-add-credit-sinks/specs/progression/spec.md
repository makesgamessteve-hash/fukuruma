## MODIFIED Requirements

### Requirement: Samples and research
The Commander SHALL be able to take samples on foot and put them into research projects. Done projects SHALL upgrade
the dolls, including their sensor suites, and the suit. The drive's range SHALL NOT be researched: it is bought at the
Harbour yard.

#### Scenario: Bio-sensors
- **WHEN** a grazer's sample is researched into bio-sensors
- **THEN** the Exosuit sees a predator 160 m away that it could not see before

## ADDED Requirements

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
