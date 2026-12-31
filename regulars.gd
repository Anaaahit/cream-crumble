extends RefCounted

const RETRY_GREETING := "I remember the mix-up last time. Let's double-check today."

# Each chapter has its own order and uses ingredients available in a new shop.
const STORIES := {
	"c15bfari": {
		"chapters": [
			{
				"request": ["I'm Ari. I'm entering a poster in the school art fair.", "Strawberry in a waffle cone, please."],
				"clarification": "One scoop of strawberry in a waffle cone.",
				"base": "Waffle cone",
				"scoops": ["Strawberry"],
				"toppings": [],
				"reaction": "Thanks. Now I just have to hand in the poster.",
			},
			{
				"request": ["Remember my poster? It didn't make the show.", "I could use a chocolate cup with chocolate drizzle."],
				"clarification": "One chocolate scoop in a cup with chocolate drizzle, please.",
				"base": "Cup",
				"scoops": ["Chocolate"],
				"toppings": ["ChocolateDrizzle"],
				"reaction": "I might put my prints up somewhere myself.",
			},
			{
				"request": ["I put up my own little show. Two prints sold!", "Vanilla and strawberry in a cup with sprinkles."],
				"clarification": "One vanilla and one strawberry scoop in a cup with sprinkles. Either order is fine.",
				"base": "Cup",
				"scoops": ["Vanilla", "Strawberry"],
				"any_scoop_order": true,
				"toppings": ["Sprinkles"],
				"reaction": "A scoop for each print I sold.",
			},
		],
		"after_story": "I still stop here before I sketch.",
	},
	"c13bm": {
		"chapters": [
			{
				"request": ["I'm Leo. First band rehearsal today. I'm kinda nervous.", "I could go for a plain chocolate cone."],
				"clarification": "One scoop of chocolate in a waffle cone.",
				"base": "Waffle cone",
				"scoops": ["Chocolate"],
				"toppings": [],
				"reaction": "Okay. I can make it through one song.",
			},
			{
				"request": ["You remember the band? Our amp cut out mid-song.", "A vanilla cup with caramel would help."],
				"clarification": "One scoop of vanilla in a cup with caramel drizzle.",
				"base": "Cup",
				"scoops": ["Vanilla"],
				"toppings": ["CaramelDrizzle"],
				"reaction": "Thanks. Next time we'll bring a spare cable.",
			},
			{
				"request": ["We played it acoustic. They asked us back!", "Two scoops of chocolate in a cone. I'm celebrating."],
				"clarification": "Two scoops of chocolate in a waffle cone.",
				"base": "Waffle cone",
				"scoops": ["Chocolate", "Chocolate"],
				"toppings": [],
				"reaction": "I think I'll invite my friends to the next show.",
			},
		],
		"after_story": "The band calls this our rehearsal stop now.",
	},
	"c11bf": {
		"chapters": [
			{
				"request": ["Hi, I'm Nora. I'm trying a stall at the weekend market.", "Could I get pistachio in a cup?"],
				"clarification": "One scoop of pistachio in a cup, please.",
				"base": "Cup",
				"scoops": ["Pistachio"],
				"toppings": [],
				"reaction": "Thanks. I've got a lot of buns to bake.",
			},
			{
				"request": ["Remember my stall? The wind took my menu board.", "A vanilla cone with caramel, please."],
				"clarification": "One scoop of vanilla in a waffle cone with caramel drizzle.",
				"base": "Waffle cone",
				"scoops": ["Vanilla"],
				"toppings": ["CaramelDrizzle"],
				"reaction": "My neighbor said she'd help me make a new sign.",
			},
			{
				"request": ["My neighbor made me a sign. We sold out of buns!", "Strawberry and chocolate in a cup with a cherry."],
				"clarification": "A strawberry scoop and a chocolate scoop in a cup with a cherry. Either order is fine.",
				"base": "Cup",
				"scoops": ["Strawberry", "Chocolate"],
				"any_scoop_order": true,
				"toppings": ["Cherry"],
				"reaction": "I'll save you a bun next time.",
			},
		],
		"after_story": "We still have that sign at the market.",
	},
	"c14gm": {
		"chapters": [
			{
				"request": ["I'm Ruben. My granddaughter and I are fixing her bike.", "One scoop of vanilla in a waffle cone."],
				"clarification": "One scoop of vanilla in a waffle cone.",
				"base": "Waffle cone",
				"scoops": ["Vanilla"],
				"toppings": [],
				"reaction": "Thanks. Back to the garage for me.",
			},
			{
				"request": ["Remember the bike? She's learning to fix it herself.", "Pistachio with a little chocolate drizzle in a cup."],
				"clarification": "One scoop of pistachio in a cup with chocolate drizzle.",
				"base": "Cup",
				"scoops": ["Pistachio"],
				"toppings": ["ChocolateDrizzle"],
				"reaction": "She already knows where I keep every wrench.",
			},
			{
				"request": ["She rode it all the way to the park today!", "Vanilla in a cup with sprinkles and a cherry."],
				"clarification": "One scoop of vanilla in a cup with sprinkles and a cherry.",
				"base": "Cup",
				"scoops": ["Vanilla"],
				"toppings": ["Sprinkles", "Cherry"],
				"reaction": "She picked the toppings. She's watching the bike.",
			},
		],
		"after_story": "She pedals past here on her way to the park now.",
	},
}
