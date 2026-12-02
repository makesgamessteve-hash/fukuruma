-- crews spec, writing: the twelve archetypes of generated officers (stations deployed later). Each has a greeting, three
-- report phrasings (%s: the numbers), small talk, and a three-step thread; {name}, {world} and {doll} are filled in
-- with the officer's name, the world below and their doll's name.
return {
  veteran = {
    greet = "Commander. Seen a lot of {doll}s in my time. This one'll do.",
    report = { "Steady as she goes. %s.", "Nothing I haven't seen before. %s.", "All in hand. %s." },
    small = { "First posting I ever had, the coffee was worse. Hard to believe, I know.", "You learn to sleep through anything. Except silence.", "The young ones rush. The old ones last." },
    thread = { "I served under three Commanders before you. Didn't think I'd want a fourth.", "Found my old service log. {world} was on the list of places we never reached.", "Now we have. Put my name on the survey of {world}, would you? For the old crew." },
  },
  joker = {
    greet = "Commander! Good news: nothing's on fire. Bad news: it's early.",
    report = { "Brace yourself, it's numbers. %s.", "Drumroll, please... %s.", "Grim tidings! Kidding. %s." },
    small = { "Why did the {doll} cross the void? Ask me after my shift.", "I keep a list of everyone who laughed at my jokes. It's short. You could be on it.", "Laughter's cheaper than air, and lasts longer." },
    thread = { "Tell you a secret: I'm only funny because I'm terrified of the dark out there.", "Started a comedy night in the bar. Three people came. One of them was me.", "Twenty came last night, Commander. Twenty! The dark's a bit smaller now." },
  },
  rookie = {
    greet = "C-Commander! Sorry. Hello. I mean, reporting for duty!",
    report = { "I checked twice. %s. I think.", "Here's what I've got: %s.", "Um, by the book: %s." },
    small = { "My mum thinks I work in an office.", "I've memorised the whole manual. Doesn't help as much as you'd think.", "Is it normal to still get lost on the {doll}?" },
    thread = { "I made a mistake on my first watch. Nobody noticed. I still think about it.", "The chief let me run the board alone tonight. Nothing broke.", "I wrote home and told her the truth. She's proud of me, Commander." },
  },
  scholar = {
    greet = "Commander. Did you know the light we're under left its star before our grandparents were born?",
    report = { "The data say: %s.", "Correlated and confirmed: %s.", "To three decimal places, roughly: %s." },
    small = { "I'm writing a paper on the Makers' tool marks. Twelve pages so far. Mostly questions.", "Every world asks a question. {world} hasn't told me which yet.", "Libraries don't travel well. I brought mine anyway." },
    thread = { "There's a pattern in the old records from {world}. Probably nothing.", "It's not nothing. The same marks, the same order, two worlds apart.", "I've sent it to Harbour with your name on it, Commander. They'll argue about it for years. Wonderful." },
  },
  worrier = {
    greet = "Commander. Is everything all right? You'd tell me if it wasn't?",
    report = { "Don't panic, but: %s.", "It could be worse. %s.", "I've checked it four times. %s." },
    small = { "I keep a spare of everything. Even spares.", "Do you ever lie awake counting the hull plates? Just me?", "The {doll} creaks at night. I've named the creaks." },
    thread = { "I had a dream the {doll} came apart over {world}. Silly, I know.", "I asked engineering to walk me through the hull checks. It helped, a bit.", "I slept the whole night, Commander. First time since we left. Thank you for keeping us safe." },
  },
  stoic = {
    greet = "Commander.",
    report = { "%s.", "Report: %s.", "As expected. %s." },
    small = { "Quiet watch.", "The stars don't change much. I find that restful.", "Work is enough." },
    thread = { "I had a brother on a doll like this. He didn't come back.", "I visited his memorial before we left. Said nothing. Felt better.", "I'd like to name a ridge on {world} for him, Commander. Just that." },
  },
  romantic = {
    greet = "Commander! Isn't it beautiful out there tonight?",
    report = { "Lovely news, actually: %s.", "The {doll} sings today. %s.", "My heart says go, the numbers say %s." },
    small = { "Someone left a flower on my console. Grown in the park. I'm investigating.", "Every sunrise over {world} is someone's first.", "I write poems on my breaks. Terrible ones. Want to hear one?" },
    thread = { "There's someone in the mess I can't stop looking at. Don't laugh.", "We had dinner. They laughed at the poem. In a good way, I think.", "We're getting married, Commander! Over {world}, at sunrise. You're invited, obviously." },
  },
  collector = {
    greet = "Commander! Found anything interesting down there? Anything at all?",
    report = { "Catalogued: %s.", "Item one: %s.", "For the collection: %s." },
    small = { "I have a stone from every world we've touched. Small ones. Mostly.", "One person's rubble is another's exhibit.", "Do you think the Makers collected things too?" },
    thread = { "I'm missing a stone from {world}. It's bothering me more than it should.", "Someone brought me one from the landing site. Wrong colour, but it's a start.", "The set's complete, Commander. Every world we've seen, on one shelf. Come and look sometime." },
  },
  tinkerer = {
    greet = "Commander. Mind the wires, I'm improving something.",
    report = { "Running hot but happy: %s.", "After my little adjustment: %s.", "Better than spec: %s." },
    small = { "I rebuilt the coffee machine. It makes tea now. Not on purpose.", "Every bolt on the {doll} has a story. Most of them are mine.", "If it isn't broken, I haven't looked closely enough." },
    thread = { "I found a part on {world} that fits nothing we've got. I can't stop turning it over.", "It's a coupling. Makers' work. It fits the old drive housing, nearly.", "It fits now, Commander. The {doll} runs a hair smoother. Don't tell the chief it was a rock." },
  },
  homesick = {
    greet = "Commander. Any word from Harbour?",
    report = { "Same as yesterday: %s.", "Holding up. %s.", "Nothing new. %s." },
    small = { "My sister has a garden. I miss dirt, of all things.", "I keep a clock on Harbour time. Silly, I know.", "The light on {world} is almost the colour of home." },
    thread = { "It's my daughter's birthday today. Back at Harbour.", "She sent a message. She's drawn the {doll}. Badly. It's perfect.", "I've put the drawing up in the mess, Commander. Feels a bit more like home here now." },
  },
  believer = {
    greet = "Commander. The Makers walked here before us. Can you feel it?",
    report = { "By their grace: %s.", "The work goes on. %s.", "As the marks foretold: %s." },
    small = { "Every pillar is a prayer. I just haven't learnt the words.", "They built the dolls for someone. Maybe for us.", "Faith is just patience with better stories." },
    thread = { "I believe the Makers left a message on {world}. Nobody else does.", "Found a mark at the landing site. Same as the one in the {doll}'s oldest frame.", "You've seen their halls yourself, Commander. Maybe now they'll believe me. Maybe I believe a little less. Both feel fine." },
  },
  rival = {
    greet = "Commander. I'd have taken a different heading, but it's your call.",
    report = { "Could be better. %s.", "Adequate. %s.", "For now: %s." },
    small = { "I applied for your job, you know. They picked you.", "I keep score. Nothing personal.", "We'd get there faster if anyone listened to me." },
    thread = { "I think you got lucky on {world}. Just saying.", "Ran the numbers. You weren't lucky. Annoying.", "Fine, Commander. You're good at this. I'll still tell you when you're wrong." },
  },
}
