## MODIFIED Requirements

### Requirement: The journal
A story game SHALL show one line saying what to do next for the contract held, or the way to Harbour to take one.

#### Scenario: Leaving Harbour
- **WHEN** the Commander has taken a contract and stands in Harbour
- **THEN** the journal says to take the tram to the Jump Ship

#### Scenario: No contract yet
- **WHEN** the Commander holds no contract and is away from Harbour
- **THEN** the journal gives the next step up the chain to Harbour
