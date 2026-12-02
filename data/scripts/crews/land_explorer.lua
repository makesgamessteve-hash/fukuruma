-- crews spec: the Land Explorer's three officers, written by hand (design §2).
return {
  { role = "Driver", dept = "flight", name = "Ilya Brandt", line = "Talks to the engine; hates roads",
    greet = "Commander. She's purring today. Listen to her.", report = "The engine says: %s. I agree with her.",
    small = { "Roads are an insult to a good machine.", "I talk to the engine. She talks back. You get used to it.", "Give me mud over tarmac any day." },
    thread = { "My father drove the first Land Explorer prototype. It never left the test track.", "Found his name scratched inside the old drive housing. He signed his work.", "I've scratched mine beside it, Commander. Two Brandts, finally off the road." },
    bonus = { speed = 1.1 }, text = "the Land Explorer 10 % faster", look = { sex = "m", age = 44, ancestry = { caucasian = 1 }, hair = "short", beard = true } },
  { role = "Navigator", dept = "science", name = "Sun-mi Hale", line = "Maps everything twice",
    greet = "Commander. I've mapped this valley twice. Want the third copy?", report = "Map's current: %s.",
    small = { "A map drawn once is a guess. Twice is a map.", "I name every hill I draw. Don't check my names.", "The ground moves, slowly. My maps keep up." },
    thread = { "My first map was of my grandmother's garden. Every stone. She kept it until she died.", "I found that map in my bag this morning. I don't remember packing it.", "I've added her garden to the chart, Commander, in the corner. Every map needs somewhere home." },
    bonus = { contacts = 1.5 }, text = "its sensor contacts last 50 % longer", look = { sex = "f", age = 28, ancestry = { asian = 0.9, caucasian = 0.1 }, hair = "bob" } },
  { role = "Engineer", dept = "eng", name = "Dario Quell", line = "Fixes what is not broken yet",
    greet = "Commander. Nothing's broken. Yet. I'm on it.", report = "Preventive work's paying off: %s.",
    small = { "I fix things before they break. People think I'm wasting time. Then things don't break.", "Every rattle is a letter from the future.", "Spare bolts in every pocket. Check if you don't believe me." },
    thread = { "I failed my engineering exam twice. They said I fixed the wrong things.", "Wrote to the examiners about our wear numbers. They wrote back.", "They're using our logs in the course now, Commander. Fixing the wrong things, apparently, is a method." },
    bonus = { wear = 0.75 }, text = "its wear 25 % slower", look = { sex = "m", age = 52, ancestry = { caucasian = 1 }, hair = "crop", glasses = true } },
}
