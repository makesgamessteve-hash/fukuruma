## ADDED Requirements

### Requirement: Simulation speed
Each tick due SHALL run `fk.sim.speed` ticks (a whole number from 1 to 64, 1 by default), read again before each tick. A
windowed frame SHALL stop running the extra ticks once it has spent 12 ms on ticks; the ticks real time needs still run.

#### Scenario: Speed
- **WHEN** `fk.sim.speed` is 4 and a scenario advances 10 frames
- **THEN** exactly 40 ticks have run

#### Scenario: Speed changes within a frame
- **WHEN** a tick sets `fk.sim.speed` back to 1
- **THEN** the frame runs no further extra ticks
