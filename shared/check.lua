-- Looks at config.lua once, on both sides. What cannot work is named in the server console and left out.
local function wrong(text, ...)
    if IsDuplicityVersion() then print(('^3config.lua: ' .. text .. '^0'):format(...)) end
end

local function number(key, low, high, default, whole)
    local n = Config[key]
    if type(n) == 'number' and n >= low and n <= high then
        Config[key] = whole and math.floor(n) or n + 0.0
    else
        if n ~= nil then wrong('%s = %s does not work, %s is used.', key, tostring(n), default) end
        Config[key] = default
    end
end
number('Range', 3, 200, 30.0)
number('Loudness', 0, 1, 0.8)
number('AtOnce', 1, 8, 3, true)
number('PerPlayer', 1, 20, 1, true)
number('PerServer', 1, 500, 40, true)
number('KeepMinutes', 0, 1440, 0)

--- A word without slash and blanks, or false
local function word(t, key, default, name)
    if t[key] == false then return end
    if type(t[key]) ~= 'string' or not t[key]:match('^[^%s/]+$') then
        if t[key] ~= nil then wrong('%s = %s does not work, "%s" is used.', name or key, tostring(t[key]), default) end
        t[key] = default
    end
end
word(Config, 'Command', 'boombox')
word(Config, 'VolumeCommand', 'boomboxvolume')
word(Config, 'MuteCommand', 'boomboxmute')
word(Config, 'Item', 'boombox')
word(Config, 'Prop', 'prop_boombox_01')
word(Config, 'Locale', 'auto')
if type(Config.Keys) ~= 'table' then Config.Keys = {} end
word(Config.Keys, 'near', 'E', 'Keys.near')
word(Config.Keys, 'hand', 'G', 'Keys.hand')
if not Config.Prop then Config.Prop = 'prop_boombox_01' end
if not Config.Locale then Config.Locale = 'auto' end
if type(Config.StaffJobs) ~= 'table' then Config.StaffJobs = {} end

local tapes, seen = {}, {}
for _, id in ipairs(type(Config.Tapes) == 'table' and Config.Tapes or { 'porch', 'corner', 'patio', 'rain', 'snow', 'harbour', 'drive', 'block' }) do
    if not Tapes[id] then wrong('Tapes: there is no tape "%s".', tostring(id)) elseif not seen[id] then tapes[#tapes + 1], seen[id] = id, true end
end
Config.Tapes = tapes

local stations = {}
for i, s in ipairs(type(Config.Stations) == 'table' and Config.Stations or {}) do
    local url = type(s) == 'table' and Address.Check(s.url, nil, 500, true)
    if url and type(s.name) == 'string' and s.name:match('%S') then
        local name = s.name:gsub('%c', ' ')
        stations[#stations + 1] = { name = utf8.len(name) and name:sub(1, (utf8.offset(name, 41) or #name + 1) - 1) or name:gsub('[^ -~]', ''):sub(1, 40), url = url }
    else
        wrong('Stations: number %d is left out. It needs a name and an address that begins with https:// and has a public host name.', i)
    end
end
Config.Stations = stations

local links = type(Config.Links) == 'table' and Config.Links or {}
local hosts = {}
for _, h in ipairs(type(links.hosts) == 'table' and links.hosts or {}) do
    local host = Address.Host(h)
    if host then hosts[host] = true else wrong('Links.hosts: "%s" is no host name. Write it like files.example.com.', tostring(h)) end
end
local max = type(links.maxLength) == 'number' and links.maxLength >= 20 and links.maxLength <= 1000 and math.floor(links.maxLength) or 300
Config.Links = { enabled = links.enabled == true and next(hosts) ~= nil, hosts = hosts, maxLength = max }
if links.enabled == true and not next(hosts) then wrong('Links are on but no host is allowed. Links stay off.') end
