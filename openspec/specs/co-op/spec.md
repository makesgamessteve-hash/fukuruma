# co-op Specification

## Purpose

Two players share one game over a relay: the same deterministic simulation on each side, only the players' commands exchanged (lockstep); player 1 is the Commander, others co-pilot other dolls.

## Requirements

### Requirement: Lockstep over a relay
Players SHALL share one game by running the same deterministic simulation and exchanging only their commands through a
relay. A tick SHALL run only once every player's commands for it have arrived, applied in the order of the players'
numbers. Desktop games (TCP) and browser games (WebSocket) SHALL be able to play together through the same relay.

#### Scenario: Waiting for the other player
- **WHEN** a game has joined the relay and the other player is not in yet
- **THEN** the simulation does not advance and the HUD says it is waiting

#### Scenario: A late batch
- **WHEN** the other player's commands for the next tick have not arrived
- **THEN** that tick is held until they do

### Requirement: Co-pilots
Player 1 SHALL be the Commander. Any other player SHALL be able to take the controls of a doll on or over the ground
other than the Commander's, steer it, and see from its cockpit. Commands from co-pilots other than taking and steering
a doll SHALL be dropped.

#### Scenario: Taking a doll
- **WHEN** player 2 presses B
- **THEN** they sit at the controls of another doll and the HUD names it

#### Scenario: A command a co-pilot may not give
- **WHEN** player 2's batch holds a command other than `pilot` or `drive`
- **THEN** it is not applied
