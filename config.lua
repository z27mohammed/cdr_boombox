Config = {}

Config.Locale = 'auto'              -- 'auto' = ox:locale of the server, else the language of the player's game. Or 'en', 'it', 'ar', 'de', 'fr', 'es', 'pt-br', 'tr', 'pl', 'nl'

-- With Qbox, QBCore or ESX a player needs this item to put a box down. It stays in his inventory, so no crash can lose it.
Config.Item = 'boombox'             -- false = nobody needs an item
Config.Command = 'boombox'          -- puts a box down, or opens the one in the hand or in front of the player. false = no command
Config.VolumeCommand = 'boomboxvolume'  -- /boomboxvolume 0-100: how loud this player hears all boxes
Config.MuteCommand = 'boomboxmute'      -- /boomboxmute: silence, for this player only

-- Default keys. Every player can change them in the game: Settings > Key Bindings > FiveM
Config.Keys = { near = 'E', hand = 'G' }    -- near: open a box (with ox_target only one it can't show: in a hand, in a car), hand: open the box he carries
Config.Target = 'auto'              -- 'auto' = ox_target when it runs, else the key. 'key' = always the key

Config.Prop = 'prop_boombox_01'
Config.Range = 30.0                 -- metres. Nothing is heard beyond
Config.Loudness = 0.8               -- 0 to 1, for everybody
Config.AtOnce = 3                   -- so many boxes one player hears at the same time, the nearest first
Config.Walls = true                 -- duller behind walls and in closed cars

Config.PerPlayer = 1                -- boxes of one player at a time
Config.PerServer = 40
Config.KeepMinutes = 0              -- how long a box stays when its owner has left the server. 0 = it is gone at once
Config.StaffJobs = { 'police' }     -- these jobs may switch any box off. So may everybody with the ace cdr_boombox.admin

-- The built-in tapes, in the order of the shelf. Remove the ones you don't want.
Config.Tapes = { 'porch', 'corner', 'patio', 'rain', 'snow', 'harbour', 'drive', 'block' }

-- Web radio. You need the right to play a station on your server: ask it. https only, mp3 or ogg. The README says how to find the address.
-- The host of a station sees the IP address of everybody who hears it. And this file is in the game of every player: no address with a password or key in it.
Config.Stations = {
    -- { name = 'Radio Example', url = 'https://stream.example.com/live.mp3' },
}

-- Links that players paste. Off as delivered. A link makes every player who hears it load the file from that host, and the host
-- sees their IP addresses. So allow only hosts you trust.
Config.Links = {
    enabled = false,
    hosts = {},                     -- exact names, for example { 'files.example.com' }
    maxLength = 300,
}
