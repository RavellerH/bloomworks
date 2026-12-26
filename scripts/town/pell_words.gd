class_name PellWords
extends RefCounted
## What Mr Pell has to tell, the way settler_words.gd does it, and what he writes on the slip that he leaves in the
## box. He walks between two towns, so whatever is known in one of them reaches the other with him.

const TALKS := {
	"pell": [
		{"lines": ["Good evening, miss. Don't mind me. I've stopped at this stall every evening for eleven years. It's a habit. My feet do it.",
			"There's nothing on it. There hasn't been, not since she shut it. I say good evening to it, and then I go home.",
			"Alder Pell. Courier. I go over to Aurelune in the morning, and I'm back here before supper."],
			"choices": [["Whose stall was it?", "Mrs Moira's. Salves, mostly, and a jar of something for coughs. She'd put it all out, and never stay to see who took it. Said it wasn't any of her business who had a cough.", "I was thinking of what you asked me. Whose stall it was. I think that it's yours, miss. It was only waiting for somebody to lift the sheet."],
				["Eleven years is a long time to be polite to a table.", "Well. It was always very polite to me.", "I told my sister what you said, about the table. She laughed so much that she had to sit down. She doesn't, usually."]]},
		{"needs": "stall_open", "lines": ["...You've taken the sheet off.", "I saw it from the gate. I thought that I'd got the wrong road. I've only the one road.",
			"It's as it was, then: you put out what you can spare, and I'll take it over, and what it fetches goes in the box. If I've missed you, it'll wait. So will I. If there's nothing on it, I'll say good evening."]},
		{"needs": "stall_sold", "lines": ["They asked me where it came from. I said, 'Moonwell'. And the lady said, 'Is that still there?'",
			"I said, 'Madam, I had my breakfast in it.'"],
			"choices": [["What did she say?", "She bought two. She said that her mother used to talk about it. She held the jar up to the window for a good while.", "That lady with the jar came by again. She'd brought her mother."],
				["Do they really not know that we're here?", "They know the name. It's on the old maps, and there's a street called after it. It's a short street. There's a shop on it that sells umbrellas.", "I went down that street that's called after us. I told the umbrella man that he ought to come and see. He said, 'See what?' I said, 'Exactly.'"]]},
		{"needs": "stall_sold", "lines": ["It's a fine place, Aurelune. You come in over the water and it's all gold, right up to the top, as if somebody had left every lamp on.",
			"I lived there when I was young. I don't, now. You can't hear anybody's kettle."]},
		{"needs": "chapter_2", "lines": ["Here's a thing. I go by the same lamps in Aurelune every noon, the tall ones along the water. There's a nick on the glass where the flame used to come to.",
			"It's a hand lower than it was when I was a boy. I showed the lamplighter. He said that the glass must have grown."],
			"choices": [["What do you think it is?", "I carry parcels, miss. I only know what a thing weighs when it's picked up, and what it weighs when it's put down. Those lamps weigh less.", "I measured it, that flame. With a bit of string. I'll keep the string."],
				["Did anybody else notice?", "I shouldn't think that they look. When there are ten thousand lamps, nobody has one of their own.", "I asked about, as you did. One little boy had noticed. He'd been told not to be silly. I told him that I had a string."]]},
		{"needs": "chapter_3", "lines": ["There was a gentleman at the customs house with a very big ledger. He turned to M, and there we were. 'Moonwell. Owes: nothing. Is owed:'",
			"And then he turned the page over, rather quickly, and gave me a stamp."]},
		{"needs": "chapter_4", "lines": ["I knew her well enough to nod to, your grandmother. The last time that I saw her was here. She'd a travelling cloak on, and she was putting the sheet over.",
			"I said, 'Shutting early, Mrs Moira?' And she said, 'I've left the box out, Alder. In case.'", "In case of what, I never asked. I've thought about it on that road, both ways, for eleven years."],
			"choices": [["In case somebody came.", "...Yes. I expect that's all that it was. It's a good deal, when you say it like that.", "'In case somebody came.' I said it to myself all the way over the water, and I got in ten minutes early."],
				["She'd be glad that you kept stopping.", "Do you think so? I did wonder if it was foolish. A man saying good evening to a sheet.", "I've been saying good evening to all sorts of things, since we talked. Nobody minds. A gate said it back. It was Captain Thorne, behind it."]]},
		{"needs": "chapter_5", "lines": ["I had a passenger today, going out, and she had a bag with her. She'd meant to move over to Aurelune, for the work.",
			"We came round by your stall. She read all the labels. Then she asked me if I'd very much mind turning round."]},
		{"needs": "chapter_6", "lines": ["They've begun asking for you, over there. Not by name. They say, 'the one with the stall'.",
			"I tell them you're busy. I tell them it's a very large kettle."]},
		{"needs": "chapter_8", "lines": ["I looked at my string this evening, miss. It's not a hand lower any more. It's four fingers.",
			"I don't know what you did, and I'm not going to ask. I gave the string to the boy."]},
	],
}
const SMALL := {
	"pell": ["Good evening, miss. Smooth crossing. A gull rode over on my bag.", "Mind how you go. The road's dry, but it's got opinions.",
		"I'll wait a bit, if you're still putting things out. There's no hurry. The water will be there.", "My sister says to wear a hat. I say that I've got a scarf. We leave it there.",
		"I like this part of the day. Everything's been carried."],
}
## On the slip in the box, in his hand. The first is for the first time.
const SLIPS := [
	"First in eleven years. I kept one of the coins back, and put in one of mine. I wanted to have the old one. A. Pell",
	"All sold before noon. The wrapping as well. A. Pell",
	"A baker took the lot. She said not to tell you what it's for, as it's a surprise. It's a cake. A. Pell",
	"Two people wanted the last one, so they've gone halves, and they're having tea on Sunday. A. Pell",
	"Someone asked if you make these by moonlight. I said that you make them on Tuesdays. A. Pell",
	"A very grand carriage stopped. The coachman bought it, for himself. A. Pell",
	"Rain on the water. Everything dry. I'm not. A. Pell",
	"The schoolmistress has put one on her desk, to look at. A. Pell",
	"An old man paid, and then stood and held it. He said that it smelled of home. I didn't ask which. A. Pell",
]
