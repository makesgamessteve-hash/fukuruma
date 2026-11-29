## MODIFIED Requirements

### Requirement: Graphics menu
The game SHALL open a graphics menu with Escape, the gamepad's Start button or a touch button. The menu
SHALL show the detail level, resolution (Classic 480×270, Sharp 640×360, Fine 960×540), fill the window,
anti-aliasing, dithering, palette mode, ink outlines, cel shading and the Custom options. A change SHALL take effect
within a frame while the scene keeps running behind the menu. Closing the menu SHALL return control to the game.

#### Scenario: Switching the level from the menu
- **WHEN** the player opens the menu, selects the detail level and changes it from High to Low
- **THEN** the next frame is rendered with the Low settings and the scene is still moving

#### Scenario: Game controls pause while the menu is open
- **WHEN** the menu is open and the player presses D
- **THEN** the ship does not turn
