-- crews spec: the Land Explorer's three officers, written by hand (design §2).
return {
  { role = "Driver", dept = "flight", name = "Ilya Brandt", line = "Talks to the engine; hates roads",
    bonus = { speed = 1.1 }, text = "the Land Explorer 10 % faster", look = { sex = "m", age = 44, ancestry = { caucasian = 1 }, hair = "short", beard = true } },
  { role = "Navigator", dept = "science", name = "Sun-mi Hale", line = "Maps everything twice",
    bonus = { contacts = 1.5 }, text = "its sensor contacts last 50 % longer", look = { sex = "f", age = 28, ancestry = { asian = 0.9, caucasian = 0.1 }, hair = "bob" } },
  { role = "Engineer", dept = "eng", name = "Dario Quell", line = "Fixes what is not broken yet",
    bonus = { wear = 0.75 }, text = "its wear 25 % slower", look = { sex = "m", age = 52, ancestry = { caucasian = 1 }, hair = "crop", glasses = true } },
}
