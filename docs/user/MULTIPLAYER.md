# Multiplayer

Tessera games can be played together: one player hosts, the others join, and everybody walks the
same maps at the same time. Other players are ordinary characters on the map, so you bump into
them like you bump into anyone else.

No server is needed. The host's game is the referee: it checks every step, and when two players try
to enter the same tile at the same moment, only one gets it.

## What you need in your game

New projects already have it: `maps/demo_map.tscn` contains a **Network** node
(`TesseraNetwork`). To add multiplayer to another map, add a `TesseraNetwork` node anywhere in the
map scene. Its settings in the inspector:

| Setting | Meaning |
|---|---|
| **Map** | The map to share. Empty: the map the node is in |
| **Player** | The local player. Empty: the map's first `TesseraPlayer` |
| **Game Id** | Only copies of the same game can play together. Empty: your project's name |
| **Player Name** | The name other players see |
| **Max Players** | How many people fit in one session, the host included (default 8) |
| **Port** | The network port for direct connections (default 47800) |
| **Use Upnp** | Ask the host's router to open the port automatically |
| **Remote Sheet** | How other players look. Empty: the same sheet as your player |
| **Command Line** | Allow hosting and joining from the command line (see below) |

Everyone must play the same version of the game: a different game id or an older Tessera version is
refused with a message.

## Try it on one computer

Export the game, or run it from Godot, twice from a terminal:

```
godot --path my_game -- --host
godot --path my_game -- --join=127.0.0.1 --name=Friend
```

The first window hosts, the second joins it. `--host=48000` and `--join=address:48000` pick another
port. This is meant for testing; the menus of your game (or of Tessera) call the same functions.

## Playing on the same network (LAN)

1. The host starts hosting and tells the others its local address, for example `192.168.1.20`
   (your game's multiplayer menu can show it; it is also in the computer's or phone's network
   settings).
2. The others join that address.

Nothing else is needed when everybody is on the same Wi-Fi or cable network.

## Playing over the internet

There are two ways.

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
free `webrtc-native` plugin: download it from the Godot Asset Library ("WebRTC plugin") and put it
in your game's `addons/webrtc/` folder. Without it, the game says that invite codes are not
available; direct connections still work. Web exports do not need the plugin.

1. The host creates an invite. After a few seconds a code appears, starting with `T1.`. It is long
   (around 700 characters); send it by any chat app or the share button.
2. The friend pastes the invite code. Their game answers with its own code: they send it back.
3. The host pastes the answer code. The friend joins.

One invite is for one player: create a new one for each friend. Codes are single-use and only work
while the host keeps the session open. If the code got cut or changed in the chat, the game says
it is not valid; copy it again. Pasting it with extra words or line breaks around it is fine.

A few very strict networks (some offices, schools and mobile carriers) block this kind of direct
link. Then the connection fails with a message; try another network, or a direct connection from
the side that can open a port.

## What is shared

- Players' positions, steps, turns, runs, jumps and bumps.
- Characters (NPCs) on the map: the host moves them and everybody sees the same.
- Joining late: you see everybody where they are at that moment.
- Different maps: players on other maps do not block you; you see them when you enter their map.

Not shared yet: talking to characters, events, items and anything else your game adds. Each
player's game runs those on its own.

## Limits

- When the host leaves, the session ends for everybody; each player keeps playing alone.
- A player who does not answer for 10 seconds is dropped.
- Up to 8 players by default (**Max Players** up to 64). Movement uses very little data, but the
  host's connection carries everybody.
- All players look the same (**Remote Sheet**).
- Everybody must have the same maps: a player entering a map the host's game does not have waits
  forever.
