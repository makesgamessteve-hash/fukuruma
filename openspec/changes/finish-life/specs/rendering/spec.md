## ADDED Requirements

### Requirement: Local fog volumes
The renderer SHALL draw a few local fog volumes a frame: soft, coloured spheres that may glow. Toxic zones SHALL show as
low gas, and vents as glowing haze.

#### Scenario: In a toxic zone
- **WHEN** the suit stands in a toxic zone
- **THEN** the land around is seen through yellow-green gas
