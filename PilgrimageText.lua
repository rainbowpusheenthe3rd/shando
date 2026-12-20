-- The Way Home: the pilgrimage's words. Written by make_shando_text.py from the reviewed text
-- (D:\Organiser\wow_addons\the_way_home\review); edit there and regenerate. DRAFT marks a public variant
-- waiting for Luke's review. %NAME% is the player's name, %MOON% tonight's real moon.
local _, ns = ...
local T = {}
ns.PILGRIM_TEXT = T

T.opening = [[
Ironforge. A mountain over your head, the forge roaring, hammers keeping time. No sky down here. The dwarves don't need the moon, so they built a world without her.

Stormwind. Cobbles beneath your feet, sprawling diagonally in every direction, voices raised in chaotic discord barking trade. Grey plumes rising into blue skies. The humans don't need the moon, so they built a wall to the trees.

You've been among the short-lived people a long while. Long enough to start keeping their hours.

Above the stone, the smoke, the streets; the White Lady. %MOON% The other moon over your house is the same. The Moon empties, she fills; she cycles; you only need look up to remember that life is a clockwork made of circles.

Far to the west, a tree the size of a mountain is breathing in the dark. It remembers you. You were very small when you left. There are lessons still waiting for you.

Find somewhere quiet, away from the forge and the market. When you're ready, come home to Moonglade.]]
T.opening_other = [[
Ironforge. A mountain over your head, the forge roaring, hammers keeping time. No sky down here. The dwarves don't need the moon, so they built a world without her.

Stormwind. Cobbles beneath your feet, sprawling diagonally in every direction, voices raised in chaotic discord barking trade. Grey plumes rising into blue skies. The humans don't need the moon, so they built a wall to the trees.

You've been among the short-lived people a long while. Long enough to start keeping their hours.

Above the stone, the smoke, the streets; the White Lady. %MOON% The other moon over your house is the same. The Moon empties, she fills; she cycles; you only need look up to remember that life is a clockwork made of circles.

Far to the west, a tree the size of a mountain is breathing in the dark. It remembers you. You were very small when you left. There are lessons still waiting for you.

Find somewhere quiet, away from the forge and the market. When you're ready, come home to Teldrassil.]]  -- DRAFT
T.moonglade = [[
All stone erodes to forest in the end, young one.

Moonglade. The air changes first: cold water and wet grass, melted ice and shed fur. Soil. Above all, soil; forest, and home.

Lake Elune'ara lies below you, black and still, with the White Lady in it twice, once in the sky and once in the water. That's two circles with the shoreline between them like a mirror's edge.

Nobody needs anything from you. The druids of Nighthaven have kept this valley for ten thousand years, and they've kept it the same way: by leaving it alone and treading with care.

Walk down to the water. Let the tea warm your hands while the lake keeps the moon.

When you're ready, go to Nighthaven and find Silva Fil'naveth. Her hippogryph flies only one way.]]
T.places = {
    ["Rut'theran Village"] = [[
Rut'theran. The roots of Teldrassil come down to the sea here, and the sea goes quiet for them.

Look up. The tree goes on further than your eyes do. Everyone you came from once passed under these roots.

The portal will take you up.]],
    ["Darnassus"] = [[
Darnassus. Lanterns in the branches, water everywhere, nobody in a hurry.

Go to the Temple of the Moon.]],
    ["The Oracle Glade"] = [[
The Oracle Glade. The oldest listening place on the island. Nobody comes here in a hurry, and nobody leaves the same.]],
    ["Shadowglen"] = [[
Shadowglen. The light is softer here. It always was.

You were very small the last time you stood under these branches.

Go up into Aldrassil.]],
}
T.temple = [[
The Temple of the Moon. Light comes down through the open roof and lands in the well, as it has every night for longer than this city has stood.

The vigil: stand in the water with full mana. Give it all away as healing, on yourself or anyone. No forms, no drink.

Empty yourself the way she empties every month. Then wait.]]
T.temple_other = [[
The Temple of the Moon. Light comes down through the open roof and lands in the well, as it has every night for longer than this city has stood.

The vigil: stand in the water, and stay. Nothing to fight, nothing to fix, nowhere to be.

Let the light do the giving tonight. Then wait.]]  -- DRAFT
T.letters = {
    well = { from = "The White Lady", text = [[
%NAME%,

You did what I do.

Every month I give my light away, a little each night, until there is nothing of me left in the sky. And every month someone below looks up at the dark and thinks I have gone.

I have never gone. Emptying is not ending. It is the half of the circle that makes room.

You will lose things, little one. You already have. Time teaches: nothing given in love is lost. It comes back as light you did not know you were standing in...

All fades. I shall return.

Go to the glade the oracles kept. Walk there.

Elune-adore,
the White Lady]] },
    oracle = { from = "The Oracle Tree", text = [[
Young one,

I am old enough to see a little way down the river of time.

You came on foot, so I will tell you what I see.

I see the moon fill and empty more times than there are leaves on this island.
I see the deer you passed tonight, and her fawn, and her fawn's fawn.
I see you, older, somewhere far from here, remembering this glade.

Nothing stays. Not the leaf, not the deer, not the night. That is the fear every living thing carries, and it is a true one.

Yet, listen: the leaf that falls feeds the root. The night ends in a dawn. Love does not stay; it keeps returning, in new shapes, to whoever is still enough to notice.

Fear and love are both holding on. Love allows you to let go.

Go east, to where you began.

the Oracle Tree]] },
    aldrassil = { from = "Aldrassil", text = [[
My little one,

I held you, once, while you slept in my branches. You were curled in the moss by the window with the moonlight on your face.

You won't remember me. I want you to know something you could not know then:

You were loved before you could remember being loved. It was real even though you cannot recall it. It is in you anyway, the way the moonlight is in the well.

Love, freely given, shaped the shape you grew into.

Every time you stop for a flower, every time you heal someone who didn't ask, I am with you.

When you are grown and far away among stone and strangers, I hope one night you come back here and stand still under my canopy. I will still be here. I remember you both, my roots branching forwards in time and earth.

Remember your roots, but reach for the sky. Look up.

Aldrassil]] },
}
T.ending = {
    [[
The first water you ever carried for anyone came from this well. A small jade phial, and Tenaron Stormgrip waiting at the top of the tree.]],
    [[
You carried it carefully. You still carry the memory of its light.]],
}
-- Elune speaks this herself (sounds\pilgrimage\elune_home.mp3); Luke, 20 Dec 2026
T.home = "Home is not somewhere you return to. It is a light you carry with you."
