# ======================================================================
# THE STORY. This file has no functions, only the text of the story.
# ui.gd shows the pages. level.gd shows the short lines during the game.
#   PROLOGUE  told once, before the first level
#   CHAPTERS  told before each level (one list of pages for each level)
#   LINES     short thoughts of Nadia, shown when she steps on a gold tile "!"
#   ENDING    told after the final scene
# To change the story, change the words between the quotes.
# ======================================================================

const PROLOGUE := [
	"Cairo, 1924.\n\nNadia is a young archaeologist. Her father, Professor Yusuf, spent his whole life looking for one thing: the lost tomb of Pharaoh Khafra-Set.\n\nEverybody laughed at him. \"There was no such king,\" they said.",
	"Ten years ago, Yusuf walked into the desert with a lamp, a notebook and his old brown hat.\n\nHe never came back.\n\nOne month later a trader brought Nadia the hat and the notebook. On the last page there was only one sentence:\n\n\"The heart must be weighed.\"",
	"Nadia read that sentence every night for ten years.\n\nThen, last week, a great storm moved the sand. Under it there were stairs, going down into the dark.\n\nNadia put on her father's hat, took an old bronze sword from the museum, and went in alone.",
]

const CHAPTERS := [
	[
		"The door closes behind her. There is no way back.\n\nThe walls are full of pictures. They show a king who gives bread to the poor. But in every picture, somebody has scratched out his face.",
		"Then Nadia hears it. Something is moving under the sand.\n\nThe servants of the king died three thousand years ago. They are still walking.",
	],
	[
		"Behind the blue door, Nadia finds a mark on the wall, made with white chalk. It is an arrow.\n\nShe knows this hand. Her father was here!",
		"The next hall is full of spikes and falling stones.\n\nIn the notebook she reads: \"These traps are strange. They do not stop people from coming IN. They stop something from going OUT.\"",
	],
	[
		"The stairs go down to a river under the ground. The old Egyptians called it the Buried Nile.\n\nHere the pictures tell the story of the king.",
		"One year the Nile did not rise. The fields died and the children were hungry.\n\nKhafra-Set prayed to the gods: \"Take my heart, but give my people water.\"\n\nThe next morning, the river came back.",
		"When an Egyptian dies, Anubis weighs his heart against a feather. A good heart is light, and the dead can rest.\n\nBut the heart of Khafra-Set was never weighed. Somebody stole it.",
	],
	[
		"The thief was Nebka, the high priest, and the king's own brother.\n\nHe hid the heart in the deepest room, so the king could never rest. Then he scratched out the king's face and took his throne.",
		"This is the curse. It is not the anger of the Pharaoh. It is a crime that nobody repaired.\n\nThe king cannot sleep, so his people cannot sleep.",
		"The priests of Nebka still protect his secret. Their strongest guard is a giant, and he carries the key.\n\nNadia holds her sword with two hands.",
	],
	[
		"Behind the giant's door there is a small camp: a blanket, a broken lamp, and a letter.\n\n\"My dear Nadia. I reached the gate of Anubis, but he did not let me pass. He asked me why I came. I said: to be famous. He was right to stop me.\"",
		"\"I am too weak to go home. Do not cry for me. I saw wonderful things.\n\nIf you ever come here, do not take the heart for yourself. Take it to the Great Pyramid, where the scales are waiting. Your father, Yusuf.\"",
		"Nadia sits there for a long time.\n\nThen she stands up, puts the letter next to her own heart, and walks to the gate of Anubis.",
	],
	[
		"Fresh air! Nadia falls on the warm sand. Behind her, the tomb disappears for ever.\n\nIt is almost morning. In her hands, the heart of the Pharaoh is beating slowly.",
		"She could go home now. Museums would pay anything for this heart. Her name would be in every newspaper.\n\nNadia thinks about her father's letter.\n\nFar away, at the end of an old road, she sees the Great Pyramid. She starts to walk.",
	],
]

const LINES := [
	[
		"\"Father, I am inside. You were right. It is real.\"",
		"\"They were servants, not soldiers. Why are they still here?\"",
		"\"Every picture of the king is broken. Somebody hated him very much.\"",
	],
	[
		"\"Another chalk arrow. He walked here, ten years before me.\"",
		"\"A trap that keeps something inside... What are they hiding?\"",
	],
	[
		"\"A whole river under the desert. Father, I wish you could see this.\"",
		"\"He gave his own heart to save his people. He was not a monster.\"",
		"\"If the heart was stolen, then somebody has to bring it back.\"",
	],
	[
		"\"Two brothers. One gave everything, and one took everything.\"",
		"\"The priests are protecting a lie that is three thousand years old.\"",
		"\"That is the biggest one I have ever seen. And he has the key.\"",
	],
	[
		"\"Father's lamp was still a little warm. No... I only want it to be.\"",
		"\"Anubis will ask me why I came. This time I know the answer.\"",
	],
	[
		"\"It is so quiet. Nobody is following me now.\"",
		"\"The dead are here too. But they do not attack. They bow.\"",
		"\"They are not bowing to me. They are bowing to their king.\"",
		"\"The heart is beating faster. He knows that he is almost home.\"",
		"\"One more step, Father. For you, and for him.\"",
	],
]

const ENDING := [
	"Inside the pyramid there is one small room, and in the room there are golden scales.\n\nOn one side there is a white feather. On the other side, Nadia puts the heart of Khafra-Set.\n\nThe scales move. Up. Down. Then they stop.\n\nThe heart is as light as the feather.",
	"A quiet voice fills the room.\n\n\"Three thousand years I waited for somebody to bring back what was stolen. Many people came for gold. Your father came for a name. You came to give.\"\n\n\"Go home, daughter of Yusuf. We can sleep now.\"",
	"Outside, the wind stops. All over the desert, the dead lie down and become sand.\n\nThe sun comes up over Egypt.",
	"In Cairo, the newspapers ask Nadia what she found.\n\nShe looks at her father's old brown hat, and she smiles.\n\n\"Only sand,\" she says.\n\nThat night she opens his notebook, and under his last sentence she writes one more:\n\n\"The heart was weighed. It was light.\"",
]
