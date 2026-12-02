-- crews spec: the first Space Station's eight officers, written by hand (design §2). Later stations get generated
-- officers in these roles (crews.lua), at half the bonus.
return {
  { role = "Station chief", dept = "command", name = "Irena Volk", line = "Strict, fair, misses her garden",
    bonus = { pay = 1.05 }, text = "contract pay 5 % higher", look = { sex = "f", age = 56, ancestry = { caucasian = 1 }, hair = "bun" } },
  { role = "Operations", dept = "ops", name = "Tobias Wren", line = "Runs on tea and lists",
    bonus = { stores = 1.25 }, text = "the station's stores last 25 % longer", look = { sex = "m", age = 43, ancestry = { caucasian = 1 }, hair = "short", glasses = true } },
  { role = "Survey", dept = "science", name = "Mei Lin Achterberg", line = "Wants to name a mountain",
    bonus = { research = 1.2 }, text = "research 20 % faster", look = { sex = "f", age = 34, ancestry = { asian = 0.7, caucasian = 0.3 }, hair = "bob" } },
  { role = "Traffic control", dept = "flight", name = "Saul Ondine", line = "Talks every ship home",
    bonus = { catch = 1.1 }, text = "a Drop Ship catches its station 10 % faster", look = { sex = "m", age = 49, ancestry = { african = 0.6, caucasian = 0.4 }, hair = "crop", headset = true, beard = true } },
  { role = "Comms", dept = "ops", name = "Priya Varghese", line = "Collects rumours",
    bonus = { rivals = 10 }, text = "rival spacefarers start 10 points friendlier", look = { sex = "f", age = 30, ancestry = { asian = 1 }, hair = "short", headset = true } },
  { role = "Engineering", dept = "eng", name = "Bram Coetzee", line = "Builds models of the dolls",
    bonus = { wear = 0.75 }, text = "the station's wear 25 % slower", look = { sex = "m", age = 39, ancestry = { caucasian = 0.8, african = 0.2 }, hair = "short", beard = true } },
  { role = "Medical", dept = "med", name = "Dr Hamid Rostami", line = "Worried about everyone",
    bonus = { clone_rested = 1 }, text = "a clone wakes fed and rested", look = { sex = "m", age = 51, ancestry = { caucasian = 1 }, hair = "crop", glasses = true, beard = true } },
  { role = "Life support", dept = "med", name = "Ines Calloway", line = "Grows the air",
    bonus = { air = 1.1 }, text = "the suit's air lasts 10 % longer", look = { sex = "f", age = 45, ancestry = { caucasian = 0.6, african = 0.4 }, hair = "bun" } },
}
