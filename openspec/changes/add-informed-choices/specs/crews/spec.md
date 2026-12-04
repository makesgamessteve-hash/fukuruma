## ADDED Requirements

### Requirement: Threads move on by deeds
Each officer's thread SHALL have three steps, each ready once the Commander's deeds reach its count. Each contract
done, each new tier reached by a jump, each stolen doll recovered, each marvel found and each raid turned away SHALL be
one deed.

#### Scenario: A deed
- **WHEN** a stolen doll is recovered
- **THEN** the officers' threads are a deed nearer their next step

### Requirement: Threads end in a choice
The last step of a thread SHALL ask the Commander to choose between two distinct outcomes: the officer's own bonus
raised by half, or another payoff written for that officer (for a generated officer, for their archetype): a second
bonus, credits once, free repairs at the yard once, or a yard discount. The choice SHALL be kept and shown on the
crews' page.

#### Scenario: The closing choice
- **WHEN** the Commander hears an officer's third step and chooses the second outcome
- **THEN** the officer's other payoff applies, their own bonus stays as it was, and the page shows the choice
