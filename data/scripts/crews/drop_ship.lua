-- crews spec: the Drop Ship's four officers, written by hand (design §2).
return {
  { role = "Pilot", dept = "flight", name = "Noor Vasquez-Lind", line = "The best landing you never felt",
    bonus = { autopilot = 1.1 }, text = "its autopilot 10 % faster", look = { sex = "f", age = 39, ancestry = { caucasian = 0.7, asian = 0.3 }, hair = "short", headset = true } },
  { role = "Co-pilot", dept = "flight", name = "Felix Ambe", line = "Reads the weather like a book",
    bonus = { hazard_reach = 1.5 }, text = "hazards ahead seen 50 % farther off", look = { sex = "m", age = 33, ancestry = { african = 1 }, hair = "crop", headset = true } },
  { role = "Loadmaster", dept = "ops", name = "Greta Solberg", line = "Everything strapped down twice",
    bonus = { stores = 1.25 }, text = "its galley stores last 25 % longer", look = { sex = "f", age = 46, ancestry = { caucasian = 1 }, hair = "bun" } },
  { role = "Flight engineer", dept = "eng", name = "Kofi Mensah-Hart", line = "Sings to the reactor",
    bonus = { wear = 0.75 }, text = "its wear 25 % slower", look = { sex = "m", age = 41, ancestry = { african = 0.8, caucasian = 0.2 }, hair = "short", beard = true } },
}
