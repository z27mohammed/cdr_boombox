# cdr_boombox: free FiveM boombox script for Qbox, QBCore and ESX

Put a boombox on the street and everybody nearby hears it, louder when they come closer, from the side where it stands. It brings its own music: eight endless tapes, written and played by the script itself. No recordings and no known songs.

<p><img src=".github/media/interface.jpg" width="49%" alt="FiveM boombox script: yellow boombox with a turning cassette, eight tapes and big keys"> <img src=".github/media/radio.jpg" width="49%" alt="FiveM boombox with web radio stations and a dial"></p>
<p><img src=".github/media/arabic.jpg" width="49%" alt="FiveM boombox in Arabic, right to left"></p>

*UI renders: the real interface on backgrounds we drew.*

> **v1.0.0, free.** Made by Cedar Scripts. Support, feedback and bug reports: https://discord.gg/N7MJxzhPAS

**[▶ Hear it in your browser](https://z27mohammed.github.io/cedar-demos/boombox/)**

- **Frameworks:** Qbox, QBCore, ESX (auto-detected), or none
- **Languages:** English, Italiano, العربية, Deutsch, Français, Español, Português (Brasil), Türkçe, Polski, Nederlands. Better wording? Tell us on [Discord](https://discord.gg/N7MJxzhPAS)
- **Dependencies:** none. ox_target is used when it runs
- **License:** MIT, free

## Features
- **Eight tapes of original music:** slow evening, street funk, rumba, lo-fi, holidays, dub, synths, house. Every song is new, made from a number while it plays. The tape never ends, and everybody hears the same bar, also who comes later
- **Web radio:** the stations you put into `config.lua`
- **Links by players:** off as delivered. When on, only from hosts you list, checked on the server
- **Put it down, carry it, drive with it:** see-through preview, in the hand while it plays, and it plays on when its owner gets into a car
- **Real hearing:** distance, left and right, duller behind walls and in closed cars, the three nearest boxes at most, quiet in the pause menu
- **Each player sets** his own volume with `/boomboxvolume 0-100` and silence with `/boomboxmute`, saved on his PC
- **The owner decides** whether only he or everybody nearby may use it. Police and staff can open any box of a player near them and switch it off, also one in a hand or in a car
- No loop while no box is around, 285 KB, fonts are inside the script

**For streamers:** the music of the tapes is original work by us and under the MIT license like the script, so you may use it in videos and streams.

## Install the FiveM boombox
**[Download cdr_boombox.zip](https://github.com/z27mohammed/cdr_boombox/releases/latest/download/cdr_boombox.zip)** and unpack it.

1. Drop `cdr_boombox` in your resources and add to server.cfg, below your framework, inventory and ox_target:
```cfg
ensure cdr_boombox
add_ace group.admin cdr_boombox.admin allow
```
2. Add the item (not needed without a framework). Copy `images/boombox.png` to the pictures of your inventory.
3. Language: `setr ox:locale "en"` (or `it`, `ar`, `de`, `fr`, `es`, `pt-br`, `tr`, `pl`, `nl`) in server.cfg. Without that line every player gets the language of his game.

### Boombox item for ox_inventory (Qbox, ESX)
Picture: `ox_inventory/web/images/`. In `ox_inventory/data/items.lua`:
```lua
['boombox'] = { label = 'Boombox', weight = 3000, stack = false, close = true, description = 'Music for the whole street' },
```

### Boombox item for qb-inventory (QBCore)
Picture: `qb-inventory/html/images/`. In `qb-core/shared/items.lua`:
```lua
boombox = { name = 'boombox', label = 'Boombox', weight = 3000, type = 'item', image = 'boombox.png', unique = true, useable = true, shouldClose = true, description = 'Music for the whole street' },
```

### ESX without ox_inventory
```sql
INSERT INTO items (name, label, weight) VALUES ('boombox', 'Boombox', 3);
```

The item stays in the inventory while the box is out. So a crash or a restart can't lose it. It also means: whoever gets the item from a player can put down a box of his own, while the first one still stands.

## How players use it
| | |
|---|---|
| Use the item, or `/boombox` | puts a box down. Mouse wheel turns it, Enter confirms, Backspace cancels. With a box in the hand or in front of you it opens that one |
| `/boombox pack` | packs up your own box, wherever it is |
| `E`, or ox_target | opens a box nearby. With ox_target the key is only for a box in a hand or in a car |
| `G` | opens the box in your hand |
| `/boomboxvolume 40` | how loud you hear all boxes |
| `/boomboxmute` | silence, only for you |

Both keys can be changed by every player in Settings > Key Bindings > FiveM. The interface works with the mouse and completely with the keyboard.

## Add web radio stations
```lua
Config.Stations = {
    { name = 'Radio Example', url = 'https://stream.example.com/live.mp3' },
}
```
**You need the right to play a station on your server.** Many stations allow listening at home only, so ask them. That is why none is preset.

**How to find the address:** many stations show it on their page under "stream" or "how to listen". Otherwise open the station's web player, press F12, choose Network and Media, press play: the line that keeps growing is the stream. Open the address in a new tab. If it plays there with nothing but a small player, it works here.

- The address has to begin with `https://` and lead to the sound itself. A port is fine: `https://stream.example.com:8443/live.mp3`. A `.pls` or `.m3u` file is only a list: open it in a text editor and take the address inside.
- mp3 and ogg are safe. aac works only if the browser inside the game can play it. HLS (`.m3u8`) does not work.
- **The host of a station sees the IP address** of every player who hears it.
- `config.lua` is in the game of every player, and with it all addresses in it. So take none with a password or a key.
- Stations come with a delay of some seconds that differs from player to player. Our own tapes are in step for everybody.

## Links by players
Off as delivered. To allow them:
```lua
Config.Links = { enabled = true, hosts = { 'files.example.com' }, maxLength = 300 }
```
**Before you switch this on:** a link makes the game of everybody nearby load the file from that host, and **the host sees the IP address of every one of them**. So list only hosts you trust, best your own.

- Host names count exactly: `example.com` does not allow `files.example.com`.
- The server checks every link: https, host on the list, no other port, no IP address, length. Nothing else reaches a player.
- With links on, the browser itself loads sound only from your list and your stations, also when a host sends it on to another one. If a station falls silent then, it may do that: open its address in your browser, press F12, choose Network and look which host the sound comes from in the end. Add that one to `hosts`. The F8 console says that something was stopped, but not where it was sent on to: browsers keep that secret.
- Sound from other hosts gets louder and softer with distance, but has no left and right.

**No YouTube and no Twitch.** Their terms do not allow playing the sound without the picture.

## Config
| Setting | What it does |
|---|---|
| `Item` | name of the item, `false` = nobody needs one |
| `Command`, `VolumeCommand`, `MuteCommand`, `Keys` | names and default keys, `false` = off |
| `Range`, `Loudness`, `AtOnce`, `Walls` | how far, how loud, how many at once, duller behind walls |
| `PerPlayer`, `PerServer` | how many boxes at a time |
| `KeepMinutes` | how long a box stays after its owner has left. He gets it back when he returns in time |
| `StaffJobs` | jobs that may switch off and remove any box. The ace `cdr_boombox.admin` may too |
| `Tapes` | which tapes are on the shelf, in which order |
| `Stations`, `Links` | see above |
| `Prop` | the model |

## For developers
Server exports, for a club, a market or a barber. Such a box belongs to your script: only it can remove the box, staff can't. It counts for no limit and goes when your script stops.
```lua
local id = exports.cdr_boombox:Create(vec3(127.0, -1284.0, 29.3), { volume = 80, range = 25.0 })
-- a vector4 works too, its w is the heading. Also: heading, bucket, model = false (sound without a box), access = 'near' (players may use it)
exports.cdr_boombox:Play(id, { tape = 'block' })    -- porch corner patio rain snow harbour drive block
exports.cdr_boombox:Play(id, { station = 1 })       -- number in Config.Stations
exports.cdr_boombox:Play(id, { url = 'https://files.example.com/a.mp3' })  -- the host has to be in Config.Links.hosts
exports.cdr_boombox:Stop(id)
exports.cdr_boombox:Remove(id)
```
`range` can be smaller than `Config.Range`, not larger. If cdr_boombox restarts, create your boxes again.

Server event: `cdr_boombox:changed` (id, kind, name), kind = `'tape'`, `'station'`, `'link'` or nil for silence.

## Troubleshooting
- **Nobody hears anything:** OneSync has to be on, the server must know where players are.
- **"You have no boombox with you":** the item is missing, or its name differs from `Config.Item`.
- **A station shows "No answer":** open its address in a browser. If it plays there, see the notes about formats and hosts above.
- **"config.lua: ..." in the server console:** that entry can't work and is left out, everything else runs.
- **"This game version can't show the boombox":** the model in `Config.Prop` does not exist in your game build, so nobody can put a box down. The F8 console names it.

## Support
Discord: https://discord.gg/N7MJxzhPAS (#support, #bug-reports). English, Italiano, العربية.

## More from Cedar Scripts
**Want players to make the music themselves? Free:** [cdr_busking](https://github.com/z27mohammed/cdr_busking), street busking with a rhythm game. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/busking/)**

**Want bands on your streets?** [Busking Pro](https://cedarscripts.gumroad.com/l/cdr-busking-pro) (€7.99) adds bands, six hand-made songs, player levels and a leaderboard. For a whole street of things to do: [Cedar Arcade](https://cedar-scripts.tebex.store/package/7930388) (€24.99 plus VAT), eight original games on cabinets. **[Play two of them](https://z27mohammed.github.io/cedar-demos/arcade/)** · [Activity Pack](https://cedarscripts.gumroad.com/l/cdr-activity-pack), both and two jobs, €49.99.

- **Free:** [cdr_chess](https://github.com/z27mohammed/cdr_chess), chess at a table, others can watch live. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/chess/)**
- **Free:** [cdr_chat](https://github.com/z27mohammed/cdr_chat), a chat theme with three looks and /me /do /ooc. **[Try it in your browser](https://z27mohammed.github.io/cedar-demos/chat/)**
- **Free:** [cdr_hud](https://github.com/z27mohammed/cdr_hud), a clean HUD. **[Drive with it in your browser](https://z27mohammed.github.io/cedar-demos/hud/)**
- **Free:** [cdr_deathscreen](https://github.com/z27mohammed/cdr_deathscreen), a death screen with medic call. **[Try it in your browser](https://z27mohammed.github.io/cedar-demos/deathscreen/)**
- **Free:** [cdr_pocket](https://github.com/z27mohammed/cdr_pocket), a phone game for LB Phone and sd-phone. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/pocket/)**
- **Free:** [cdr_skyline](https://github.com/z27mohammed/cdr_skyline), an arcade cabinet game with leaderboards. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/skyline/)**
- **Free:** [cdr_fireworks](https://github.com/z27mohammed/cdr_fireworks), firework show designer. **[Try it in your browser](https://z27mohammed.github.io/cedar-demos/fireworks/)**
- **Free:** [cdr_loading](https://github.com/z27mohammed/cdr_loading), a loading screen you can play. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/loading/)**

**All demos on one road:** [scroll to drive past every script](https://z27mohammed.github.io/cedar-demos/).

Changelog: [CHANGELOG.md](CHANGELOG.md)

License: MIT, the music too. The fonts Rubik and Covered By Your Grace are under the SIL Open Font License, see `web/fonts/`.
