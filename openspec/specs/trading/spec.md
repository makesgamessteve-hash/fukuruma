# trading Specification

## Purpose

Markets at native settlements: prices from each world's seed that follow buying and selling, reputation discounts, and exchanging between the factions' currencies.

## Requirements

### Requirement: Markets in credits
A native market SHALL buy and sell in credits. Each good's price SHALL come from the world's seed, SHALL rise as the
Commander buys and fall as they sell, and SHALL be lower the better the Commander stands with the people. A save
holding a people's own money SHALL be turned into credits at that money's old rate.

#### Scenario: Buying in credits
- **WHEN** the Commander buys a good at a market
- **THEN** its price in credits is taken from their credits

#### Scenario: Standing lowers prices
- **WHEN** the Commander's reputation with the people rises
- **THEN** the market's prices fall

#### Scenario: An old save's money
- **WHEN** a save holding 20 of a people's money worth 1.5 credits each is loaded
- **THEN** the Commander has 30 more credits and no other money
