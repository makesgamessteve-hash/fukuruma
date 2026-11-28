## ADDED Requirements

### Requirement: Lamps cast shadows
Point lights SHALL be able to cast shadows. As many lights as the settings allow SHALL get them, taken from the first
ones that ask. This SHALL work within WebGL 2: six 90-degree depth views per light in a depth texture array. A light's
views SHALL draw only the meshes that reach it.

#### Scenario: A table under a lamp
- **WHEN** a lamp that casts shadows hangs over a table in a galley
- **THEN** the floor under the table is darker than the floor around it

### Requirement: Interiors have their own light and surfaces
Indoor materials SHALL take a dim ambient of their own instead of the sky's. Their surfaces SHALL show procedural
patterns by the surface kind in the mesh: floor plates, wall panels, ceiling panels with vents, worn furniture. The
patterns SHALL fade where they would alias.

#### Scenario: Inside a room
- **WHEN** the Commander stands in a room
- **THEN** its walls show panels and seams, lit by the room's lamps, with no blue fill from the sky
