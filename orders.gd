extends RefCounted

const CUSTOMERS: Array[Texture2D] = [
	preload("res://characters/c2bf.png"),
	preload("res://characters/c1gf.png"),
	preload("res://characters/c8bcm.png"),
	preload("res://characters/c3bf.png"),
	preload("res://characters/c4bm.png"),
	preload("res://characters/c5bm.png"),
	preload("res://characters/c6gm.png"),
	preload("res://characters/c7bcf.png"),
	preload("res://characters/c9gf.png"),
	preload("res://characters/c10nm.png"),
	preload("res://characters/c11bf.png"),
	preload("res://characters/c12bfme.png"),
	preload("res://characters/c13bm.png"),
	preload("res://characters/c14gm.png"),
	preload("res://characters/c15bfari.webp"),
]

const HESITANT_GREETINGS := {
	"c2bf": "Hi... uh... sorry, I had this rehearsed.",
	"c7bcf": "Oh, it's my turn? Um... hi.",
	"c9gf": "Hi... I, uh... okay. I know what I want.",
	"c12bfme": "Hey... um. Is it okay if I take a second?",
}

const WRONG_ORDER_REACTIONS: Array[String] = [
	"Bro... really? I thought this was the easy part.",
	"Oh. You just made whatever you felt like, huh?",
	"Wow. You were so sure of yourself, too.",
	"Well, it sure looks like somebody's order.",
	"Okay... I'll pretend I didn't wait for that.",
	"I'll take my money back. You can keep the surprise.",
	"Right. I guess listening costs extra here.",
	"Uh... I really tried to explain it. Oh well.",
	"That's one way to tell me it's time to go home.",
	"Honestly, I was rooting for you.",
]

# An empty base lets the player choose either a cup or a cone.
const RECIPES: Array[Dictionary] = [
	{
		"request": ["Just vanilla. I'm not emotionally prepared for decisions today."],
		"clarification": "One scoop of vanilla in a waffle cone.",
		"base": "Waffle cone",
		"scoops": ["Vanilla"],
		"toppings": [],
		"reaction": "Exactly what I needed today.",
	},
	{
		"request": ["Something pink and ridiculously sweet!"],
		"clarification": "One scoop of strawberry with rainbow sprinkles. A cup or a cone works.",
		"base": "",
		"scoops": ["Strawberry"],
		"toppings": ["Sprinkles"],
		"reaction": "Yes! Now that's a happy ice cream.",
	},
	{
		"request": ["Two scoops of chocolate.", "Actually... make that three."],
		"base": "",
		"scoops": ["Chocolate", "Chocolate", "Chocolate"],
		"toppings": [],
		"reaction": "Three! I'm glad I changed my mind.",
	},
	{
		"request": ["Blueberry at the bottom, vanilla on top. The order matters!"],
		"base": "",
		"scoops": ["Blueberry", "Vanilla"],
		"toppings": [],
		"reaction": "Perfect. I always save the blueberry for last.",
	},
	{
		"request": ["I want summer in a cup."],
		"clarification": "A scoop each of mango and strawberry in a cup.",
		"base": "Cup",
		"scoops": ["Mango", "Strawberry"],
		"any_scoop_order": true,
		"toppings": [],
		"reaction": "Tastes like the first day of summer break.",
	},
	{
		"request": [
			"Three scoops in a waffle cone, please.",
			"Strawberry in the middle, vanilla above and below.",
			"And enough sprinkles to cheer me up.",
		],
		"base": "Waffle cone",
		"scoops": ["Vanilla", "Strawberry", "Vanilla"],
		"toppings": ["Sprinkles"],
		"reaction": "Yep, that cheered me up already.",
	},
	{
		"request": ["Two scoops, please. Both should be fruit.", "Just nothing pink or yellow."],
		"clarification": "2 scoops of blueberry. A cup or a cone works.",
		"base": "",
		"scoops": ["Blueberry", "Blueberry"],
		"toppings": [],
		"reaction": "You got it. Blueberry is my favorite.",
	},
	{
		"request": [
			"I want a strawberry cone. Three scoops, please.",
			"Make the middle scoop different from the top and bottom.",
			"I do love chocolate.",
		],
		"clarification": "Strawberry → chocolate → strawberry (bottom to top) in a waffle cone.",
		"base": "Waffle cone",
		"scoops": ["Strawberry", "Chocolate", "Strawberry"],
		"toppings": [],
		"reaction": "The chocolate surprise in the middle is the best part.",
	},
	{
		"request": ["One scoop of pistachio in a cup, please.", "I want to eat it on my walk home."],
		"base": "Cup",
		"scoops": ["Pistachio"],
		"toppings": [],
		"reaction": "Thanks! I think I'll take the long way home.",
	},
	{
		"request": ["One strawberry, one chocolate, and a cherry on top."],
		"base": "",
		"scoops": ["Strawberry", "Chocolate"],
		"any_scoop_order": true,
		"toppings": ["Cherry"],
		"reaction": "That cherry was the bit I was waiting for.",
	},
	{
		"request": ["Vanilla with caramel, but NOT too much!"],
		"base": "",
		"scoops": ["Vanilla"],
		"toppings": ["CaramelDrizzle"],
		"reaction": "That's just enough caramel.",
	},
	{
		"request": ["One chocolate scoop in a cup with chocolate drizzle, please."],
		"base": "Cup",
		"scoops": ["Chocolate"],
		"toppings": ["ChocolateDrizzle"],
		"reaction": "Perfect. I might come back for seconds.",
	},
	{
		"request": ["One vanilla scoop in a cup, please.", "With rainbow sprinkles and a cherry on top."],
		"base": "Cup",
		"scoops": ["Vanilla"],
		"toppings": ["Sprinkles", "Cherry"],
		"reaction": "I used to get this on my birthday.",
	},
]
