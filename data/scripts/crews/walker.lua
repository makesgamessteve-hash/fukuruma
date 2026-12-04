-- crews spec: the Walker's co-pilot, written by hand (design §2).
return {
  { role = "Co-pilot", dept = "flight", name = "Tamsin Okoro", line = "A former mountain guide; dry, calm, counts steps",
    greet = "Commander. Eleven thousand four hundred steps today. The Walker's, not mine.", report = "Footing's good. %s.",
    small = { "Mountains taught me one thing: the summit is optional, the way down isn't.", "I count the Walker's steps. Keeps my mind off the drop.", "Dry weather. Good for the joints. The Walker's and mine." },
    thread = { "I guided climbs before this. Lost a client once, on a ridge like the ones down there.", "Walked us past a ledge today that looked like that one. My hands shook. Yours didn't.", "I think I'm done carrying that ridge, Commander. Thank you for the steady walking." },
    bonus = { grade = 1.1 }, text = "the Walker takes slopes 10 % steeper", close = { ask = "I could lead every walk, or teach the others to walk like you do.", keep = "Lead the walks.", other = "Teach the others.", give = { bonus = { wear = 0.85 } }, says = "the Walker's wear 15 % slower" },
    look = { sex = "f", age = 40, ancestry = { african = 0.6, caucasian = 0.4 }, hair = "crop" } },
}
