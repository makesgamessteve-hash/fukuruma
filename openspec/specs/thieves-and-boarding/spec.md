# thieves-and-boarding Specification

## Purpose

The villains who come for the dolls: thefts of unattended dolls, tracking and recovery, boarding parties and sealing the sectors.

## Requirements

### Requirement: Thefts
Thieves SHALL take only a doll left unattended on the ground (nobody aboard, the Commander more than 200 m away) and
drive it 2 to 6 km towards their hideout, where it is parked. A theft SHALL take 30 to 60 % of each good and sample in
the stock. While it is stolen, the doll SHALL NOT be boardable, and its beacon SHALL show where it is. Reaching it on
foot SHALL recover it. No doll SHALL be lost for good.

#### Scenario: The Land Explorer stolen and recovered
- **WHEN** a raid reaches the Land Explorer while it stands alone
- **THEN** thieves drive it a few kilometres off and take a share of the stock, its beacon shows it, and the Commander
  recovers it by reaching it

### Requirement: Boarding parties
A boarding party SHALL come only for a doll left unattended. It SHALL walk from the hangar to the cargo deck and loot
it, taking 30 to 60 % of each good and sample, unless the sectors are sealed. If they are sealed, it SHALL wait and
then leave.

#### Scenario: Sealed sectors
- **WHEN** boarders come aboard a doll whose sectors were sealed
- **THEN** the boarders stop at the cargo deck's door and leave without loot

### Requirement: Boarders search every open room
A boarding party SHALL walk the main deck room by room, searching every room whose door is open, before the cargo deck.
A shut room SHALL be passed by.

#### Scenario: A shut room
- **WHEN** boarders pass a room whose door is shut
- **THEN** they do not search it, and go on to the next

### Requirement: Raid warnings
Raids SHALL NOT come on a timer. Each check, a doll left unattended SHALL draw a raid with a chance that grows with the
time it has been left alone and with its star's tier. The raiders SHALL show on the sensors as an approaching contact
about a minute before they reach the doll, with a warning. If the Commander gets back to it, or it is recalled, before
they arrive, they SHALL turn away.

#### Scenario: A warning
- **WHEN** raiders set out for a doll left alone
- **THEN** their contact closes on it for at least 55 s, with a warning, before anything is taken

#### Scenario: Back in time
- **WHEN** the Commander comes within 200 m of the doll before the raiders arrive
- **THEN** they turn away and nothing is taken

### Requirement: Sealing costs
The seal command SHALL toggle a doll's seal. While sealed, its doors SHALL stay shut (the rooms behind them out of use)
and its life support SHALL wear its upkeep three times as fast, whether anyone is aboard or not. Raiders reaching a
sealed doll SHALL board it, never drive it off.

#### Scenario: Sealed before leaving
- **WHEN** the Commander seals the Land Explorer, walks away, and raiders reach it
- **THEN** they board it and do not take it, and its upkeep has risen faster than usual
