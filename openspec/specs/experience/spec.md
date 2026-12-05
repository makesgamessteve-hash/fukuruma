# experience Specification

## Purpose

What a player should feel and be promised at each stage of a contract: how long the first contract takes, how a trip on foot may end, and what credits are for. It also names the bot playthrough checks that hold those promises.

## Requirements

### Requirement: A first contract is short
A tier 1 contract SHALL take at most 25 minutes of game time, from taking it at the board to handing it in.

#### Scenario: A first contract
- **WHEN** a bot takes a tier 1 contract and carries it out
- **THEN** the contract is handed in within 25 minutes of game time of taking it

### Requirement: A trip on foot ends by choice
A trip on foot SHALL end because the player chooses to return (on low power or on a warning), not because the air ran
out or a timeout fell.

#### Scenario: A trip on foot
- **WHEN** a careful bot leaves the doll on foot
- **THEN** it returns because of low power or a warning, not because its air ran out

### Requirement: Credits keep their use
Credits SHALL have a use past the first contracts: by contract 15 a careful player SHALL have spent credits on at least
two kinds of sink (a licence, a step of the drive, a repair).

#### Scenario: Two sinks
- **WHEN** a bot that takes a new contract at every visit has done 15 contracts
- **THEN** it has bought at least two kinds of sink
