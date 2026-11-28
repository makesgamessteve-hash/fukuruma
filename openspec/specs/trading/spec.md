# trading Specification

## Purpose

Markets at native settlements: prices from each world's seed that follow buying and selling, reputation discounts, and exchanging between the factions' currencies.

## Requirements

### Requirement: A currency per people
Each native people SHALL have its own currency, worth a seeded amount of credits, in which its markets trade. Markets
SHALL exchange credits and the local currency, keeping a fee.

#### Scenario: Paying in their money
- **WHEN** the Commander changes credits at a market's exchange and buys there
- **THEN** the goods are paid in the people's currency
