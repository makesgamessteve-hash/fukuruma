# Proposal

## Why

M18: the story's main thread (CONCEPT 3.2). The Commander looks for their sibling down the chain the sibling left
behind, and each find tells a little more.

## What Changes

- **The Search** (`story/search.lua`), a story thread that runs only in story games:
  1. after the first contract is handed in, a message: coordinates and the sibling's code;
  2. their Jump Ship, on arriving in that star's system;
  3. their Space Station, at a station's controls there;
  4. their Continental Explorer, down at the ground there;
  5. their Land Explorer, in a Land Explorer or lower there;
  6. their Walker, standing on a world there, on the sensors; found on foot;
  7. their Exosuit, empty, kneeling beside it.
  Each find is in another star within the drive's reach of the last, opens a log in the log reader, and goes into the
  journal's second line. The last log points home to Harbour (M19).
- **Six logs**, in text, signed by Mira or Castor. Spoken versions (ElevenLabs, two voices) wait for the owner to read
  the texts first.
- The sibling's Walker (weathered, its lights out) and their suit are drawn where they stand.

## Capabilities

### New Capabilities
- `the-search`: the sibling's chain, found doll by doll.

## Impact

- New: `story/search.lua`, `tests/lua/search_test.lua`, `tests/game/search.lua`.
- Changed: `story.lua`, `main.lua` (the journal's second line, drawing), strings.
- The story's state gains the thread's progress: the recorded state hashes change on purpose; 1.0 saves still load.
- Not yet: the voices; the finds of the first four dolls are not drawn (they are found by sensors and reached by doll).
