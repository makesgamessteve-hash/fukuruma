## REMOVED Requirements

### Requirement: A currency per people
**Reason**: The design review found the exchange a fee with no decision behind it; the owner cut it.
**Migration**: Markets price in credits (requirement "Markets in credits"); a save's money in a people's currency is
turned into credits at its old rate.

## ADDED Requirements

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
