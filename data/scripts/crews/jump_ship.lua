-- crews spec: the Jump Ship's twelve officers, written by hand (design §2). Each has a role and department, a name, a
-- line about them, a bonus ({factor key = value}: see bonus.lua) with its words, and what they look like (the rest of
-- their look comes from their seed).
return {
  { role = "First officer", dept = "command", name = "Marguerite Ashby-Kato", line = "Knew the sibling; does not say so at first",
    bonus = { pay = 1.05 }, text = "contract pay 5 % higher", look = { sex = "f", age = 52, ancestry = { caucasian = 0.5, asian = 0.5 }, hair = "bun" } },
  { role = "Helm", dept = "flight", name = "Rafael Inoue", line = "Never lets go of the stick",
    bonus = { catch = 1.1 }, text = "a Drop Ship catches the Jump Ship 10 % faster", look = { sex = "m", age = 31, ancestry = { asian = 0.6, caucasian = 0.4 }, hair = "short", headset = true, beard = false } },
  { role = "Astrogator", dept = "science", name = "Oyelaran Dube", line = "Names stars after people he misses",
    bonus = { jump_range = 1.1 }, text = "the jump range 10 % longer", look = { sex = "m", age = 47, ancestry = { african = 1 }, hair = "crop", beard = true } },
  { role = "Jump-drive engineer", dept = "eng", name = "Kasimir Lund", line = "Afraid of the drive, loves it anyway",
    bonus = { jump_range = 1.05 }, text = "the jump range 5 % longer", look = { sex = "m", age = 38, ancestry = { caucasian = 1 }, hair = "short", beard = false } },
  { role = "Sensors", dept = "science", name = "Elif Demir", line = "Sees patterns in the Makers' marks",
    bonus = { sensor_range = 1.15 }, text = "the Jump Ship's sensor range 15 % longer", look = { sex = "f", age = 29, ancestry = { caucasian = 0.85, asian = 0.15 }, hair = "bob" } },
  { role = "Comms", dept = "ops", name = "Joaquín Reyes", line = "Harbour's gossip, in both directions",
    bonus = { reputation = 1.1 }, text = "reputation gains 10 % larger", look = { sex = "m", age = 35, ancestry = { caucasian = 0.7, african = 0.15, asian = 0.15 }, hair = "short", headset = true, beard = true } },
  { role = "Operations", dept = "ops", name = "Hanne Bakke", line = "Made the keel line run on time",
    bonus = { rides = 1.2 }, text = "the keel line and the lifts 20 % faster", look = { sex = "f", age = 41, ancestry = { caucasian = 1 }, hair = "bun", hair_color = { 0.45, 0.18, 0.08 } } },
  { role = "Chief engineer", dept = "eng", name = "Ngozi Adeyemi", line = "Knows every frame by its creak",
    bonus = { wear = 0.75 }, text = "the Jump Ship's wear 25 % slower", look = { sex = "f", age = 44, ancestry = { african = 0.9, caucasian = 0.1 }, hair = "crop" } },
  { role = "Rack master", dept = "ops", name = "Viktor Halloran", line = "Keeps the twenty stations like a stable",
    bonus = { station_stores = 1.5 }, text = "a deployed station starts with half again as many meals", look = { sex = "m", age = 61, ancestry = { caucasian = 1 }, hair = "bald", beard = true } },
  { role = "Flight control", dept = "flight", name = "Aiyana Torres", line = "Was a Drop Ship pilot; misses it",
    bonus = { drop_autopilot = 1.1 }, text = "the Drop Ship's autopilot 10 % faster", look = { sex = "f", age = 33, ancestry = { asian = 0.6, caucasian = 0.4 }, hair = "short", headset = true } },
  { role = "Medical officer", dept = "med", name = "Dr Paulo Santangelo", line = "Collects patients' stories",
    bonus = { mend = 1.5 }, text = "the suit mends 50 % faster aboard", look = { sex = "m", age = 55, ancestry = { caucasian = 1 }, hair = "crop", glasses = true, beard = false } },
  { role = "Quartermaster", dept = "ops", name = "Freya Lindqvist", line = "Haggles for fun",
    bonus = { stores = 1.25, prices = 0.95 }, text = "galley stores 25 % longer; prices 5 % lower", look = { sex = "f", age = 58, ancestry = { caucasian = 1 }, hair = "bob", glasses = true } },
}
