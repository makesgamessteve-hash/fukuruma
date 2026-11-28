## ADDED Requirements

### Requirement: Continental Explorers leave stations in Drop Ships
A Space Station SHALL carry Drop Ships, each holding a Continental Explorer. A station SHALL NOT deploy a Continental
Explorer itself. At the start, the Continental Explorer's parent SHALL be the Drop Ship waiting beside it.

#### Scenario: Deploying from a station
- **WHEN** the Commander at a station's controls deploys
- **THEN** a Drop Ship comes out with a Continental Explorer aboard, and a Continental Explorer cannot be deployed directly
