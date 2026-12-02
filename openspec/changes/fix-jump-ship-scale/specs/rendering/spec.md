## MODIFIED Requirements

### Requirement: Depth slices
Draws SHALL go into one of four depth slices: near (cockpits, hands), local (the default, with the camera's
projection), planetary and celestial, each with its own near and far planes that scripts can set. A nearer slice
SHALL always be in front of a farther one, and lighting,
ambient occlusion, temporal anti-aliasing and particles SHALL use each pixel's own slice. It SHALL work on WebGL 2.

#### Scenario: A cube in front of a hull
- **WHEN** a 1 m cube in the local slice is drawn 3 m from the camera in front of a 144 km hull in the planetary slice
- **THEN** the cube is in front of the hull and both are lit

#### Scenario: Unchanged scenes
- **WHEN** a scene draws only into the local slice
- **THEN** it looks as it did before depth slices

## ADDED Requirements

### Requirement: Depth sub-slices
The engine SHALL divide the local and planetary slices into sub-slices, each with its own near and far planes and its
own part of the depth buffer, and draw each mesh into the sub-slices its bounds reach.

#### Scenario: Close surfaces far away
- **WHEN** two parallel plates 0.5 m apart are drawn 10 km from the camera
- **THEN** the nearer one hides the farther one without flicker

### Requirement: Room meshes keep their precision
Interior meshes SHALL be built around their own centre and drawn with that offset in their matrix, so that rooms
kilometres from their doll's origin keep millimetre precision.

#### Scenario: A room at the Bow
- **WHEN** the Commander stands in a room of the Jump Ship's Bow, 95 km from its centre
- **THEN** its edges and trims hold still as the view moves
