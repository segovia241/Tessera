# NPC movement

A TesseraActor moves on its own according to its **Movement** option (inspector group Movement).
The kinds reproduce the NPC movement of Pokémon Black 2 and White 2: the same waits, the same turn
orders and the same reactions to walls and to the walk area. The inspector shows only the options
the chosen kind uses. Placing actors and the other options are described in
[MAPS_AND_COLLISION.md](MAPS_AND_COLLISION.md).

Times below are in seconds; the game decides at 30 steps per second, like the original.

## Walk Area

**Walk Area** is how far the character may go from its starting cell: `x` horizontally, `y`
vertically. `-1` means no limit and `0` means it never leaves its starting row or column on that
axis. Back and forth and Patrol use the edge of the Walk Area to know where to turn, so give them
one.

## Kinds

**Face**: stands still, facing **Facing**.

**Look around**: stands still and, every 0.53, 1.07, 1.6 or 2.13 seconds (picked at random), faces
a random direction among **Directions**. It may pick the direction it already faces. Any two, three
or four directions work; each combination uses the matching table of the original game.

**Wander**: waits the same random 0.53 to 2.13 seconds, faces a random direction among
**Directions** and walks one cell that way. If the cell is taken (wall, character, Walk Area edge)
it only turns, then waits again. The wait starts after the step ends. With **Bump** on it walks into
walls and through characters and stops only at the Walk Area edge, like a special NPC of the
original game; leave it off unless that is what you want.

**Back and forth**: walks in its starting direction (the first letter of **Route**, or **Facing**)
until the edge of its Walk Area, turns back, walks home, turns again and repeats, without pausing.
It never goes past its starting cell on the other side. If anything but the Walk Area edge is in
the way (a wall, a character), it walks in place facing it until the way is free.

**Rotate**: turns a quarter turn every 0.77 seconds, clockwise (down, left, up, right) or
counterclockwise when **Clockwise** is off.

**Swing**: turns like Rotate, clockwise; each time it is back to its starting direction it changes
the way it turns, so it goes a full circle one way and then a full circle the other way.

**Patrol**: walks one of the original game's routes, chosen in **Patrol**. A route has four
directions: the character walks the first until the Walk Area edge, then the second until the edge,
then the third until it is back in its starting column (or row), then the fourth until it is home,
and starts over. For example *Down Left Right Up* with a Walk Area of 2 by 2 walks two cells down,
two left, back right to its column and back up home. The *Loop* routes behave the same way with
directions that go around a loop. Something in the way makes it walk in place until the way is
free. Some routes only make sense with a Walk Area of 0 on one axis, as in the original.

**Route**: a Tessera addition. Walks the steps written in **Route** (letters U, D, L, R) in a loop,
waiting while the next cell is taken.

**Speed** sets the walking speed of Wander, Back and forth, Patrol and Route. The original game
walks all of them at Walk.

## Randomness and multiplayer

Look around and Wander use the original game's random number formula, but each character has its
own sequence, started from the map's **World Seed**, its Actor Id and its cell. The same map
therefore plays the same way every time and for every player in a multiplayer game (the host moves
the NPCs and the others see the result).

## Not available yet

These parts of the original NPC movement are not in Tessera yet: trainers that turn toward or
react to a running player, NPCs that move or turn when you press B near them, partners that follow
the player or another trainer, NPCs hidden under leaves or sand, NPCs that walk along walls, and
NPCs on curved paths (rails).
