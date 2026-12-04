# The owner's playtest (improvement plan, phase F)

The bots (`tools/bots/run.sh`) check what a script can: how long a first contract takes, why a trip on foot ends, and
where credits go. They cannot say whether the game is a pleasure. This page is for you, the owner.

## The session

Play **three contracts in a row** from a new game, on a real build (the Pages build or a desktop build). Take
whichever contracts the board offers; buy at the yard (the desk at the concourse's front-right stall, F) whenever you
can afford something you want. Keep a stopwatch. After each contract, write the minutes down.

| | Contract 1 | Contract 2 | Contract 3 |
|---|---|---|---|
| Board to the Jump Ship's seat (tram, ramp, lift) | | | |
| Jump and survey (choosing the world and the site) | | | |
| Deploying, boarding and autopilot (the chain of dolls down to the ground) | | | |
| Needs and upkeep (eating, sleeping, the wear meter, sealing) | | | |
| Decisions on foot (scanning, sampling, the way back) | | | |
| The way up and home, handing in | | | |
| **Whole contract** | | | |

Also note, in a line each:
- the contract's tier and risk as the board showed them, and whether the risk felt true afterwards;
- what you bought at the yard, and whether you felt you had something to save for;
- every raid or theft (was the warning in time? was the stolen doll's beacon easy to follow?);
- the landing sites' scan: did it change which site you chose?
- an officer's closing choice, if you met one.

## The question

**Is the six-doll descent still a pleasure on the third contract, or a commute?**

If it is a commute, the follow-up (not planned yet) is a "fast descent" for dolls already explored on that world. Send
the table and your answer; the numbers decide, not the feeling alone.

## What the bots say, for comparison

`tools/bots/run.sh 1 10 4` plays ten games (`tools/bots/summarize.py` tabulates them) and prints three checks per run:

| Check | Limit | Strategies it applies to |
|---|---|---|
| `first_contract` | at most 25 min of game time, from taking the contract to handing it in | all |
| `foot_trips` | no trip on foot ended by the air running out or by a death | `careful`, `contracts` (they manage their needs) |
| `sinks` | credits spent on at least two kinds of sink (two by any contract count is two by contract 15; it fails only after 15 contracts without them) | `contracts` (it shops at the yard) |
