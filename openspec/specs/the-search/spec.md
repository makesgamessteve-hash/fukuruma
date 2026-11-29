# the-search Specification

## Purpose

The story's main thread: the sibling's chain, found doll by doll in other stars, each find with a log signed by the sibling.

## Requirements

### Requirement: The sibling's chain
A story game SHALL lead the Commander down the chain their sibling left behind: after the first contract, a message
names a star; there and at the stars after it, the sibling's Jump Ship, Space Station, Continental Explorer, Land
Explorer, Walker and empty Exosuit are found in that order, each with the doll of its scale.

#### Scenario: Their Jump Ship
- **WHEN** the Commander arrives in the star named by the message
- **THEN** their Jump Ship is found and its log opens, and the journal names the next star

#### Scenario: Their Exosuit
- **WHEN** the Commander walks up to the empty Exosuit beside their Walker
- **THEN** the last log opens and the journal says to go home to Harbour

### Requirement: Logs
Each find SHALL open a log from the sibling, signed with their name, readable until it is closed.

#### Scenario: Signed
- **WHEN** a log of a game looking for Castor opens
- **THEN** it is signed CASTOR
