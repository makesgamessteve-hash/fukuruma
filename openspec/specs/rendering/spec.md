# rendering Specification

## Purpose

Renders the game with modern, physically based lighting, shadows and effects at a low internal
resolution and shows it with sharp, integer-scaled pixels: the retro filter over a modern image.

## Requirements

### Requirement: Internal resolution and sharp upscale
The scene SHALL be rendered at an internal resolution (default 480×270, or the window-shaped size when
filling the window) and shown at the largest whole-number scale that fits the window, centred, with black
bars where the shapes differ and nearest-neighbour filtering. When the window is smaller than the internal
image, the image SHALL be scaled down to fit.

#### Scenario: 1080p window
- **WHEN** the window is 1920×1080 and the internal resolution is 480×270
- **THEN** every internal pixel covers exactly 4×4 window pixels and there are no bars

#### Scenario: Phone in landscape
- **WHEN** the window is 2340×1080 and fill is off
- **THEN** the image is shown at 4× (1920×1080), centred between two black bars

### Requirement: Physically based lighting
Scene meshes SHALL be shaded with their base colour, roughness, metalness and emission by a directional
star light, a sky/ground ambient light and up to the configured number of point lights, in high
dynamic range with automatic exposure (adapting over about a second) and a filmic tone curve.

#### Scenario: Metal and rough surfaces
- **WHEN** a smooth metal sphere and a rough plastic sphere stand in the same light
- **THEN** the metal shows a tight, bright highlight tinted by its colour and the plastic a broad, dim one

#### Scenario: Emission glows
- **WHEN** a surface has emission much brighter than its surroundings and bloom is on
- **THEN** it glows into the neighbouring pixels

### Requirement: Star shadows
The star light SHALL cast shadows from all scene meshes onto all scene meshes using 1 to 4 cascades
(0 turns shadows off), with filtered edges. Cascade placement SHALL be snapped to shadow-map texels so
that shadow edges do not shimmer while the camera moves.

#### Scenario: Shadow on the ground
- **WHEN** an object hovers above a ground plane in sunlight
- **THEN** the ground below it is darker in the object's shape

#### Scenario: Small camera movement
- **WHEN** the camera moves by less than one shadow-map texel
- **THEN** the cascade's light matrix does not change

### Requirement: Ambient occlusion
When ambient occlusion is enabled, creases and contact areas SHALL receive less ambient light.

#### Scenario: Box on the ground
- **WHEN** a box stands on the ground with ambient occlusion enabled
- **THEN** the ground right next to the box is darker than open ground farther away

### Requirement: Overlay
Scripts SHALL be able to draw unlit, vertex-coloured 2D meshes on top of the finished image, in
coordinates of the internal image, for UI and touch controls.

#### Scenario: Touch controls on top
- **WHEN** the touch controls are drawn as overlay meshes
- **THEN** they appear unlit, in their own colours, above the scene

### Requirement: Graphics configuration
Scripts SHALL be able to set the internal resolution and the quality parameters at runtime: supersampling
(1 or 2), shadow cascades (0–4) and map size (256–4096), ambient-occlusion samples (0–16), bloom,
point-light limit (0–32), HDR and dithering. Invalid values SHALL be rejected with an error naming the field.

#### Scenario: Switching resolution
- **WHEN** a script configures 640×360
- **THEN** the next frame is rendered at 640×360

#### Scenario: Invalid value
- **WHEN** a script configures 3 for supersampling
- **THEN** a script error names the field `supersample`

### Requirement: LDR fallback
When the device cannot render to floating-point targets, the pipeline SHALL switch HDR off and still
render the lit scene (tone-mapped directly, without bloom and automatic exposure).

#### Scenario: HDR switched off
- **WHEN** HDR is off
- **THEN** the scene is drawn lit, with shadows, and without bloom

### Requirement: Screenshots of the internal image
Screenshots for game tests SHALL capture the finished internal-resolution image, independent of the window size.

#### Scenario: Large window
- **WHEN** a scenario takes a screenshot in a 1280×720 window with a 480×270 internal resolution
- **THEN** the screenshot is 480×270

### Requirement: Fill the window
With "fill" on (the default), the configured height SHALL be a target: the scale is the window height
divided by it, rounded down and at least 1, and the internal image is the window size divided by that
scale. When the window is smaller than the configured size, the configured size SHALL be used.

#### Scenario: Phone in landscape with fill
- **WHEN** the window is 2340×1080, the target height is 270 and fill is on
- **THEN** the internal image is 585×270, shown at 4× with no bars

#### Scenario: Small window
- **WHEN** the window is 480×270 and the configured size is 640×360 with fill on
- **THEN** the internal image is 640×360, scaled down to fit

### Requirement: Temporal anti-aliasing
When temporal anti-aliasing is on, each frame SHALL be rendered with a different sub-pixel offset and
blended with the previous result, reprojected by depth and clamped to the current frame's neighbourhood,
so edges are smooth and stable without ghosting trails behind moving objects. Reprojection that falls
outside the image SHALL use the current frame only.

#### Scenario: Still scene
- **WHEN** the camera and scene do not move for 30 frames with temporal anti-aliasing on
- **THEN** object edges show intermediate shades instead of hard stair steps

### Requirement: Palette mode
When a palette is set, the finished image SHALL use only the palette's colours (up to 64), chosen per
pixel after ordered dithering. Without a palette, colours are not restricted.

#### Scenario: Eight colours
- **WHEN** a palette of 8 colours is set
- **THEN** every pixel of the finished image (outside the overlay) is one of those 8 colours

### Requirement: Material textures
A material's base colour, roughness, metalness and emission SHALL be its factors times its textures
(base colour and emission in sRGB; roughness in green and metalness in blue, as in glTF), and a normal
map SHALL perturb the surface normal by the material's normal scale.

#### Scenario: Normal map
- **WHEN** a smooth sphere has a normal map of recessed panel seams
- **THEN** the seams catch the light as grooves although the geometry is smooth

#### Scenario: Untextured meshes
- **WHEN** a mesh is drawn without textures
- **THEN** it looks as before: its vertex colour and the draw's factors

### Requirement: Skinned meshes
The G-buffer and shadow passes SHALL transform skinned vertices by up to four bone matrices weighted per
vertex; unskinned meshes SHALL be unaffected.

#### Scenario: Shadow of a pose
- **WHEN** a walking Exosuit stands in the star light
- **THEN** its shadow shows the walking pose, not the bind pose

### Requirement: Sharp temporal anti-aliasing
Temporal anti-aliasing SHALL keep the picture about as sharp as without anti-aliasing, also while the camera moves:
the history SHALL be read with a sharp (Catmull-Rom) filter and the displayed image sharpened adaptively, without the
sharpening entering the history.

#### Scenario: Walking with TAA
- **WHEN** the camera follows the walking Exosuit at the High level
- **THEN** the picture's sharpness is within 10% of the same frame without anti-aliasing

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

### Requirement: Star map sky
The renderer SHALL show a cube map where nothing is drawn, scaled by a strength and turned by a rotation, and scripts
SHALL bake the night sky seen from any point of the galaxy into one in the background: the stars within a radius at
their apparent brightness and colour, over the galactic band.

#### Scenario: The sky from home
- **WHEN** the sky from the home star is baked and shown at night
- **THEN** stars of different colours and the galactic band are visible

### Requirement: One-sided surfaces and frame statistics
Draws SHALL be able to keep their normals on back faces (closed surfaces seen from outside), and scripts SHALL read
the number of draws and triangles recorded in the current frame.

#### Scenario: Counting
- **WHEN** a planet is drawn
- **THEN** fk.gfx.stats() gives the draws and triangles it added

### Requirement: Exposure against space
Automatic exposure SHALL meter empty sky as at least dim, so a lit body against black space is exposed for its
surface.

#### Scenario: A planet in space
- **WHEN** a sunlit planet fills a third of an otherwise empty view
- **THEN** its surface is not blown out to white

### Requirement: A floating origin
The renderer SHALL draw positions relative to a floating origin set each frame, so that geometry far from the draw
axes' origin keeps its precision and the picture is otherwise unchanged.

#### Scenario: The Jump Ship's bridge in high orbit
- **WHEN** the Commander is on the Jump Ship's bridge 30,000 km above the range
- **THEN** the bridge is drawn whole, matching the reference image

### Requirement: Indoor surfaces
A draw MAY be marked `indoor`. Indoor surfaces SHALL receive no starlight. They SHALL still receive point lights,
the ambient fill and their own emission.

#### Scenario: A room inside a doll
- **WHEN** the rooms inside a doll on a sunlit planet are drawn indoor
- **THEN** no sunlight leaks onto them through gaps or shadow seams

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

### Requirement: No world air indoors
The world's atmosphere and fog SHALL NOT be drawn over indoor surfaces. Hangar floodlights SHALL light the dolls they
hold, kilometres away.

#### Scenario: Looking down a hangar
- **WHEN** the Commander looks down the Jump Ship's station hangar
- **THEN** the docked station is seen, lit, and not hidden by the planet's haze

### Requirement: Local fog volumes
The renderer SHALL draw a few local fog volumes a frame: soft, coloured spheres that may glow. Toxic zones SHALL show as
low gas, and vents as glowing haze.

#### Scenario: In a toxic zone
- **WHEN** the suit stands in a toxic zone
- **THEN** the land around is seen through yellow-green gas

### Requirement: A mood per world class
Each world class SHALL have its own colour grade and motes in the air around the Commander on foot.

#### Scenario: On a lava world
- **WHEN** the Commander walks on a lava world
- **THEN** glowing embers drift up around the suit, under a warm grade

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
