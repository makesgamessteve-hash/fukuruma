-- crews spec: the Continental Explorer's six officers, written by hand (design §2).
return {
  { role = "Pilot", dept = "flight", name = "Aurelio Danz", line = "Flies low for the view",
    bonus = { low_speed = 1.1 }, text = "10 % faster below 5 km", look = { sex = "m", age = 36, ancestry = { caucasian = 1 }, hair = "short", headset = true } },
  { role = "Navigator", dept = "science", name = "Hira Qadir", line = "Collects coastlines",
    bonus = { contacts = 1.5 }, text = "its sensor contacts last 50 % longer", look = { sex = "f", age = 32, ancestry = { asian = 0.8, caucasian = 0.2 }, hair = "bun" } },
  { role = "Sensors", dept = "science", name = "Mateus Ferro", line = "Hears things in the static",
    bonus = { sensor_range = 1.15 }, text = "its sensor range 15 % longer", look = { sex = "m", age = 27, ancestry = { caucasian = 0.7, african = 0.3 }, hair = "crop", headset = true } },
  { role = "Comms", dept = "ops", name = "Lena Arkwright", line = "Speaks to everyone, natives included",
    bonus = { reputation = 1.2 }, text = "reputation gains 20 % larger", look = { sex = "f", age = 48, ancestry = { caucasian = 1 }, hair = "bob", headset = true } },
  { role = "Engineer", dept = "eng", name = "Yusuf Kell", line = "Spreadsheets for everything",
    bonus = { wear = 0.75 }, text = "its wear 25 % slower", look = { sex = "m", age = 42, ancestry = { african = 0.5, caucasian = 0.5 }, hair = "short", glasses = true, beard = true } },
  { role = "Medic", dept = "med", name = "Ana Ribeiro", line = "Patches people and plants",
    bonus = { mend = 1.5 }, text = "the suit mends 50 % faster aboard", look = { sex = "f", age = 37, ancestry = { caucasian = 0.6, african = 0.4 }, hair = "crop" } },
}
