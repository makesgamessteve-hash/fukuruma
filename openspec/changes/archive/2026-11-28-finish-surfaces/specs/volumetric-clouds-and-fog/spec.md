## ADDED Requirements

### Requirement: Light shafts and fog on the ground
Within the star's shadow distance, the air SHALL scatter the star's light only where geometry does not shadow it, so
shafts of light show in haze and fog. Fog SHALL lie on the ground the eye stands on, not at sea level. Without TAA,
clouds SHALL not be grainy.

#### Scenario: A colonnade at dawn
- **WHEN** a low star shines through a colonnade in fog towards the eye
- **THEN** shafts of light and shadow lanes run through the fog
