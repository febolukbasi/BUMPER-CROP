class_name Content
## All game content as data. Add an entry here and menus, bots and tests pick it up.

const PLAYER_COLORS := {
	"Toy box": ["ff3b54", "2f8cff", "ffd21f", "35c94a", "b45cff", "ff8a1f", "1fd6d0", "ff7ac8"],
	"Colorblind safe": ["d55e00", "0072b2", "f0e442", "009e73", "cc79a7", "e69f00", "56b4e9", "f5f5f5"],
	"High contrast": ["ff0000", "0044ff", "ffff00", "00a000", "ff00ff", "ffffff", "00ffff", "ff9000"],
}
const NAMES := ["Sir Honks", "Wobbles", "Big Toast", "Gary", "Mrs. Bonk", "Turnip", "Dent", "Biscuit", "Clonk", "Pickle", "Uncle Van", "Noodle", "Beep", "Crumpet"]

# ---------------------------------------------------------------- parts
## Junk and car parts. Every one can be stolen. Recipes: see toy.gd.
const PARTS := {
	"tyre": {"name": "Tyre", "m": [["ring", "3a3550", Vector3.ZERO, Vector3(.7, .22, .7), Vector3(0, 0, 90)], ["cyl", "e8e8f0", Vector3.ZERO, Vector3(.3, .16, .3), Vector3(0, 0, 90)]]},
	"door": {"name": "Door", "m": [["box", "A", Vector3.ZERO, Vector3(.14, .6, .75)], ["ball", "ffe08a", Vector3(.1, 0, .22), Vector3(.12, .12, .12)]]},
	"horn": {"name": "Horn", "m": [["cone", "ffc23d", Vector3(0, .1, 0), Vector3(.5, .6, .5), Vector3(180, 0, 0), .2], ["ball", "ff5d5d", Vector3(0, -.3, 0), Vector3(.3, .3, .3)]]},
	"exhaust": {"name": "Exhaust", "m": [["cyl", "b9c0d6", Vector3(0, .1, 0), Vector3(.2, .8, .2)], ["cyl", "8a90ab", Vector3(0, .5, 0), Vector3(.3, .2, .3)]]},
	"lamp": {"name": "Headlight", "m": [["ball", "*fff2a8", Vector3(0, 0, -.08), Vector3(.42, .42, .3)], ["cyl", "A", Vector3(0, 0, .08), Vector3(.5, .3, .5), Vector3(90, 0, 0)]]},
	"spoiler": {"name": "Spoiler", "m": [["box", "A", Vector3(0, .25, 0), Vector3(1.1, .1, .35)], ["box", "A", Vector3(-.3, 0, 0), Vector3(.1, .5, .2)], ["box", "A", Vector3(.3, 0, 0), Vector3(.1, .5, .2)]]},
	"bathtub": {"name": "Bathtub", "m": [["box", "ffffff", Vector3.ZERO, Vector3(.6, .4, 1.0), Vector3.ZERO, .7], ["box", "7fd6ff", Vector3(0, .16, 0), Vector3(.44, .14, .8)], ["ball", "ffffff", Vector3(0, .26, .2), Vector3(.25, .2, .25)], ["cyl", "ffc23d", Vector3(0, .3, -.45), Vector3(.1, .3, .1)]]},
	"cone": {"name": "Traffic Cone", "m": [["cone", "ff8a1f", Vector3(0, .05, 0), Vector3(.5, .7, .5)], ["cyl", "ffffff", Vector3(0, .05, 0), Vector3(.36, .14, .36)], ["box", "ff8a1f", Vector3(0, -.3, 0), Vector3(.6, .1, .6)]]},
	"pizza": {"name": "Pizza", "m": [["cyl", "e0a24a", Vector3.ZERO, Vector3(.8, .1, .8)], ["cyl", "ffdf5e", Vector3(0, .04, 0), Vector3(.66, .08, .66)], ["ball", "e0453d", Vector3(.15, .08, .1), Vector3(.17, .06, .17)], ["ball", "e0453d", Vector3(-.15, .08, .05), Vector3(.17, .06, .17)], ["ball", "e0453d", Vector3(0, .08, -.18), Vector3(.17, .06, .17)]]},
	"cactus": {"name": "Cactus", "m": [["cyl", "c8693d", Vector3(0, -.25, 0), Vector3(.4, .3, .4)], ["ball", "3fb457", Vector3(0, .12, 0), Vector3(.3, .7, .3)], ["ball", "3fb457", Vector3(.2, .15, 0), Vector3(.16, .35, .16)], ["ball", "ff7ac8", Vector3(0, .48, 0), Vector3(.18, .14, .18)]]},
	"teapot": {"name": "Teapot", "m": [["ball", "7ad0c8", Vector3.ZERO, Vector3(.6, .5, .6)], ["ball", "ffffff", Vector3(0, .27, 0), Vector3(.18, .14, .18)], ["cone", "7ad0c8", Vector3(.36, .08, 0), Vector3(.18, .4, .18), Vector3(0, 0, -45)], ["ring", "7ad0c8", Vector3(-.34, 0, 0), Vector3(.34, .08, .34), Vector3(90, 0, 0)]]},
	"fridge": {"name": "Fridge", "m": [["box", "f2f4ff", Vector3(0, .1, 0), Vector3(.5, .9, .45)], ["box", "b9c0d6", Vector3(0, .22, -.22), Vector3(.48, .03, .04)], ["box", "ff5d5d", Vector3(.1, .38, -.23), Vector3(.1, .1, .04)], ["box", "35c94a", Vector3(-.1, 0, -.23), Vector3(.1, .1, .04)]]},
	"chair": {"name": "Chair", "m": [["box", "c98a4b", Vector3.ZERO, Vector3(.5, .1, .5)], ["box", "c98a4b", Vector3(0, .3, .2), Vector3(.5, .5, .1)], ["cyl", "8f5c2e", Vector3(-.18, -.22, -.18), Vector3(.09, .4, .09)], ["cyl", "8f5c2e", Vector3(.18, -.22, -.18), Vector3(.09, .4, .09)], ["cyl", "8f5c2e", Vector3(-.18, -.22, .18), Vector3(.09, .4, .09)], ["cyl", "8f5c2e", Vector3(.18, -.22, .18), Vector3(.09, .4, .09)]]},
	"guitar": {"name": "Guitar", "m": [["ball", "e0703d", Vector3(0, -.2, 0), Vector3(.5, .42, .18)], ["ball", "e0703d", Vector3(0, .05, 0), Vector3(.36, .34, .18)], ["box", "6a3d22", Vector3(0, .42, 0), Vector3(.1, .6, .1)], ["ball", "3a2518", Vector3(0, -.1, -.08), Vector3(.16, .16, .06)]]},
	"umbrella": {"name": "Umbrella", "m": [["cone", "ff5d8f", Vector3(0, .35, 0), Vector3(.95, .35, .95), Vector3.ZERO, .1], ["cyl", "ffffff", Vector3.ZERO, Vector3(.07, .8, .07)]]},
	"gnome": {"name": "Gnome", "m": [["ball", "2f8cff", Vector3(0, -.15, 0), Vector3(.4, .45, .4)], ["ball", "ffd0a8", Vector3(0, .12, 0), Vector3(.3, .3, .3)], ["ball", "ffffff", Vector3(0, 0, -.12), Vector3(.26, .32, .16)], ["cone", "ff3b54", Vector3(0, .42, 0), Vector3(.34, .5, .34), Vector3.ZERO, .05]]},
	"fish": {"name": "Fish", "m": [["ball", "ff9a3d", Vector3.ZERO, Vector3(.25, .4, .7)], ["cone", "ff9a3d", Vector3(0, 0, .42), Vector3(.12, .3, .4), Vector3(90, 0, 0)], ["ball", "ffffff", Vector3(.1, .08, -.2), Vector3(.12, .12, .12)], ["ball", "ffffff", Vector3(-.1, .08, -.2), Vector3(.12, .12, .12)], ["ball", "221a33", Vector3(.15, .08, -.22), Vector3(.06, .06, .06)], ["ball", "221a33", Vector3(-.15, .08, -.22), Vector3(.06, .06, .06)]]},
	"toilet": {"name": "Toilet", "m": [["cyl", "ffffff", Vector3(0, -.15, 0), Vector3(.35, .4, .4)], ["ring", "f2f4ff", Vector3(0, .08, -.05), Vector3(.5, .12, .6)], ["box", "ffffff", Vector3(0, .25, .28), Vector3(.5, .45, .2)], ["ball", "ffc23d", Vector3(.15, .5, .28), Vector3(.1, .08, .1)]]},
}

# ---------------------------------------------------------------- abilities
## uses = charges per pickup, cd = seconds between uses, wind = warning time before it goes off.
const ABILITIES := {
	"glove": {"name": "Boxing Glove", "uses": 4, "cd": 1.2, "wind": .28, "range": 6.5, "tip": "Springs out and punches. Brace to bounce it.", "col": "ff3b54",
		"m": [["ball", "ff3b54", Vector3(0, 0, -.25), Vector3(.62, .58, .62)], ["ball", "ff3b54", Vector3(.26, .05, -.15), Vector3(.24, .24, .36)], ["cyl", "ffffff", Vector3(0, 0, .1), Vector3(.42, .18, .42), Vector3(90, 0, 0)], ["ring", "b9c0d6", Vector3(0, 0, .26), Vector3(.3, .08, .3), Vector3(90, 0, 0)]]},
	"plunger": {"name": "Plunger", "uses": 2, "cd": 2.5, "wind": .25, "range": 13.0, "tip": "Grab someone, swing, press again to let go. Dash to break free.", "col": "e0703d",
		"m": [["cone", "e0453d", Vector3(0, 0, -.35), Vector3(.55, .35, .55), Vector3(90, 0, 0), .45], ["cyl", "e0b27a", Vector3(0, 0, .1), Vector3(.1, .8, .1), Vector3(90, 0, 0)]]},
	"magnet": {"name": "Magnet", "uses": 2, "cd": 4.0, "wind": .4, "range": 12.0, "tip": "Pulls in parts and yanks the two closest rivals together.", "col": "ff5d5d",
		"m": [["ring", "ff3b54", Vector3(0, 0, .05), Vector3(.7, .2, .7)], ["box", "f2f4ff", Vector3(-.25, 0, -.32), Vector3(.2, .2, .24)], ["box", "f2f4ff", Vector3(.25, 0, -.32), Vector3(.2, .2, .24)]]},
	"pogo": {"name": "Pogo Springs", "uses": 5, "cd": .7, "wind": 0.0, "range": 4.0, "tip": "Jump over attacks. Land on heads.", "col": "35c94a",
		"m": [["ring", "35c94a", Vector3(0, -.24, 0), Vector3(.45, .1, .45)], ["ring", "35c94a", Vector3(0, -.08, 0), Vector3(.45, .1, .45)], ["ring", "35c94a", Vector3(0, .08, 0), Vector3(.45, .1, .45)], ["cyl", "ffd21f", Vector3(0, .24, 0), Vector3(.5, .14, .5)]]},
	"bubble": {"name": "Bubble Machine", "uses": 2, "cd": 3.0, "wind": .3, "range": 12.0, "tip": "Traps someone in a bubble. Mash dash to pop out.", "col": "7fd6ff",
		"m": [["box", "ff7ac8", Vector3(0, -.05, .1), Vector3(.45, .4, .45)], ["ring", "ffd21f", Vector3(0, .12, -.25), Vector3(.42, .08, .42), Vector3(90, 0, 0)], ["ball", "*a8ecff", Vector3(0, .12, -.3), Vector3(.28, .28, .28)]]},
	"blower": {"name": "Leaf Blower", "uses": 3, "cd": 2.2, "wind": .2, "range": 10.0, "tip": "Blows cars, bombs and ducks away.", "col": "ff8a1f",
		"m": [["box", "ff8a1f", Vector3(0, 0, .15), Vector3(.45, .45, .5)], ["cone", "3a3550", Vector3(0, 0, -.3), Vector3(.3, .6, .3), Vector3(-90, 0, 0), .6], ["ring", "3a3550", Vector3(0, .28, .15), Vector3(.3, .07, .3), Vector3(0, 0, 90)]]},
	"jam": {"name": "Sticky Jam", "uses": 3, "cd": 2.0, "wind": 0.0, "range": 5.0, "tip": "Leaves a slow, delicious trail.", "col": "d1265f",
		"m": [["cyl", "d1265f", Vector3.ZERO, Vector3(.5, .5, .5)], ["cyl", "ffffff", Vector3(0, .29, 0), Vector3(.52, .14, .52)], ["box", "fff3d0", Vector3(0, 0, -.24), Vector3(.3, .24, .06)]]},
	"swap": {"name": "Swap-o-Matic", "uses": 2, "cd": 4.0, "wind": .7, "range": 40.0, "tip": "Trades places with whoever is ahead of you. Brace to refuse.", "col": "b45cff",
		"m": [["box", "b45cff", Vector3.ZERO, Vector3(.55, .4, .45)], ["ball", "*7dffb0", Vector3(-.14, .25, 0), Vector3(.18, .18, .18)], ["ball", "*ffb07d", Vector3(.14, .25, 0), Vector3(.18, .18, .18)], ["ring", "ffffff", Vector3(0, 0, -.23), Vector3(.28, .07, .28), Vector3(90, 0, 0)]]},
	"trombone": {"name": "Trombone", "uses": 2, "cd": 3.0, "wind": .45, "range": 9.0, "tip": "A blast of sound. Scrambles everyone's horns and steering.", "col": "ffc23d",
		"m": [["cone", "ffc23d", Vector3(0, .1, -.4), Vector3(.5, .4, .5), Vector3(90, 0, 0), .2], ["cyl", "ffc23d", Vector3(0, .1, .1), Vector3(.09, .9, .09), Vector3(90, 0, 0)], ["cyl", "ffc23d", Vector3(0, -.12, 0), Vector3(.09, .9, .09), Vector3(90, 0, 0)], ["ring", "ffc23d", Vector3(0, 0, .5), Vector3(.28, .08, .28), Vector3(0, 0, 90)]]},
	"rocket": {"name": "Rocket", "uses": 2, "cd": 3.0, "wind": .35, "range": 16.0, "tip": "Very fast. Not very steerable.", "col": "ff5d1f",
		"m": [["cyl", "f2f4ff", Vector3.ZERO, Vector3(.34, .8, .34), Vector3(90, 0, 0)], ["cone", "ff3b54", Vector3(0, 0, -.52), Vector3(.34, .35, .34), Vector3(-90, 0, 0), .05], ["box", "ff3b54", Vector3(0, 0, .35), Vector3(.7, .08, .25)], ["box", "ff3b54", Vector3(0, 0, .35), Vector3(.08, .7, .25)], ["ball", "*ffb52e", Vector3(0, 0, .5), Vector3(.22, .22, .3)]]},
	"decoy": {"name": "Fake Car", "uses": 2, "cd": 2.5, "wind": 0.0, "range": 20.0, "tip": "Leaves a cardboard copy behind. It goes boing.", "col": "c9995e",
		"m": [["box", "c9995e", Vector3.ZERO, Vector3(.6, .42, .5), Vector3.ZERO, .15], ["box", "efe0b8", Vector3(0, .2, 0), Vector3(.14, .05, .52)], ["box", "3a3550", Vector3(0, 0, -.25), Vector3(.2, .2, .03)]]},
	"goose": {"name": "Goose", "uses": 1, "cd": 3.0, "wind": .3, "range": 20.0, "tip": "Releases a goose. Nobody controls the goose, including you.", "col": "f5f5f5",
		"m": [["box", "c98a4b", Vector3(0, -.15, 0), Vector3(.6, .35, .6)], ["ball", "ffffff", Vector3(0, .1, 0), Vector3(.4, .35, .5)], ["cyl", "ffffff", Vector3(0, .35, -.15), Vector3(.13, .5, .13)], ["ball", "ffffff", Vector3(0, .6, -.18), Vector3(.22, .2, .26)], ["cone", "ff8a1f", Vector3(0, .59, -.36), Vector3(.12, .2, .12), Vector3(-90, 0, 0), .2]]},
}
## Holding both makes the first one use the combination.
const COMBOS := {"glove": ["magnet", "HOMING PUNCH!"], "blower": ["jam", "JAM STORM!"], "bubble": ["rocket", "UNHAPPY FLYING BUBBLE!"]}

# ---------------------------------------------------------------- round twists
## mods are merged over BASE_MODS. gentle twists are the only ones used at Low randomness.
const BASE_MODS := {"gravity": 1.0, "scale": 1.0, "grip": 1.0, "wall": .75, "backwards": false, "shuffle": 0.0, "same": false, "giant": false, "rain": "", "geese": 0}
const TWISTS := {
	"lowgrav": {"name": "Low Gravity", "tip": "Everything floats a bit.", "mods": {"gravity": .35}, "gentle": true},
	"tiny": {"name": "Everyone Is Tiny", "tip": "Squeaky little menaces.", "mods": {"scale": .6}, "gentle": true},
	"enormous": {"name": "Everyone Is Enormous", "tip": "The arena did not agree to this.", "mods": {"scale": 1.55}, "gentle": true},
	"ice": {"name": "Ice Floor", "tip": "Brakes are a suggestion.", "mods": {"grip": .22}, "gentle": true},
	"bouncy": {"name": "Super Bouncy Walls", "tip": "Trick shots for everyone.", "mods": {"wall": 1.35}, "gentle": true},
	"same": {"name": "Same Ability", "tip": "Everyone gets the same random toy.", "mods": {"same": true}, "gentle": true},
	"shuffle": {"name": "Ability Shuffle", "tip": "New abilities every 20 seconds.", "mods": {"shuffle": 20.0}, "gentle": false},
	"giant": {"name": "One Giant", "tip": "One giant car against everyone else.", "mods": {"giant": true}, "gentle": false},
	"backwards": {"name": "Backwards Bonus", "tip": "Hits while reversing score double.", "mods": {"backwards": true}, "gentle": true},
	"ducks": {"name": "Raining Rubber Ducks", "tip": "Forecast: quack.", "mods": {"rain": "duck"}, "gentle": false},
	"geese": {"name": "The Goose Invited Friends", "tip": "Oh no.", "mods": {"geese": 4}, "gentle": false},
}
const CHAOS := {
	"beachball": {"name": "GIANT BEACH BALL!", "time": 20.0},
	"disco": {"name": "DISCO FLOOR!", "time": 12.0},
	"parade": {"name": "SUDDEN PARADE!", "time": 12.0},
	"toast": {"name": "TOAST FROM BELOW!", "time": 8.0},
	"bombs": {"name": "BOMB DELIVERY!", "time": 10.0},
}

# ---------------------------------------------------------------- modes and arenas
const MODES := {
	"crop": {"name": "Bumper Crop", "tip": "Steal parts. Bank them at the truck. Older parts are worth more.", "rounds": 2, "time": 90.0, "teams": true},
	"last": {"name": "Last Cart Standing", "tip": "The floor is leaving. Don't go with it.", "rounds": 2, "time": 100.0, "teams": false},
	"ball": {"name": "Car Football", "tip": "Push the ball into the other team's goal. It grows.", "rounds": 2, "time": 90.0, "teams": true},
	"goose": {"name": "Hot Goose", "tip": "Bump someone to pass the goose before it loses its temper.", "rounds": 2, "time": 110.0, "teams": false},
	"just": {"name": "Just Bump", "tip": "No timer. No score. Annoy your friends.", "rounds": 1, "time": 0.0, "teams": true},
}
const ARENAS := {
	"carnival": {"name": "Carnival", "tip": "Mind the trapdoors.", "half": 21.0, "floor": ["5b4bb5", "6d5cd0"], "wall": "ff5d8f", "trim": "ffd21f", "sky": ["3a2a78", "ff8fb8"], "sun": "fff0d8"},
	"breakfast": {"name": "Breakfast Table", "tip": "Syrup is slow. Pancakes are not.", "half": 21.0, "floor": ["a9b4cf", "6493d2"], "wall": "e0a060", "trim": "ffffff", "sky": ["8fd0ff", "fff0c8"], "sun": "fff3d6"},
	"bath": {"name": "Bath Time", "tip": "The water is rising. Bump the plug to let it out.", "half": 20.0, "floor": ["74abba", "8fc3cb"], "wall": "ffffff", "trim": "ff9ac0", "sky": ["7fc8e8", "e6fbff"], "sun": "ffffff"},
	"pinball": {"name": "Pinball", "tip": "You are the ball.", "half": 22.0, "floor": ["33468c", "4059a8"], "wall": "35d0c8", "trim": "ffd21f", "sky": ["141a38", "4a3a8a"], "sun": "e8e0ff"},
}

# ---------------------------------------------------------------- carts
## s = [speed, weight, grip]. Always sums to zero, so no choice is simply better.
## seat = where the driver sits. "A" is main paint (and takes the pattern), "B" is second paint.
const CART := {
	"body": {
		"classic": {"name": "Classic Bumper Car", "s": [0, 0, 0], "seat": Vector3(0, .55, .2), "m": [["box", "A", Vector3(0, .5, 0), Vector3(1.5, .55, 1.9), Vector3.ZERO, .9], ["ball", "A", Vector3(0, .62, -.55), Vector3(1.2, .55, .9)], ["box", "B", Vector3(0, .85, .72), Vector3(1.1, .6, .25)], ["cyl", "b9c0d6", Vector3(.0, 1.3, .9), Vector3(.07, 1.5, .07)]]},
		"bathtub": {"name": "Bathtub", "s": [-1, 2, -1], "seat": Vector3(0, .6, .15), "m": [["box", "A", Vector3(0, .58, 0), Vector3(1.5, .75, 2.0), Vector3.ZERO, .8], ["ring", "ffffff", Vector3(0, .92, 0), Vector3(1.6, .18, 2.1)], ["ball", "ffffff", Vector3(.3, .95, -.4), Vector3(.5, .35, .5)], ["ball", "ffffff", Vector3(-.3, .95, -.5), Vector3(.4, .3, .4)], ["cyl", "B", Vector3(0, 1.1, -.9), Vector3(.14, .5, .14)], ["cyl", "B", Vector3(0, 1.3, -.76), Vector3(.14, .4, .14), Vector3(90, 0, 0)]]},
		"shopping": {"name": "Shopping Cart", "s": [2, -2, 0], "seat": Vector3(0, .62, .1), "m": [["box", "A", Vector3(0, .5, 0), Vector3(1.3, .14, 1.8)], ["box", "b9c0d6", Vector3(.64, .8, 0), Vector3(.08, .5, 1.8)], ["box", "b9c0d6", Vector3(-.64, .8, 0), Vector3(.08, .5, 1.8)], ["box", "b9c0d6", Vector3(0, .8, -.88), Vector3(1.3, .5, .08)], ["box", "A", Vector3(0, .8, -.94), Vector3(.7, .3, .06)], ["cyl", "B", Vector3(0, 1.15, 1.0), Vector3(.14, 1.4, .14), Vector3(0, 0, 90)], ["ball", "35c94a", Vector3(.35, .75, -.55), Vector3(.4, .35, .4)], ["cyl", "ffd21f", Vector3(-.3, .8, -.55), Vector3(.25, .5, .25)]]},
		"teacup": {"name": "Teacup", "s": [1, -1, 0], "seat": Vector3(0, .7, .05), "m": [["cyl", "ffffff", Vector3(0, .28, 0), Vector3(2.0, .14, 2.0)], ["cone", "A", Vector3(0, .68, 0), Vector3(1.0, .75, 1.0), Vector3.ZERO, 1.6], ["ring", "B", Vector3(0, 1.02, 0), Vector3(1.6, .12, 1.6)], ["ring", "A", Vector3(.85, .7, 0), Vector3(.6, .14, .6), Vector3(90, 0, 0)]]},
		"shoe": {"name": "Shoe", "s": [1, 0, -1], "seat": Vector3(0, .75, .35), "m": [["box", "ffffff", Vector3(0, .32, 0), Vector3(1.2, .22, 2.1)], ["ball", "A", Vector3(0, .6, -.45), Vector3(1.15, .8, 1.2)], ["box", "A", Vector3(0, .78, .5), Vector3(1.1, .85, 1.0), Vector3.ZERO, .8], ["ring", "B", Vector3(0, 1.18, .5), Vector3(1.05, .16, .95)], ["box", "ffffff", Vector3(0, .98, -.35), Vector3(.7, .1, .1), Vector3(20, 0, 0)], ["box", "ffffff", Vector3(0, .9, -.6), Vector3(.7, .1, .1), Vector3(30, 0, 0)]]},
		"sofa": {"name": "Sofa", "s": [-2, 1, 1], "seat": Vector3(0, .68, .1), "m": [["box", "A", Vector3(0, .48, 0), Vector3(1.8, .45, 1.6)], ["box", "A", Vector3(0, .95, .65), Vector3(1.8, .95, .4)], ["box", "A", Vector3(-.8, .75, -.05), Vector3(.35, .6, 1.5)], ["box", "A", Vector3(.8, .75, -.05), Vector3(.35, .6, 1.5)], ["box", "B", Vector3(-.32, .73, -.1), Vector3(.6, .2, 1.1)], ["box", "B", Vector3(.32, .73, -.1), Vector3(.6, .2, 1.1)]]},
		"hotdog": {"name": "Hot Dog", "s": [2, 0, -2], "seat": Vector3(0, .8, .25), "m": [["ball", "eab566", Vector3(-.4, .5, 0), Vector3(.75, .7, 2.1)], ["ball", "eab566", Vector3(.4, .5, 0), Vector3(.75, .7, 2.1)], ["ball", "A", Vector3(0, .72, 0), Vector3(.62, .6, 2.5)], ["ball", "B", Vector3(.06, 1.0, -.75), Vector3(.16, .12, .5), Vector3(0, 35, 0)], ["ball", "B", Vector3(-.06, 1.03, -.4), Vector3(.16, .12, .5), Vector3(0, -35, 0)]]},
		"duck": {"name": "Rubber Duck", "s": [0, -1, 1], "seat": Vector3(0, .85, .3), "m": [["ball", "A", Vector3(0, .58, .1), Vector3(1.6, 1.0, 2.0)], ["cone", "A", Vector3(0, .9, 1.0), Vector3(.5, .5, .4), Vector3(40, 0, 0)], ["ball", "A", Vector3(0, 1.15, -.72), Vector3(.8, .75, .75)], ["ball", "B", Vector3(0, 1.08, -1.12), Vector3(.5, .16, .35)], ["ball", "221a33", Vector3(.22, 1.28, -1.02), Vector3(.14, .18, .1)], ["ball", "221a33", Vector3(-.22, 1.28, -1.02), Vector3(.14, .18, .1)]]},
		"washer": {"name": "Washing Machine", "s": [-2, 2, 0], "seat": Vector3(0, 1.0, .15), "m": [["box", "A", Vector3(0, .68, 0), Vector3(1.5, .95, 1.5), Vector3.ZERO, .35], ["ring", "b9c0d6", Vector3(0, .66, -.76), Vector3(.85, .14, .85), Vector3(90, 0, 0)], ["ball", "7fd6ff", Vector3(0, .66, -.72), Vector3(.62, .62, .25)], ["box", "B", Vector3(0, 1.2, .6), Vector3(1.4, .3, .25)], ["ball", "*7dffb0", Vector3(.45, 1.25, .46), Vector3(.14, .14, .1)]]},
	},
	"bumper": {
		"rubber": {"name": "Rubber Ring", "s": [0, 0, 0], "m": [["ring", "3a3550", Vector3(0, .36, 0), Vector3(2.05, .34, 2.4)]]},
		"double": {"name": "Double Decker", "s": [-1, 1, 0], "m": [["ring", "3a3550", Vector3(0, .26, 0), Vector3(2.05, .26, 2.4)], ["ring", "B", Vector3(0, .5, 0), Vector3(2.0, .24, 2.35)]]},
		"pool": {"name": "Pool Noodle", "s": [1, -1, 0], "m": [["ring", "ff7ac8", Vector3(0, .36, 0), Vector3(2.05, .28, 2.4)], ["ball", "7dffb0", Vector3(0, .36, -1.12), Vector3(.5, .34, .34)]]},
		"donut": {"name": "Donut", "s": [0, 1, -1], "m": [["ring", "d99a55", Vector3(0, .34, 0), Vector3(2.1, .4, 2.4)], ["ring", "ff9ac0", Vector3(0, .44, 0), Vector3(2.0, .3, 2.3)]]},
	},
	"wheels": {
		"caster": {"name": "Casters", "s": [0, 0, 0], "w": [.3, .18, "3a3550", "e8e8f0"]},
		"chunky": {"name": "Monster", "s": [-1, 0, 1], "w": [.55, .34, "3a3550", "ffd21f"]},
		"cookie": {"name": "Cookies", "s": [1, 0, -1], "w": [.42, .16, "c98a4b", "6a3d22"]},
		"roller": {"name": "Roller Skates", "s": [1, -1, 0], "w": [.28, .26, "ff7ac8", "ffffff"]},
		"cheese": {"name": "Cheese", "s": [-1, 1, 0], "w": [.42, .24, "ffd21f", "e0a24a"]},
	},
	"engine": {
		"toy": {"name": "Wind-up Key", "s": [0, 0, 0], "m": [["cyl", "ffc23d", Vector3(0, .75, 1.15), Vector3(.12, .4, .12), Vector3(90, 0, 0)], ["ring", "ffc23d", Vector3(-.16, .75, 1.35), Vector3(.34, .1, .34), Vector3(90, 0, 0)], ["ring", "ffc23d", Vector3(.16, .75, 1.35), Vector3(.34, .1, .34), Vector3(90, 0, 0)]]},
		"pipes": {"name": "Party Pipes", "s": [1, 0, -1], "m": [["cyl", "b9c0d6", Vector3(-.4, .9, 1.05), Vector3(.2, .8, .2), Vector3(25, 0, 0)], ["cyl", "b9c0d6", Vector3(0, .95, 1.05), Vector3(.2, .9, .2), Vector3(25, 0, 0)], ["cyl", "b9c0d6", Vector3(.4, .9, 1.05), Vector3(.2, .8, .2), Vector3(25, 0, 0)]]},
		"kettle": {"name": "Kettle", "s": [-1, 1, 0], "m": [["ball", "e0453d", Vector3(0, .85, 1.1), Vector3(.65, .55, .6)], ["ring", "3a3550", Vector3(0, 1.1, 1.1), Vector3(.4, .09, .4), Vector3(90, 0, 0)]]},
		"hamster": {"name": "Hamster Wheel", "s": [0, -1, 1], "m": [["ring", "ff8a1f", Vector3(0, .9, 1.15), Vector3(.8, .14, .8), Vector3(0, 0, 90)], ["ball", "d99a55", Vector3(0, .72, 1.15), Vector3(.3, .28, .36)], ["ball", "221a33", Vector3(.1, .78, 1.0), Vector3(.06, .06, .06)], ["ball", "221a33", Vector3(-.1, .78, 1.0), Vector3(.06, .06, .06)]]},
	},
	"flag": {
		"none": {"name": "No Flag", "m": []},
		"pennant": {"name": "Pennant", "m": [["cyl", "b9c0d6", Vector3(.6, 1.3, .8), Vector3(.06, 1.6, .06)], ["cone", "B", Vector3(.6, 1.9, 1.1), Vector3(.06, .6, .4), Vector3(90, 0, 0), .05]]},
		"sock": {"name": "Lost Sock", "m": [["cyl", "b9c0d6", Vector3(.6, 1.3, .8), Vector3(.06, 1.6, .06)], ["cyl", "ffffff", Vector3(.6, 1.85, .95), Vector3(.2, .45, .2)], ["ball", "ff5d5d", Vector3(.6, 1.62, 1.08), Vector3(.2, .2, .42)]]},
		"balloon": {"name": "Balloon", "m": [["cyl", "ffffff", Vector3(.6, 1.4, .8), Vector3(.03, 1.4, .03)], ["ball", "ff3b54", Vector3(.6, 2.3, .8), Vector3(.55, .65, .55)]]},
		"fishbone": {"name": "Fish Bone", "m": [["cyl", "b9c0d6", Vector3(.6, 1.3, .8), Vector3(.06, 1.6, .06)], ["cyl", "ffffff", Vector3(.6, 1.9, 1.0), Vector3(.07, .7, .07), Vector3(90, 0, 0)], ["ball", "ffffff", Vector3(.6, 1.9, .65), Vector3(.1, .28, .28)], ["box", "ffffff", Vector3(.6, 1.9, 1.0), Vector3(.06, .3, .06)], ["box", "ffffff", Vector3(.6, 1.9, 1.15), Vector3(.06, .22, .06)]]},
	},
	"lights": {
		"round": {"name": "Round Lights", "m": [["ball", "*fff2a8", Vector3(.48, .6, -1.0), Vector3(.28, .28, .18)], ["ball", "*fff2a8", Vector3(-.48, .6, -1.0), Vector3(.28, .28, .18)]]},
		"eyes": {"name": "Googly Lights", "m": [["ball", "ffffff", Vector3(.36, .8, -.98), Vector3(.42, .42, .3)], ["ball", "ffffff", Vector3(-.36, .8, -.98), Vector3(.42, .42, .3)], ["ball", "221a33", Vector3(.3, .76, -1.1), Vector3(.18, .2, .12)], ["ball", "221a33", Vector3(-.4, .84, -1.1), Vector3(.18, .2, .12)]]},
		"bar": {"name": "Light Bar", "m": [["box", "*7fe8ff", Vector3(0, .66, -1.04), Vector3(1.2, .16, .14)]]},
		"lantern": {"name": "Lantern", "m": [["cyl", "3a3550", Vector3(0, .8, -1.1), Vector3(.3, .5, .3)], ["ball", "*ffb52e", Vector3(0, .8, -1.1), Vector3(.36, .32, .36)]]},
	},
}
const PATTERNS := ["Plain", "Racing stripe", "Checkers", "Dots", "Flames", "Candy"]
const STICKERS := ["", "8", "BONK", "OOPS", "WIDE LOAD", "MOM'S CAR", "HONK IF LOST", "FRAGILE"]
const PAINTS := ["ff3b54", "ff8a1f", "ffd21f", "8ee02f", "35c94a", "1fd6d0", "2f8cff", "5b5bff", "b45cff", "ff7ac8", "ffffff", "8a90ab", "3a3550", "c98a4b", "ffd0a8", "8a5a3c"]
const GLOWS := ["None", "Steady", "Pulse", "Rainbow"]

# ---------------------------------------------------------------- characters
## Head recipes are centred on the head. eye = [half spacing, height, forward, size].
const CHAR := {
	"kind": {
		"human": {"name": "Human", "skin": "ffd0a8", "eye": [.15, .04, -.33, .24], "m": [["ball", "A", Vector3.ZERO, Vector3(.8, .76, .74)], ["ball", "A", Vector3(0, -.08, -.38), Vector3(.14, .12, .14)], ["ball", "A", Vector3(.4, -.02, 0), Vector3(.14, .2, .16)], ["ball", "A", Vector3(-.4, -.02, 0), Vector3(.14, .2, .16)]]},
		"frog": {"name": "Frog", "skin": "6ed13c", "eye": [.24, .36, -.12, .32], "m": [["ball", "A", Vector3.ZERO, Vector3(.95, .66, .78)], ["ball", "A", Vector3(.24, .32, 0), Vector3(.38, .36, .36)], ["ball", "A", Vector3(-.24, .32, 0), Vector3(.38, .36, .36)], ["ball", "d8f5a0", Vector3(0, -.16, -.12), Vector3(.8, .3, .6)]]},
		"pigeon": {"name": "Pigeon", "skin": "8a93b8", "eye": [.22, .08, -.26, .26], "m": [["ball", "A", Vector3.ZERO, Vector3(.68, .76, .7)], ["ring", "5fd0a0", Vector3(0, -.34, 0), Vector3(.62, .16, .62)], ["cone", "ff9a3d", Vector3(0, -.03, -.46), Vector3(.2, .34, .18), Vector3(-90, 0, 0), .1], ["ball", "ffffff", Vector3(0, .06, -.36), Vector3(.18, .12, .12)]]},
		"robot": {"name": "Robot", "skin": "a9b8d8", "eye": [.17, .03, -.33, .25], "m": [["box", "A", Vector3.ZERO, Vector3(.8, .68, .66), Vector3.ZERO, .4], ["cyl", "8a90ab", Vector3(0, .42, 0), Vector3(.06, .3, .06)], ["ball", "*ff5d5d", Vector3(0, .6, 0), Vector3(.17, .17, .17)], ["cyl", "ffc23d", Vector3(.43, 0, 0), Vector3(.24, .1, .24), Vector3(0, 0, 90)], ["cyl", "ffc23d", Vector3(-.43, 0, 0), Vector3(.24, .1, .24), Vector3(0, 0, 90)]]},
		"potato": {"name": "Potato", "skin": "c9995e", "eye": [.15, .1, -.3, .24], "m": [["ball", "A", Vector3(0, .05, 0), Vector3(.74, 1.0, .7)], ["ball", "a67740", Vector3(.22, .32, -.22), Vector3(.1, .08, .08)], ["ball", "a67740", Vector3(-.26, -.16, -.2), Vector3(.1, .08, .08)], ["ball", "8ee02f", Vector3(.08, .56, 0), Vector3(.1, .2, .1), Vector3(0, 0, -25)]]},
		"bear": {"name": "Teddy Bear", "skin": "b5783f", "eye": [.16, .08, -.33, .2], "m": [["ball", "A", Vector3.ZERO, Vector3(.84, .76, .76)], ["ball", "A", Vector3(.3, .34, 0), Vector3(.3, .3, .18)], ["ball", "A", Vector3(-.3, .34, 0), Vector3(.3, .3, .18)], ["ball", "f0cf9a", Vector3(.3, .34, -.06), Vector3(.17, .17, .1)], ["ball", "f0cf9a", Vector3(-.3, .34, -.06), Vector3(.17, .17, .1)], ["ball", "f0cf9a", Vector3(0, -.12, -.32), Vector3(.36, .28, .26)], ["ball", "3a2518", Vector3(0, -.05, -.45), Vector3(.14, .1, .08)]]},
		"skeleton": {"name": "Skeleton", "skin": "f5f2e6", "eye": [.17, .03, -.31, .2], "m": [["ball", "A", Vector3(0, .06, 0), Vector3(.8, .7, .74)], ["box", "A", Vector3(0, -.27, -.08), Vector3(.46, .24, .46)], ["ball", "3a3550", Vector3(.17, .03, -.3), Vector3(.3, .32, .14)], ["ball", "3a3550", Vector3(-.17, .03, -.3), Vector3(.3, .32, .14)], ["cone", "3a3550", Vector3(0, -.12, -.36), Vector3(.1, .12, .06)]]},
		"trench": {"name": "Something In A Trench Coat", "skin": "3a3550", "eye": [.14, .02, -.26, .24], "m": [["ball", "A", Vector3.ZERO, Vector3(.66, .66, .62)], ["ring", "c9a46a", Vector3(0, -.28, 0), Vector3(.86, .3, .8)], ["ball", "c9a46a", Vector3(.2, -.2, -.34), Vector3(.34, .3, .12), Vector3(0, 0, 25)], ["ball", "c9a46a", Vector3(-.2, -.2, -.34), Vector3(.34, .3, .12), Vector3(0, 0, -25)]]},
	},
	"shape": {"round": {"name": "Round", "scale": Vector3(1.1, 1, 1.1)}, "slim": {"name": "Slim", "scale": Vector3(.8, 1.15, .8)}, "squat": {"name": "Squat", "scale": Vector3(1.3, .8, 1.2)}, "tall": {"name": "Tall", "scale": Vector3(.95, 1.45, .95)}},
	"face": {
		"happy": {"name": "Happy", "lid": 0.0, "m": [["ring", "7a2540", Vector3(0, -.2, -.31), Vector3(.26, .07, .2), Vector3(70, 0, 0)]]},
		"grumpy": {"name": "Grumpy", "lid": .35, "m": [["box", "3a2538", Vector3(.16, .2, -.38), Vector3(.24, .07, .08), Vector3(0, 0, 22)], ["box", "3a2538", Vector3(-.16, .2, -.38), Vector3(.24, .07, .08), Vector3(0, 0, -22)], ["box", "7a2540", Vector3(0, -.22, -.34), Vector3(.2, .05, .06)]]},
		"sleepy": {"name": "Sleepy", "lid": .55, "m": [["ball", "7a2540", Vector3(.05, -.2, -.33), Vector3(.12, .12, .08)]]},
		"wild": {"name": "Wild", "lid": -.35, "m": [["ball", "7a2540", Vector3(0, -.2, -.3), Vector3(.36, .2, .16)], ["ball", "ff7a9a", Vector3(0, -.25, -.36), Vector3(.18, .1, .12)]]},
		"buck": {"name": "Buck Teeth", "lid": .1, "m": [["ball", "7a2540", Vector3(0, -.18, -.33), Vector3(.24, .08, .1)], ["box", "ffffff", Vector3(.045, -.24, -.37), Vector3(.08, .11, .05)], ["box", "ffffff", Vector3(-.045, -.24, -.37), Vector3(.08, .11, .05)]]},
	},
	"hair": {
		"none": {"name": "None", "m": []},
		"mop": {"name": "Mop", "m": [["ball", "C", Vector3(0, .25, .06), Vector3(.86, .46, .8)], ["ball", "C", Vector3(.18, .26, -.28), Vector3(.34, .22, .22)], ["ball", "C", Vector3(-.16, .28, -.28), Vector3(.36, .22, .22)]]},
		"mohawk": {"name": "Mohawk", "m": [["ball", "C", Vector3(0, .42, -.16), Vector3(.14, .36, .3)], ["ball", "C", Vector3(0, .46, .06), Vector3(.14, .42, .3)], ["ball", "C", Vector3(0, .34, .26), Vector3(.14, .36, .3)]]},
		"buns": {"name": "Buns", "m": [["ball", "C", Vector3(0, .22, .1), Vector3(.82, .42, .74)], ["ball", "C", Vector3(.3, .48, .05), Vector3(.32, .32, .32)], ["ball", "C", Vector3(-.3, .48, .05), Vector3(.32, .32, .32)]]},
		"curls": {"name": "Curls", "m": [["ball", "C", Vector3(0, .42, 0), Vector3(.46, .4, .46)], ["ball", "C", Vector3(.3, .3, .05), Vector3(.4, .4, .4)], ["ball", "C", Vector3(-.3, .3, .05), Vector3(.4, .4, .4)], ["ball", "C", Vector3(.36, .05, .15), Vector3(.34, .36, .36)], ["ball", "C", Vector3(-.36, .05, .15), Vector3(.34, .36, .36)], ["ball", "C", Vector3(0, .2, .32), Vector3(.5, .5, .36)]]},
	},
	"clothes": {
		"shirt": {"name": "T-Shirt", "m": [["ball", "B", Vector3(0, .26, 0), Vector3(.56, .6, .48)]]},
		"overalls": {"name": "Overalls", "m": [["ball", "ffffff", Vector3(0, .28, 0), Vector3(.55, .58, .47)], ["ball", "B", Vector3(0, .18, 0), Vector3(.59, .46, .51)], ["box", "B", Vector3(.14, .4, -.17), Vector3(.09, .28, .1)], ["box", "B", Vector3(-.14, .4, -.17), Vector3(.09, .28, .1)]]},
		"suit": {"name": "Suit", "m": [["ball", "B", Vector3(0, .26, 0), Vector3(.58, .6, .5)], ["ball", "ffffff", Vector3(0, .34, -.17), Vector3(.22, .36, .18)], ["ball", "ff3b54", Vector3(0, .28, -.25), Vector3(.09, .28, .08)]]},
		"cape": {"name": "Hero Cape", "m": [["ball", "B", Vector3(0, .26, 0), Vector3(.56, .6, .48)], ["box", "ff3b54", Vector3(0, .24, .3), Vector3(.7, .66, .08), Vector3(-14, 0, 0)], ["ball", "ffd21f", Vector3(0, .34, -.22), Vector3(.2, .18, .08)]]},
	},
	"hat": {
		"none": {"name": "None", "m": []},
		"cap": {"name": "Cap", "m": [["ball", "B", Vector3(0, .3, 0), Vector3(.84, .46, .8)], ["ball", "B", Vector3(0, .26, -.48), Vector3(.54, .1, .48)]]},
		"top": {"name": "Top Hat", "m": [["cyl", "3a3550", Vector3(0, .38, 0), Vector3(.92, .09, .92)], ["cyl", "3a3550", Vector3(0, .66, 0), Vector3(.58, .58, .58)], ["cyl", "B", Vector3(0, .47, 0), Vector3(.61, .13, .61)]]},
		"traffic": {"name": "Traffic Cone", "m": [["cone", "ff8a1f", Vector3(0, .68, 0), Vector3(.6, .8, .6)], ["box", "ff8a1f", Vector3(0, .32, 0), Vector3(.72, .1, .72)], ["cyl", "ffffff", Vector3(0, .66, 0), Vector3(.45, .16, .45)]]},
		"propeller": {"name": "Propeller", "m": [["ball", "ffd21f", Vector3(0, .3, 0), Vector3(.82, .44, .78)], ["cyl", "ff3b54", Vector3(0, .58, 0), Vector3(.08, .2, .08)], ["ball", "2f8cff", Vector3(0, .68, 0), Vector3(.9, .06, .16)]]},
		"crown": {"name": "Paper Crown", "m": [["cyl", "ffc23d", Vector3(0, .42, 0), Vector3(.64, .2, .64)], ["cone", "ffc23d", Vector3(.24, .58, 0), Vector3(.2, .26, .2)], ["cone", "ffc23d", Vector3(-.24, .58, 0), Vector3(.2, .26, .2)], ["cone", "ffc23d", Vector3(0, .58, -.24), Vector3(.2, .26, .2)], ["cone", "ffc23d", Vector3(0, .58, .24), Vector3(.2, .26, .2)]]},
		"egg": {"name": "Fried Egg", "m": [["ball", "ffffff", Vector3(0, .38, 0), Vector3(.95, .14, .88)], ["ball", "ffb52e", Vector3(.04, .46, 0), Vector3(.36, .22, .36)]]},
	},
	"glasses": {
		"none": {"name": "None", "m": []},
		"round": {"name": "Round", "m": [["ring", "3a3550", Vector3(.17, .05, -.44), Vector3(.34, .06, .34), Vector3(90, 0, 0)], ["ring", "3a3550", Vector3(-.17, .05, -.44), Vector3(.34, .06, .34), Vector3(90, 0, 0)]]},
		"star": {"name": "Party", "m": [["ring", "ff7ac8", Vector3(.19, .06, -.44), Vector3(.4, .1, .4), Vector3(90, 0, 0)], ["ring", "7fe8ff", Vector3(-.19, .06, -.44), Vector3(.4, .1, .4), Vector3(90, 0, 0)]]},
		"monocle": {"name": "Monocle", "m": [["ring", "ffc23d", Vector3(.17, .05, -.44), Vector3(.38, .07, .38), Vector3(90, 0, 0)], ["cyl", "ffc23d", Vector3(.36, -.16, -.38), Vector3(.03, .36, .03)]]},
	},
}
const VOICES := {"squeaky": 1.7, "normal": 1.1, "gruff": .75, "haunted": .5}
const HORNS := ["Beep beep", "Ferry", "Clown", "Fanfare", "Duck", "Ambulance", "Slide whistle", "Rude tuba"]
const DANCES := ["Spin", "Bounce", "Floss", "Wave"]
const EMOTES := ["Ha ha!", "Sorry!", "Uh oh!", "Nice one!"]

## The first two of each list are free; the rest unlock three at a time after each finished match.
const FREE := 2


static func stats(d: Dictionary) -> Array:
	var s := [0, 0, 0]
	for slot in ["body", "bumper", "wheels", "engine"]:
		for i in 3:
			s[i] += CART[slot][d[slot]].s[i]
	return s


static func random_design(rng: RandomNumberGenerator) -> Dictionary:
	var pick := func(a: Array) -> Variant: return a[rng.randi() % a.size()]
	var main: String = pick.call(PAINTS.slice(0, 11))
	var second: String = pick.call(PAINTS)
	var d := {"paint": main, "paint2": second, "pattern": rng.randi() % PATTERNS.size(), "sticker": rng.randi() % STICKERS.size(),
		"glow": rng.randi() % GLOWS.size(), "glow_color": second if rng.randf() < .5 else main, "cloth": main, "hair_color": pick.call(PAINTS),
		"voice": pick.call(VOICES.keys()), "horn": rng.randi() % HORNS.size(), "dance": rng.randi() % DANCES.size()}
	for slot: String in CART:
		d[slot] = pick.call(CART[slot].keys())
	for slot: String in CHAR:
		d[slot] = pick.call(CHAR[slot].keys())
	d.skin = CHAR.kind[d.kind].skin if rng.randf() < .7 else pick.call(PAINTS)
	return d


## Network and save input is never trusted: anything unknown is replaced.
static func clean_design(raw: Variant) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var d := random_design(rng)
	if not raw is Dictionary:
		return d
	for k: String in d:
		var v: Variant = raw.get(k)
		if typeof(v) != typeof(d[k]) and not (v is float and d[k] is int):
			continue
		if CART.has(k):
			if CART[k].has(v): d[k] = v
		elif CHAR.has(k):
			if CHAR[k].has(v): d[k] = v
		elif k == "voice":
			if VOICES.has(v): d[k] = v
		elif d[k] is String:
			if PAINTS.has(v) or k == "skin" and Color.html_is_valid(v): d[k] = v
		else:
			d[k] = posmod(int(v), {"pattern": PATTERNS.size(), "sticker": STICKERS.size(), "glow": GLOWS.size(), "horn": HORNS.size(), "dance": DANCES.size()}[k])
	return d
