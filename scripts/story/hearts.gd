extends Node
## Gifts, heart talks and romance. Pure data and state; talks.gd puts it into conversations.
##
## Friendship itself lives in Town (0-10 hearts, filled by warmth). Six of the men can become more:
## at 8 hearts they say what they feel, a Moon Ribbon makes it a courtship, dates bring hearts 9
## and 10, and a Lantern Promise makes it a marriage. Saying no, or parting, costs nothing but that.

signal changed

const LOVED := 3
const LIKED := 2
const FINE := 1

const RIBBON := "moon_ribbon"
const PROMISE := "promise_lantern"
const CANDIDATES := ["marlow", "fennick", "orin", "rowan", "vesper", "garrick"]
const COURTING_CAP := 8      # hearts a candidate stops at until courted
const DATE_UNTIL := 21.0     # too late to set out after this

## What each person thinks of a gift. Anything not listed is fine. Then what they say to a loved,
## a liked, a fine and an unwanted one.
const TASTES := {
	"pim": {"loved": ["sweet_elixir", "honey"], "liked": ["faerie_cordial", "sugar_crystal", "glass_jar", "blossom"], "unwanted": ["bog_peat", "ember_coal"],
		"say": ["Oh! Oh, this is going straight into tomorrow's buns. The first one's yours.", "For the cafe? You think of everything.", "How kind! I'll find a shelf for it.", "It's... very earthy. I'll keep it away from the flour."]},
	"odile": {"loved": ["moon_silk", "moon_dye"], "liked": ["cloud_cloth", "cloud_thread", "moon_potion", "blossom"], "unwanted": ["stone", "bog_peat"],
		"say": ["Look at the way it takes the light. I'm cancelling my afternoon.", "Good hand, even weave. You have an eye, you know.", "Thank you. I'll think of something to do with it.", "Darling. It would ruin a hem."]},
	"marlow": {"loved": ["dew_jar", "star_ore", "moon_pearl"], "liked": ["sugar_crystal", "sea_salt", "glass_jar", "honey"], "unwanted": ["bog_peat", "petal_residue"],
		"say": ["I could sell this for a small boat. I'm not going to. That should tell you something.", "Now that's quality. For me? Not for the stall?", "Much obliged! Everything has a buyer somewhere.", "Ah. I'll, uh, put it at the very back."]},
	"vesper": {"loved": ["timber_frame", "starmetal_ingot"], "liked": ["moon_potion", "plank", "clay_brick", "glowing_lantern"], "unwanted": ["petal_residue"],
		"say": ["Honest work, honestly finished. I'll hang it in the hall where everyone can see.", "The guild could use this. So could I.", "Noted, with thanks.", "I'll file it under 'miscellaneous'."]},
	"wren": {"loved": ["wind_charm", "blossom", "moon_pearl"], "liked": ["sweet_elixir", "moon_dye", "cloud_cloth"], "unwanted": ["stone", "ember_coal"],
		"say": ["It's a hat! It isn't yet, but it's a hat!", "Ooh, that'll trim beautifully.", "Thank you! I'll try it on something.", "I tried balancing it. It fell on my foot."]},
	"juniper": {"loved": ["moonbloom", "elder_sap"], "liked": ["moonpetal", "spring_water", "bog_peat", "honey", "glowcap"], "unwanted": ["ember_coal", "sea_salt"],
		"say": ["Oh, hello, you. Not you. Well, you too.", "The beds will be so pleased. I'm pleased as well.", "That's sweet of you.", "I'll keep it far, far from the seedlings."]},
	"isolde": {"loved": ["glowing_lantern", "moon_dew", "petal_tea"], "liked": ["moon_pearl", "moon_potion", "moonpetal", "dew_tonic"], "unwanted": ["bog_peat"],
		"say": ["Someone gave me one just like it, long ago. Forgive me, dear. My eyes.", "How thoughtful. I shall have it on my desk.", "Thank you, dear.", "How... rustic."]},
	"barnaby": {"loved": ["faerie_cordial", "honey"], "liked": ["sweet_elixir", "sea_salt", "wood", "glowing_lantern"], "unwanted": ["petal_residue"],
		"say": ["That goes behind the bar, on the good shelf, with your name on it.", "Just what the Crescent was short of!", "Kind of you. Soup's on me.", "I'll sweep round it."]},
	"sorrel": {"loved": ["glowcap_salve", "moonbloom"], "liked": ["glowcap", "elder_sap", "dew_tonic", "spring_water"], "unwanted": ["sugar_crystal"],
		"say": ["Potent. Fresh. Handled with respect. I approve of you entirely.", "Useful. I like useful.", "Hm. Thank you.", "Teeth. Think of your teeth."]},
	"fennick": {"loved": ["starmetal_ingot", "glass_lens"], "liked": ["quartz", "ember_coal", "aether_mote", "timber_frame"], "unwanted": ["blossom"],
		"say": ["Do you know what this can DO? No? Me neither! Isn't it wonderful?", "Spare parts! The best kind of present.", "Thanks! I'll take it apart later.", "Ah- ah- ACHOO. Pretty, though."]},
	"thessaly": {"loved": ["glowing_lantern", "moon_dye"], "liked": ["glass_lens", "moonpetal", "wind_charm"], "unwanted": ["honey", "spring_water"],
		"say": ["Now I can read until the birds complain. Thank you.", "That will be very useful between chapters.", "Thank you. I'll catalogue it.", "Not near the books. Please. Slowly. Back away."]},
	"orin": {"loved": ["star_ore", "glass_lens"], "liked": ["aether_mote", "astral_elixir", "starlight_tonic", "glowing_lantern"], "unwanted": ["ember_coal"],
		"say": ["You're holding a piece of the sky as if it were a turnip. Give it here. Gently.", "Oh, that's kind. That's very kind, at this hour.", "Thank you. Is it morning?", "The smoke gets on the lens. I'm sorry. It really does."]},
	"nettie": {"loved": ["petal_residue", "aether_foam"], "liked": ["sugar_crystal", "glass_jar", "clay", "sunstone"], "unwanted": ["plank"],
		"say": ["What IS it? Don't tell me. Don't you dare tell me.", "Lovely! It's going in the window.", "One more for the pile! I love the pile.", "It's so... ordinary."]},
	"zahra": {"loved": ["wind_charm", "sunstone"], "liked": ["sea_salt", "starlight_tonic", "moon_dye", "ember_coal"], "unwanted": ["stone"],
		"say": ["This one doesn't go on the counter. This one rides up front with me.", "You have a trader's eye and a terrible sense of profit.", "I'll find it a good road.", "We carry everything we own, friend. Everything."]},
	"kito": {"loved": ["moon_dye", "bamboo"], "liked": ["moon_potion", "plank", "frost_crystal"], "unwanted": ["spring_water"],
		"say": ["I know exactly which mountain this colour is.", "Handy. Mapmakers live on handy.", "Thanks. I'll mark where I got it.", "Not over the maps, not over the maps-"]},
	"lumi": {"loved": ["aether_foam", "sweet_elixir"], "liked": ["honey", "blossom", "bamboo"], "unwanted": ["stone"],
		"say": ["It hums! You can't hear it? It's in the key of Tuesday.", "Biscuit approves. So does Also Biscuit.", "Aw. Thank you!", "It doesn't make any sound at all. I checked."]},
	"moira": {"loved": ["moon_potion", "glowing_lantern"], "liked": ["honey", "glowcap", "moonpetal", "sweet_elixir", "moon_dew"], "unwanted": ["petal_residue"],
		"say": ["You made this? By yourself? ...No, there's nothing in my eye. There's something in both of them.", "Your grandfather used to bring me these. He never knew what they were either.", "Thank you, my love. Come here. There. That's all I wanted.", "I'll keep it. I kept worse things on that island."]},
}

## Heart talks: at this many hearts, what they tell the witch. Everyone else's are in heart_talks.gd.
const TALKS := {
	"odile": {
		2: ["Hold this pin. No, the other hand. There, now you're staff.", "People think I make clothes. I make the version of a person they were too shy to ask for.", "You came in with your sleeves rolled and soot on your nose, and I thought, finally, someone I needn't flatter."],
		5: ["There's a coat in the back. Unfinished. Eleven years unfinished.", "Your grandmother ordered it. Travelling weight, deep pockets. She said, 'line it with something warm, I'll be a long time in the cold'.", "She never came for the fitting. I've kept the pins in. It feels rude to take them out.", "I haven't told anyone that. It must be your terrible posture. It makes a person trust you."],
		8: ["I finished it. Your grandmother's coat. Eleven years, and it only wanted one hem.", "I took the pins out myself. Forty-one of them. I've kept them in a dish.", "I thought it would feel like giving up. It felt like opening a window. It's on the good hanger, for whenever it's wanted.", "You did that, you know. You and your terrible posture. Here. No friend of mine is ever going to be short of good cloth."],
	},
	"marlow": {
		2: ["Go on, guess what I paid for this hat. Lower. Lower. It was a gift, I just like watching people guess.", "Trading's only listening, really. People tell you what they need while they're telling you what they want.", "You don't haggle. It's unsettling. I've started undercharging you out of nerves."],
		5: ["I came to Moonwell for one night. That was six years ago.", "I had a route: three islands, never two nights in one bed. Then I'd no boat, and the next one out was late, and the light went gold, and I thought, one more day.", "I still keep a packed bag under the counter. In case I turn out to be the sort of man who leaves.", "I looked in it yesterday. It's full of your empty potion bottles. I don't know when that happened."],
		8: ["I'm going to do something bad for business and tell you the truth.", "Everything on my stall has a price, because it's easier than saying what a thing is worth to me.", "You're not on the stall. You've never been on the stall. I'd not know what to write on the card.", "They have a thing here, a Moon Ribbon. Silk and moon dye, off a loom. You can't buy one. I've tried to stock them, and everybody just laughs at me."],
	},
	"juniper": {
		2: ["Shh. The left bed is sulking. I moved the glowcaps and nobody asked it.", "I talk to them more than to people. They're slower to interrupt.", "You waited for me to finish humming before you said hello. Nobody does that."],
		5: ["Put your hand here. On the soil. No, flat. Now wait.", "Feel that? It's like a very slow drum. I used to think it was my own heart.", "It got fainter every year. I planted more and more, and I never told anyone why. I thought if I made it pretty enough, it would stay.", "Since you came it's been louder. I don't know what you're doing. Please keep doing it."],
		8: ["I planted something and didn't label it, and now it's come up, and I know what it is.", "It's a moonbloom. They only open beside somebody the garden trusts. It took mine two years to open for me.", "It opened for you in a week. I was a bit jealous. Then I thought, no, it has very good taste.", "Take some home. They travel well, with a friend."],
	},
	"fennick": {
		2: ["Quick! Hold the blue wire! There is no blue wire! It was a test! You did very well!", "Most people stand by the door when I'm working. You came and looked inside it.", "I've put your name on the good stool. It has all of its legs."],
		5: ["I'm going to show you a drawing, and you're going to not laugh.", "It's one of your gran's cauldrons, from the inside. I copied it when I was fourteen. I've been trying to build it ever since.", "Every machine I make shouts. Hers breathed. I thought I was bad at this. I don't think so any more. I think I've been building the wrong half.", "She told me once, 'Listen first, Fennick, then hammer.' I only ever remembered the hammer."],
		8: ["Right. I made a machine to say this for me and it caught fire, so.", "When something works, really works, it goes quiet. You know that moment? All the rattling stops, and you just stand there grinning.", "That's what it's like when you walk in.", "I looked up how it's done properly. It's a Moon Ribbon. Silk, moon dye, a loom. I'd build you a better loom, but I think you'd rather have one that survives."],
	},
	"rowan": {
		2: ["Name, business, and... oh. It's you. You don't have to stop. You always stop. Why do you stop?", "Nobody says good morning to a gate. You say good morning to it and then to me.", "I've logged it. 'Witch. Cheerful. No cargo.'"],
		5: ["I saw her go. Moira. I was the one on the gate that night. I was nineteen.", "I said, 'Bit late for a walk.' She said, 'It is, isn't it?' And I opened it for her. I even held the lantern.", "Everyone asked, after. I said I hadn't noticed anything. I've been a very good captain ever since. I notice everything. I've got eleven years of notes on who comes back through that gate.", "I've never written down that I let her out. You're the first person I've reported it to."],
		8: ["I've put it right. About Moira. I wrote it down, in the log, where it ought to have been. 'I held the lantern.' It has been a great weight off the page.", "There's a thing that I ought to report. I've gone about it like a log entry, because I didn't know how else to start. 'Evening. Clear. The witch came home at ten past nine.' I've got two hundred of those. It's only you. I stopped writing down anybody else.", "I am thirty years old, and I'm in charge of a gate, and I straighten my collar when I hear you on the path.", "Juniper told me that there's a ribbon for it. Moon silk and moon dye, off a loom. I'm not asking. The regulations don't... no. There aren't any regulations. I looked. I'm asking."],
	},
	"vesper": {
		2: ["Sit, if you like. The other chair is for people who are complaining.", "You haven't got a complaint? How restful. Nobody has used that chair for not complaining in years.", "I'm told I'm hard to read. I'm quite easy. I'm nearly always counting something."],
		5: ["I was not the guild's first choice. I was the only one who'd read the rules.", "When Moira left, half the machines stopped, and everyone looked at me, and I hadn't the faintest idea. So I made a list. It got us through that week. I've been making it ever since.", "It's a very long list now. Some nights I add things I've already done, so that I can cross them out.", "You may laugh. I'd rather somebody did."],
		8: ["I've something to show you. It's the list.", "Turn to the back. There. That's everything I was going to fix once there was time. The fountain. The lamps. The road. The drains.", "You've crossed off more of it than I have. I never told you about it. You simply went and did them. And there's a new line at the bottom, and it isn't a repair. It has only your name on it. I couldn't think what to put after it.", "I am told that there's a ribbon. Moon silk and moon dye, off a loom. There's no form for it, and no date by which I should need an answer. I only wanted it to be written down somewhere that I'd be very glad."],
	},
	"garrick": {
		2: ["Mind the edge. ...You minded it. Good. People don't.", "I don't talk much. There's a mountain in there that does. You get out of the way of it.", "You can stay. You don't fidget."],
		5: ["They say I shut the mine because it wasn't safe. It was the safest hole I ever dug.", "Then one night, a long way down, I put my hand on the wall, and it was warm, and it went out, and it came back in.", "I've swung a pick since I was twelve. I sat down on the floor and said sorry. Out loud. To a wall. Then I went up and locked the door and told everybody the roof was bad.", "You're the first one I've told who didn't ask what it was worth."],
		8: ["Went down again. First time in eleven years. Took a lamp and no pick.", "It's stronger. You can hear it from the second gallery now. In, and out. I'm going to open her up. Not for ore. A rail, and some lamps, and folk can come and stand in the dark and listen.", "Stood there and thought, she'd like this. Not 'folk'. You. Been thinking it about most things. The kettle. The snow. A good flat stone.", "I'm no hand at saying it. There's a ribbon people give, Barnaby says. Moon silk, moon dye. If you don't, you don't, and there's still a bucket for you to sit on. But I'd wear it. I'd wear it down the shaft."],
	},
	"orin": {
		2: ["You're up late. Or I am up early. We've met in the middle, how nice.", "That one there, that's the Teapot. Those three are the Unpaid Bill. I named that one.", "It's pleasant to point at something and have someone look where I'm pointing."],
		5: ["I told you a star went out the night Moira left. I didn't tell you which.", "It was the first one I ever found by myself. I was nine. I named it after my mother, because she'd let me stay up.", "People say, 'there are thousands more.' There are. I've counted. It doesn't help at all.", "You didn't say that. You asked what colour it was. It was blue. Thank you for asking."],
		8: ["I've been keeping a second logbook. It isn't very scientific.", "'Clear night. The witch laughed at the Teapot.' 'Cloud. She came anyway.' 'No observations. Did not look up.'", "I have spent my life being fond of things that are very far away. I'm not certain how one does it at this distance.", "Barnaby says there's a ribbon for it. Moon silk and moon dye. If you should ever happen to weave one, I am generally on the roof."],
	},
	"zahra": {
		2: ["Sit. Not as a customer. The fire's free, and so is the bad coffee.", "You ask what's over the next hill and then you actually wait for the answer. That's rarer than star ore.", "Every town has someone we look for when we come round the bend. I hadn't had one here before."],
		5: ["I told you a woman with your eyes rode with us for a season. I didn't tell you what she said when she left.", "'If a young witch ever opens my workshop, be good to her, and don't tell her I asked you to.'", "So I came to be good to you as a favour. I'm telling you now because it stopped being a favour some time ago.", "She walked off toward the mountain in the snow, singing. She was not a sad woman. Remember that, when you find the sad parts."],
		8: ["Thirteen years I've led this caravan, and I've never once looked back at a town. It's bad luck. The snails notice.", "Last time, I looked back until the road turned.", "My people have a word for someone who isn't family, and is. It doesn't translate. Kito says it means 'the one who gets the good cup'.", "So. This is the good cup. Drink up, it's the bad coffee. And take these for the road, even if it's only the road home."],
	},
}

## What they answer to the Moon Ribbon, and to the Lantern Promise.
const ANSWERS := {
	"marlow": {"ribbon": ["I had a whole speech about value. It's gone. It's just gone.", "Yes. No charge. That's a joke. I'm very happy."], "promise": ["I'm going to unpack that bag. The one under the counter. Tonight.", "Yes. Yes, for as long as there are market days."]},
	"fennick": {"ribbon": ["It's gone quiet. Do you hear that? Everything's gone completely quiet.", "Yes! Yes. I'm wearing it on the goggles. Nobody touch the goggles."], "promise": ["No moving parts. It just... stays lit. How does it just stay lit?", "Yes. I'd like to find that out with you. It might take a very long time."]},
	"orin": {"ribbon": ["'Clear night.' I'll write that down. 'Clear night, and then this.'", "Yes. I'd like that very much. Would you mind awfully if I held your hand? It's for warmth. It isn't for warmth."], "promise": ["You've brought me a light that isn't going to go out.", "Yes. Please. Yes."]},
	"rowan": {"ribbon": ["That's... you made this. For me. I'm on duty. I'm going to put it on anyway.", "Yes. Permission granted. That's not what I meant to say. Yes. Just yes."], "promise": ["It goes in a window. So that somebody's in.", "I've checked forty doors every night for eleven years, and I never once thought that one of them would be mine. Yes."]},
	"vesper": {"ribbon": ["It's... one moment. I had a sentence ready, in case. I've had it ready since the spring. I can't find it.", "Yes. That was the sentence. It was a good deal longer, but it did come to yes."], "promise": ["I have signed for everything in this town. The bricks. The lamps. A goat, once. I've never been handed anything that was only for me.", "Yes. You needn't write it down. I'm not going to forget."]},
	"garrick": {"ribbon": ["Small, isn't it? In my hand. ...I'll not break it. I'm careful with things.", "Aye. Yes. Tie it on for me, would you? Mine are shaking. Never do that."], "promise": ["Made a hundred lanterns for other folk's doors. Never needed the one.", "Yes. I'll put the hook up myself. It'll hold. It'll hold when the wall's gone."]},
}

## Things said now and then once courting, and once married.
const SWEET := {
	"marlow": {"courting": ["I told a customer I was taken. They'd only asked about the turnips.", "Saved you the good pears. Don't tell the good customers.", "Every sunset I sell a bit cheaper. Can't be helped."], "married": ["Six years of one more day. Best bargain I ever made.", "I've started a list of things we own. 'We' is on it twice.", "Off to the stall. Kiss for luck? Sales have been excellent since."]},
	"fennick": {"courting": ["I built you something! It's a surprise! It's also mostly put out!", "I hit my thumb thinking about you. Worth it.", "I tried listening first, like you do. The toaster told me everything."], "married": ["I fixed the squeaky board. Then I missed it, so I put it back.", "Good morning! Nothing has exploded and it's nearly eight!", "I drew your gran's cauldron again. I think I got the other half this time."]},
	"orin": {"courting": ["I moved the second stool nearer the telescope. For science.", "I slept at night, by accident. I dreamed you were pointing at things.", "The Unpaid Bill is very clear this week. I've renamed it. I'll tell you later."], "married": ["I looked for something bright, first thing. You were still asleep.", "I've begun a new chart. It only has the one house on it.", "Come up when you're finished. The whole sky's out and I've nobody to show."]},
	"rowan": {"courting": ["All quiet. Except me. I hummed on the wall this morning, and Vesper asked if I was unwell.", "I've changed the round. It goes past your road now. It isn't more efficient. I've checked.", "I told the gate about you. It creaked. I think that it's pleased."], "married": ["I came round the corner last night and the window was lit. I stood there for a bit. I just wanted to look at it.", "You sleep on the side by the door. I ought to be by the door. I've decided that I'll allow it.", "Forty-one doors. I do ours last."]},
	"vesper": {"courting": ["I left the guild at five o'clock. In daylight. Two people asked me if there was a fire.", "I have put you in the diary for Thursday. And for the other days. In pencil, naturally. You may rub any of them out.", "I hummed in a meeting. It has been minuted."], "married": ["I came home, and there was nothing to put right. I walked round twice. Then I sat down.", "You were asleep, so I moved the squeaky chair by carrying it. It's a very heavy chair.", "The list says 'milk', and 'come home'. It's the best one I have ever written."]},
	"garrick": {"courting": ["Put a rail on the steep bit. For you. ...For anybody. For you.", "Came down to town for bread. Got bread up here. Just came down.", "It's cold on that road at night. I'll walk you as far as you like. You say where."], "married": ["Kettle's on. Door's fixed. Come and sit.", "Woke up, and it was breathing. Thought it was the mountain. It was you. Went back to sleep.", "Folk say I've got chatty. Said nine words to Marlow. He counted."]},
}

## Where a courting pair can go, and what is said there.
const DATES := {
	"springs": {"name": "the hot springs", "opening": "Steam on the west side of Frostpeak, and nobody else for miles.",
		"marlow": ["You couldn't sell this. You'd have to sell the walk up, too.", "Funny. I haven't thought about leaving in weeks."],
		"fennick": ["No pipes. No boiler. It's just warm, all by itself, from underneath.", "I'm not going to take it apart. I'm just going to stand here with you."],
		"orin": ["The steam ruins the seeing completely. I can't make out a single star.", "It's odd. I don't seem to mind."],
		"rowan": ["You can't see the gate from here. I've just noticed. I haven't looked for it once.", "It's warm. I keep waiting for somebody to need something. You don't need anything, do you? No. Neither do I."],
		"vesper": ["I ought to say that I've brought no papers. I mention it because I keep reaching for them.", "My glasses have steamed over. I can't see a single thing that needs doing. Would you stay close? I'd like to go on not seeing it."],
		"garrick": ["That's the mountain, that is. That's her breath. Keeps your feet warm and asks nothing.", "Sit this side. Wind's on the other. ...That's better. I make a good wall."]},
	"lighthouse": {"name": "the lighthouse", "opening": "At the edge of the Azure Coast, the lamp was just waking up.",
		"marlow": ["That's the way I came in, that gap there, six years ago. In the rain.", "If I'd known, I'd have rowed faster."],
		"fennick": ["One lamp, one lens, one good idea. I'm so jealous I could cry.", "Every ship out there knows where it is because of that. That's how I feel about you, a bit."],
		"orin": ["It's a star for people who can't wait for dark.", "I should like to be useful like that. To one person, at least."],
		"rowan": ["It does what I do. It stays put, and it leaves a light on, and it hopes.", "I always thought that was the whole job. I didn't know anybody could come and stand next to you while you did it."],
		"vesper": ["It was number nine on the list. 'Lighthouse, lens, cost of.' I never once came out to look at it.", "I know what it cost to the penny. I had no idea that it was beautiful. I should like to go round all of them again, with you."],
		"garrick": ["All that way out there, and all that dark, and one fellow keeps a lamp clean. That's the whole of it. That's a good job.", "I'd do that. For one person. Wouldn't mind the stairs."]},
	"stars": {"name": "the citadel overlook", "opening": "From the citadel overlook, the sky came down almost to the rooftops.",
		"marlow": ["How do you put a price on that? No, I'm asking. How?", "You don't. You just bring somebody."],
		"fennick": ["I used to think they were rivets. I thought someone had bolted the night on.", "I still think that, honestly. It's a lovely job."],
		"orin": ["That blue one's new. I found it on the night you wove the ribbon.", "I haven't named it yet. I was hoping you'd be free this evening."],
		"rowan": ["I can see every door I check. Look, that's Pim's. That's the lab. That one's smoking, but it's always smoking.", "They're all in. Everyone's home. And I'm up here with you. That's forty-one."],
		"vesper": ["I generally count at this point. Lamps, chimneys, tiles. I've just noticed that I haven't begun.", "I was looking at you. I lost my place, and I don't believe that I want it back."],
		"garrick": ["Don't see much of this, down a hole. Forgot how far up it goes.", "Spent my life with a lot of rock over my head. Thought that was what safe felt like. It isn't. This is."]},
	"cablecar": {"name": "the old cable car", "opening": "From the lower station the whole valley lay spread out like a quilt.",
		"marlow": ["See the market from here? That little smudge. My entire empire.", "It looks better with you in front of it."],
		"fennick": ["I'm going to fix this one day. Then we'll ride up, all the way, and I'll only be sick a little.", "Will you come? Say yes. I work better when I've promised someone."],
		"orin": ["I forget the ground is beautiful as well. I so seldom look.", "Point something out to me. Anything. I'd like to look where you're pointing."],
		"rowan": ["There's my wall. It's very small, isn't it? I'd thought that it was the edge of everything.", "Would you show me some of the rest of it? Not all at once. I'd want to be back by... no. I wouldn't want to be back by anything."],
		"vesper": ["From up here it looks as if it runs by itself. The whole town. And do you know, I think that perhaps it does.", "I am surplus to requirements for an entire evening. It's wonderful. Give me your hand, there's a step."],
		"garrick": ["I set those pylons. Me and my dad. He said, 'Build it as if somebody you love is going to ride in it.'", "Didn't know who he meant. I was fourteen. ...I put in extra bolts anyway. Glad I did."]},
}

const VOWS := {
	"marlow": "I've nothing to sell you. I've only this, and it was always yours.",
	"fennick": "I'll listen first. Then hammer. Mostly in that order. Always with you.",
	"orin": "I've looked at everything there is, very carefully. I'd like to go home with you.",
	"rowan": "I'll leave the light on. I'll come home to yours. I've nothing else to report, only that I love you.",
	"vesper": "I've kept a list for the whole of my life. You're the only thing on it that I'd never wish to finish.",
	"garrick": "I'm not much for words. I'll be there. Every day. That's all of them.",
}
## What a spouse has made or found in the morning.
const KEEPSAKES := {"marlow": {"sea_salt": 4}, "fennick": {"glass_lens": 1}, "orin": {"star_ore": 2}, "rowan": {"timber_frame": 2}, "vesper": {"glowing_lantern": 1}, "garrick": {"starmetal_ingot": 1}}

## Every ten days since the ribbon, or since the wedding.
const EVERY := 10
const ANNIVERSARY := {
	"marlow": "Do you know what day it is? It's %d days. I've been keeping a tally on the back of the stall. It's the only sum I've ever liked the look of. Here, and don't you dare pay me.",
	"fennick": "It's been %d days! I built a machine to remind me and then I remembered BEFORE the machine! It's sulking! This is for you!",
	"orin": "%d days, by my reckoning. That's nothing at all, for a star. It's a great deal for me. I kept this back for you.",
	"rowan": "%d days. I've got it written down. I've got it written down in ink, with a line under it. This was to go with the line.",
	"vesper": "%d days. I didn't count them. I happened to know, first thing this morning, before I had my glasses on. This is for you. It has no paperwork whatever.",
	"garrick": "%d days. Scratched them on the door post. Ran out of post. Here. Made it last night.",
}
## When a gift went to one of the others the same day. He minds a little, and makes fun of it.
const JEALOUS := {
	"marlow": "I hear that somebody else had a present today. I'm not jealous. I've simply put up the price of turnips.",
	"fennick": "You gave him a present! That's fine! I'm fine! I've only bent ONE spoon!",
	"orin": "I understand that you gave somebody a gift this morning. I looked at Saturn for a while. Saturn has rings, and it doesn't make a fuss.",
	"rowan": "You were seen handing over a parcel at the... it's none of my business. I logged it. I've crossed it out. It's a very neat crossing-out.",
	"vesper": "I understand that there was a gift this morning, for somebody else. Quite right, too. I have tidied one drawer four times. It's an excellent drawer.",
	"garrick": "Heard you gave a fellow a present. That's kind. ...Hit an anvil for a bit. Anvil's fine.",
}

var stages: Dictionary = {}        # id -> "courting" or "married"
var known: Dictionary = {}         # id -> [items they have been given]
var _gift_day: Dictionary = {}     # id -> last day a gift was given
var _date_day := 0
var _morning_day := 0
var _heard: Dictionary = {}        # "id|hearts" -> true, heart talks already told
var _sweet_count := 0
var since: Dictionary = {}         # id -> the day of the ribbon, then of the wedding
var _marked: Dictionary = {}       # what has been said once: "id|days" or "id|jealous|day"
var dates := 0


## What someone thinks of gifts, and what they tell a friend, wherever it is written.
func tastes(id: String) -> Dictionary:
	return TASTES.get(id, HeartTalks.TASTES.get(id, {}))


func talks(id: String) -> Dictionary:
	var out: Dictionary = TALKS.get(id, HeartTalks.TALKS.get(id, {}))
	if id == "isolde" and StoryState.has_flag("chapter_8"):
		var then: Array = out[5].duplicate()
		then[2] = "Everyone laughed for a week. I was so angry. She did it again on Tuesday. It was the leeks, this time. I have never been so pleased to be so cross."
		out = out.merged({5: then}, true)
	if id == "sorrel" and Supper.has("home"):      # she needn't begin at the beginning
		out = out.merged({5: [HeartTalks.FEVER_KNOWN] + out[5].slice(1)}, true)
	return out


# ---- Gifts ----

func taste(id: String, item: String) -> String:
	for kind in ["loved", "liked", "unwanted"]:
		if item in tastes(id)[kind]:
			return kind
	return "liked" if Factory.ITEMS[item].kind in ["treat", "flower"] else "fine"


func can_gift(id: String) -> bool:
	return _gift_day.get(id, 0) != Town.day()


static func is_gift(item: String) -> bool:
	return not Factory.ITEMS[item].kind in ["key", "keepsake"]


## That was today's gift.
func gave(id: String) -> void:
	_gift_day[id] = Town.day()
	changed.emit()


## Hands over one of `item` from the bag; returns what they say, or "" when it can't be given.
func give(id: String, item: String) -> String:
	if not can_gift(id) or not is_gift(item) or not Factory.bag_missing({item: 1}).is_empty():
		return ""
	Factory.spend({item: 1})
	_gift_day[id] = Town.day()
	var items: Array = known.get_or_add(id, [])
	if not item in items:
		items.append(item)
	var kind := taste(id, item)
	Town.warm(id, {"loved": LOVED, "liked": LIKED, "fine": FINE, "unwanted": 0}[kind])
	changed.emit()
	return tastes(id).say[["loved", "liked", "fine", "unwanted"].find(kind)]


# ---- Heart talks ----

## What has to have happened, before they can talk about it.
const WAITS := {"bramble|8": "chapter_8", "thessaly|8": "chapter_8", "elowen|5": "chapter_5", "elowen|8": "chapter_7", "sorrel|8": "chapter_6"}


## The hearts of a talk they are ready to have, or 0.
func talk_ready(id: String) -> int:
	for at: int in talks(id):
		if Town.friendship.get(id, 0) >= at and not _heard.has("%s|%d" % [id, at]):
			var first: String = WAITS.get("%s|%d" % [id, at], "")
			return at if first == "" or StoryState.has_flag(first) else 0
	return 0


func heard(id: String, at: int) -> void:
	if at == 8 and not _heard.has("%s|8" % id):
		for item in HeartTalks.PARTING.get(id, {}):
			Factory.add_items(item, HeartTalks.PARTING[id][item])
	_heard["%s|%d" % [id, at]] = true
	changed.emit()


# ---- Romance ----

func stage(id: String) -> String:
	return stages.get(id, "")


## Whoever the witch is courting or married to, or "".
func partner() -> String:
	return "" if stages.is_empty() else stages.keys()[0]


## The most hearts someone can have right now.
func cap(id: String) -> int:
	return COURTING_CAP if id in CANDIDATES and stage(id) == "" else Town.MAX_FRIENDSHIP


## The keepsake that could be offered to someone right now: RIBBON, PROMISE or "".
func offering(id: String) -> String:
	if not id in CANDIDATES:
		return ""
	if stage(id) == "" and partner() == "" and _heard.has("%s|8" % id) and Factory.bag_missing({RIBBON: 1}).is_empty():
		return RIBBON
	if stage(id) == "courting" and Town.friendship.get(id, 0) >= Town.MAX_FRIENDSHIP and Factory.bag_missing({PROMISE: 1}).is_empty():
		return PROMISE
	return ""


func can_date(id: String) -> bool:
	return stage(id) != "" and _date_day != Town.day() and Town.hour() < DATE_UNTIL


func court(id: String) -> bool:
	if offering(id) != RIBBON:
		return false
	Factory.spend({RIBBON: 1})
	stages[id] = "courting"
	since[id] = Town.day()
	changed.emit()
	return true


func marry(id: String) -> bool:
	if offering(id) != PROMISE:
		return false
	Factory.spend({PROMISE: 1})
	stages[id] = "married"
	since[id] = Town.day()
	changed.emit()
	return true


## Spends today's date: another heart, and where they go. Places take turns, unless she has one in mind.
func go_out(id: String, where := "") -> String:
	if not can_date(id):
		return ""
	_date_day = Town.day()
	var place: String = where if DATES.has(where) else DATES.keys()[dates % DATES.size()]
	dates += 1
	Town.befriend(id)
	changed.emit()
	return place


## Back to being friends, with everything else as it was.
func part(id: String) -> void:
	stages.erase(id)
	Town.friendship[id] = mini(Town.friendship.get(id, 0), COURTING_CAP)
	Town.friendship_changed.emit(id)
	changed.emit()


func sweet_line(id: String) -> String:
	var lines: Array = SWEET[id][stage(id)]
	if stage(id) == "married":
		lines = lines + Evenings.HOME[id]
	_sweet_count += 1
	return lines[_sweet_count % lines.size()]


## What a sweetheart says on a day that counts (with what goes with it, already in the bag), or when he
## has heard about a gift; "" on any other day.
func special_line(id: String) -> String:
	if stage(id) == "" or not since.has(id):
		return ""
	var days: int = Town.day() - int(since[id])
	var tens := days / EVERY * EVERY
	if tens > 0 and not _marked.has("%s|%d" % [id, tens]):
		_marked["%s|%d" % [id, tens]] = true
		for item in KEEPSAKES[id]:
			Factory.add_items(item, KEEPSAKES[id][item])
		return ANNIVERSARY[id] % tens
	var key := "%s|jealous|%d" % [id, Town.day()]
	if not _marked.has(key) and CANDIDATES.any(func(other: String) -> bool: return other != id and _gift_day.get(other, 0) == Town.day()):
		_marked[key] = true
		return JEALOUS[id]
	return ""


## Once a day, what a spouse has put aside for the witch: {} or {item: count}, already in the bag.
func morning_gift(id: String) -> Dictionary:
	if stage(id) != "married" or _morning_day == Town.day():
		return {}
	_morning_day = Town.day()
	for item in KEEPSAKES[id]:
		Factory.add_items(item, KEEPSAKES[id][item])
	return KEEPSAKES[id]


func to_save() -> Dictionary:
	return {"stages": stages.duplicate(), "known": known.duplicate(true), "gift_day": _gift_day.duplicate(), "date_day": _date_day,
		"morning_day": _morning_day, "heard": _heard.keys(), "dates": dates, "since": since.duplicate(), "marked": _marked.keys(), "men": CANDIDATES}


func from_save(data: Dictionary) -> void:
	stages = {}
	known = {}
	_gift_day = {}
	_heard = {}
	for id in data.get("stages", {}):
		if id in CANDIDATES and stages.is_empty():
			stages[id] = "married" if data.stages[id] == "married" else "courting"
	for id in data.get("known", {}):
		if not tastes(id).is_empty():
			known[id] = data.known[id].filter(func(item): return Factory.ITEMS.has(item))
	for id in data.get("gift_day", {}):
		_gift_day[id] = int(data.gift_day[id])
	for key in data.get("heard", []):
		_heard[key] = true
	for id in CANDIDATES:   # whoever was only a friend when this was saved has something new to say
		if not id in data.get("men", CANDIDATES.slice(0, 4)):
			_heard.erase("%s|8" % id)
	_date_day = int(data.get("date_day", 0))
	_morning_day = int(data.get("morning_day", 0))
	dates = int(data.get("dates", 0))
	since = {}
	_marked = {}
	for id in stages:
		since[id] = int(data.get("since", {}).get(id, Town.day()))
	for key in data.get("marked", []):
		_marked[key] = true
	changed.emit()
