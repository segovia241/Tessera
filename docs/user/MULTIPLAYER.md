# Multiplayer

Tessera games can be played together: one player hosts, the others join, and everybody walks the
same maps at the same time. Other players are characters on the map. By default players walk
through each other (like the other players in the union rooms and online plazas of the DS games),
so nobody can block a doorway; characters of the game (NPCs) still block players and players still
block them. You can turn this off so players bump into each other like into anyone else (see
Players walking through each other below).

No server is needed. The host's game is the referee: it checks every step. When players block each
other and two of them try to enter the same tile at the same moment, only one gets it.

## What you need in your game

New projects already have it: `maps/start_map.tscn` contains a **Network** node
(`TesseraNetwork`). To add multiplayer to another map, add a `TesseraNetwork` node anywhere in the
map scene. Its settings in the inspector:

| Setting | Meaning |
|---|---|
| **Map** | The map to share. Empty: the map the node is in |
| **Player** | The local player. Empty: the map's first `TesseraPlayer` |
| **Game Id** | Only copies of the same game can play together. Empty: your project's name |
| **Player Name** | The name other players see (up to 24 characters; invisible and control characters are removed) |
| **Player Appearance** | How other players see you: the path of a character sheet in your game, for example `res://assets/characters/hero_red.png`. Empty: they use their **Remote Sheet** |
| **Max Players** | How many people fit in one session, the host included (default 8) |
| **Port** | The network port for direct connections (default 47800) |
| **Use Upnp** | Ask the host's router to open the port automatically |
| **Players Pass Through Mode** | **Project Setting** (default): follow the project setting below. **On** or **Off**: override it for sessions this game hosts |
| **Shared Maps** | If your game has several maps, list the other map scenes here (on every map's Network node) so players can be on different maps at once. The host refuses maps that are not listed |
| **Remote Sheet** | How other players look when they have no **Player Appearance** (or it is not in your copy of the game). Empty: the same sheet as your player |
| **Command Line** | Allow hosting and joining from the command line (see below) |
| **Separate Games** | Each player plays their own game and the others are ghosts in it (on by default; see "What is shared") |
| **Announce On Lan** | While hosting with a direct connection, let games on the same Wi-Fi find the room without typing its address (on by default) |

Everyone must play the same version of the game: a different game id or an older Tessera version is
refused with a message.

## Players walking through each other

The project setting **tessera/multiplayer/players_pass_through** (Project Settings > General, with
Advanced Settings on, section Tessera > Multiplayer) is on in new projects, and also when the
setting is missing. While it is on:

- A player can walk onto, through and stand on the same tile as other players, from any side, also
  while they are stepping or landing from a ledge jump, and nobody bumps or is sent back.
- Characters of the game (NPCs) are not affected: they still block players, and a player (or
  several players on one tile) still blocks them.
- Facing a tile where another player stands and pressing the interact button still finds that
  player (a character of the game on that tile is found first), for games that add trading or
  battles.
- Players arriving on a map are placed on a free tile when there is one, and only share a tile
  with another player when nothing else is free nearby. They never arrive on a wall, a ledge or
  water (unless they are swimming).
- When two names would overlap, the name tags stack one above the other.

To turn it off, untick the setting: players then block each other like any other character. To
change it only for multiplayer sessions, set **Players Pass Through Mode** on the Network node to
**On** or **Off**. The host decides for everybody: players who join use the host's choice, whatever
their own copy says, and go back to their own setting when they leave.

## Try it on one computer

Export the game, or run it from Godot, twice from a terminal:

```
godot --path my_game -- --host
godot --path my_game -- --join=127.0.0.1 --name=Friend
```

The first window hosts, the second joins it. `--host=48000` and `--join=address:48000` pick another
port. `--look=res://...` dresses that window's player in another character sheet and shows it to the
others; in a Pokémon project the second player can be Rosa:

```
godot --path my_game -- --join=127.0.0.1 --name=Rosa --look=res://assets/bw2/characters/rosa.png
``` This is meant for testing; the menus of your game (or of Tessera) call the same functions.

## Playing on the same network (LAN)

1. The host starts hosting. While it hosts, the room is announced on the local network.
2. The others see the room in their game's room list and join it. In the Pokémon template this is
   the **Connect** screen of the start menu (see below).

If the room does not appear (some guest Wi-Fi networks and phone hotspots block the announcement),
the others join the host's local address instead, for example `192.168.1.20`: the Connect screen
shows it to the host, and it is also in the computer's or phone's network settings.

Nothing else is needed when everybody is on the same Wi-Fi or cable network.

### The Connect screen (Pokémon template)

On a map that has a **Network** node, the start menu (X) has **Connect**:

- **Open a room**: you become the host. The screen shows your room's name, your address and who
  is in the room.
- **Rooms nearby**: the rooms open on the same Wi-Fi, with how many players they have. Choose one
  to join it.
- **Address**: type the host's address with the game's keyboard when the room is not listed.
- **Open an internet room** (when the game has the WebRTC plugin, see "Invite codes"): your room
  gets a code of 6 letters and numbers, for example `K7Q2XM`. Tell it to your friends by voice or
  chat; they press **Code**, type it, and join. Nothing else needs to be copied or sent.
- **Leave**: closes your room, or leaves the one you joined. While joining it reads **Cancel**.

The others see you with your save's name and your character (Nate or Rosa).
The screen is `addons/tessera_pokebw2/screens/link/bw2_link_screen.tscn`: edit it to change how it
looks.

A screen of your own can start on a **hub**, a page of big buttons, as Kuronia's C-Gear does
(`addons/tessera_kuronia/screens/link/kuronia_cgear_screen.tscn`): **Local network** opens a page
with Open a room and the rooms nearby, **Internet** a page with the internet room and Code (greyed
out, with a sentence for the player, in a game without the WebRTC plugin), **Address** asks for the
address. B, or the return button, goes from a page back to the hub; in a room the only way back is
Leave. Set the root's `hub_page`, `lan_page`, `internet_page`, `menu_frame` and the buttons in the
inspector (group Hub); each button's `hint` is the text shown while it is selected.

The screen can be a **panel** that slides in over the map (group Panel: the `panel` node, where it
slides from and how long it takes), and it plays a sound for each action (group Sounds). While it is
open the map stands still: no one walks, no wild Pokémon appears, no battle starts.

A template whose games need internet rooms says `webrtc: true` (Kuronia's does): its new projects get
the WebRTC plugin (`addons/webrtc_native`) when Tessera has it (`tools/build/fetch_webrtc_native.sh`).
A project made before can get it by copying that folder in and opening the project once.

To open the screen from the map in one press, make a scene whose root is a `CanvasLayer` with the
script `TBw2LinkShortcut` and a button in it, and name it in Project Settings
`tessera/link/shortcut_scene`. L (the action **Connect** in the controls menu) or that button then
open the Connect screen wherever the map has a Network node. Kuronia does this with its C-Gear.

## Playing over the internet

There are three ways. The easiest is a room code (Connect screen, above): the host's game and the
friend's find each other through free public message servers (MQTT brokers run by EMQX, HiveMQ and
Eclipse Mosquitto), which only pass on, encrypted, the few messages needed to connect; the game
itself then goes directly between the players. Nobody needs a server of their own or to open a
port. Those servers are public test services without any guarantee: if none can be reached, the
code cannot be found and the game says so. Like invite codes, it needs the WebRTC plugin.

### Direct connection (address and port)

The host starts hosting and its game asks the router to open the port (UPnP). Then:

- If it works, the game reports the host's public address, for example `203.0.113.7:47800`. Send it
  to your friends; they join that address.
- If the router does not allow UPnP, the game says so. Open (forward) UDP port 47800 to the host's
  computer in the router settings, and look up your public address on any "what is my IP" page.
- If the game says the router's address is private (carrier-grade NAT, common on mobile data and
  some internet providers), direct connections from the internet cannot work. Use invite codes.

### Invite codes

Invite codes work behind most routers without opening any port. They use WebRTC, which needs the
free `webrtc-native` plugin: download it from the Godot Asset Library ("WebRTC plugin") or the
godot-webrtc-native releases on GitHub, and put its `webrtc_native` folder (the one with
`webrtc_native.gdextension` and `lib`) in your game's `addons/` folder, so you get
`addons/webrtc_native/webrtc_native.gdextension`. Open the project in Godot once so it notices the
plugin. Exported games include it automatically for each platform; don't exclude that folder in
the export settings. Without it, the game says that invite codes are not available; direct
connections still work. Web exports do not need the plugin.

1. The host creates an invite. After a few seconds a code appears, starting with `T1.`. It is long
   (around 650 to 800 characters); send it by any chat app or the share button.
2. The friend pastes the invite code. Their game answers with its own code: they send it back.
3. The host pastes the answer code. The friend joins.

One invite is for one player: create a new one for each friend. Codes are single-use and only work
while the host keeps the session open. If the code got cut or changed in the chat, the game says
it is not valid; copy it again. Pasting it with extra words or line breaks around it is fine.

A few very strict networks (some offices, schools and mobile carriers) block this kind of direct
link. Then the connection fails with a message; try another network, or a direct connection from
the side that can open a port.

## What is shared

Each player plays their own game (**Separate Games** on the Network node, on by default): the
story, the events, the characters of the map, the items and the trainers are each player's own, as
if they played alone, and the other players are **ghosts** there. A ghost walks through everything
but the map and nothing walks into it: it never stands in the way of a character, a cutscene or a
trainer, never hides you from a trainer, and you never block it. So one player can be in the
middle of an event while the other keeps playing, each going on with their own story. What is
shared is the players themselves:

- Players' positions, steps, turns, runs, jumps and bumps.
- Joining late: you see everybody where they are at that moment.
- Different maps: players on other maps do not block you; you see them when you enter their map.
- Changing maps: going through a warp or walking into a connected map keeps you online. The Network
  node of the new map takes over the session (a map without one gets a copy of the previous map's),
  so give every map the same **Shared Maps** list. In the pokebw2 demo two players can run off to
  Route 102 and Route 104 and meet again in Petalburg.
- Far away players: tested with about 300 ms and 500 ms of round trip and lost packets. You always
  walk without delay on your screen; you see the others about a third of a second late, and nobody is
  pulled back.
- Characters (NPCs), events, items and trainers are each player's own: a character in your game is
  where your story puts it, and the other player may be seen walking through it.

With **Separate Games** off, the world is shared instead: the host moves every character and
everybody sees the same ones; talking to a character stops it and turns it toward that player for
everybody (see "Talking to characters" in `MAPS_AND_COLLISION.md`); an item a player picks up stays,
unseen and not solid, so the others can pick up theirs. Players then block characters and each
other's cutscenes can meet, so use it only for games built around one world.

## Limits

- When the host leaves, the session ends for everybody; each player keeps playing alone.
- A player who does not answer for 10 seconds is dropped.
- Up to 8 players by default (**Max Players** up to 64). Movement uses very little data, but the
  host's connection carries everybody.
- Each player chooses a name and an appearance before joining; they stay the same until the player
  joins again. An appearance only works if the other copies of the game have that sheet too.
- When a player comes into a map from another map, the host puts them on one of the map's entry
  points, if the map has any: add a **Marker2D** on the arrival tile of each door or warp leading
  into the map and put it in the group `tessera_entry` (Node panel > Groups). This keeps a
  modified game from appearing anywhere it likes. Maps without markers accept any arrival tile.
- Everybody must have the same maps: a player whose map the host's game does not have is told so
  ("the host does not have the map ...") and goes back to playing alone. If the host does not send
  the map within 10 seconds, the join fails with a message too.

## The in-game multiplayer menu

New projects also have a **MultiplayerMenu** node (`TesseraMultiplayerMenu`) and a **NameTags**
node (`TesseraNameTags`) in `maps/start_map.tscn`. Add both to any map scene to get the same menu
there; they find the map's **Network** node by themselves.

Players open the menu with the **Multiplayer** button in the top-right corner (it works with touch
and the mouse) or the **−** button: Tab or M on a keyboard, − (Back / Select) on a gamepad, − on the
touch pad (the `multiplayer_menu` game action, see `CONTROLS.md`). **Close** or Escape hides it. While the menu is open the player
stands still; when it is closed it does not take any input from the game.

In the menu:

- **Your name**: the name other players see. The game remembers it for the next time.
- **Direct connection**: **Host** opens the port shown in the **Port** field. While hosting, the menu
  lists this device's addresses (for players on the same network) and the port, and then the
  router's answer: the internet address to send to friends, or why the router did not open the port.
  To join, type the host's address (`192.168.1.20` or `203.0.113.7:47800`) and press **Join**.
- **Invite codes**: **Host with invite codes**, then **Create an invite code** for each friend,
  **Copy** it and send it. Paste the friend's answer code and press **Submit**. A friend presses
  **Join with an invite code**, pastes the invite (**Paste** or the keyboard) and presses **Submit**;
  their game shows an answer code to **Copy** and send back. Without the `webrtc-native` plugin this
  part shows a short explanation instead of the buttons.
- The line under the title says what is happening and, in red, what went wrong.
- **Leave** ends the session (**Cancel** while still connecting). The button in the corner shows
  how many players are in the session.

The name of every other player floats above their character. On **NameTags** you can also show your
own name (**Show Local**), and change the font, the text size, colors and maximum width. The
Pokémon template's maps use the game's small pixel font (`power_green_small.ttf` at 9, its own size,
with a 1 pixel outline); without a **Font** the project's default font is used.

Settings of **MultiplayerMenu**:

| Setting | Meaning |
|---|---|
| **Network** | The network node to use. Empty: the map's first `TesseraNetwork` |
| **Toggle Action** | Input action that opens and closes the menu. If the action does not exist, the M key does |
| **Show Open Button** | Show the corner button (keep it on for touch screens) |
| **Min Font Size** | Smallest text size, in pixels of the game screen |
| **Remember Name** | Save the player's name in `user://tessera_player.cfg` |

The menu fits the game's own resolution: on a small pixel-art screen such as 256x192 the text is 8
pixels tall and buttons stay big enough to tap. It also stays inside the phone's safe area (notches
and rounded corners), in portrait and landscape.
