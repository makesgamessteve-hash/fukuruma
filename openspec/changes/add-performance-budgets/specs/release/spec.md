## ADDED Requirements

### Requirement: Performance budgets and the device pass
The heaviest scenes SHALL stay within fixed budgets of draws and triangles per frame, checked on every push. The game
SHALL show its frame time, frame rate, draws and triangles on request, for measuring on devices.

#### Scenario: A heavy scene
- **WHEN** the Commander stands in a Jump Ship corridor on the Ultra level
- **THEN** the frame stays within 400 draws and 600,000 triangles

#### Scenario: Measuring on a device
- **WHEN** the player presses F3
- **THEN** the frame time, frames a second, draws and triangles are shown
