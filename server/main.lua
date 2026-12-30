local REACH = 3.5       -- metres: so near a player has to be to use a box (his game says 2.5, the rest is for slow connections)
local THROW = 6.0       -- metres: so far from himself he can put one down
local BEHIND = 40.0     -- metres: so far the server may be behind a player who falls or was moved

local visits = {}       -- src -> how many players with this number have left. FiveM for GTAV Enhanced gives the number to the next one
local budget = {}       -- src -> { left, at }: how many requests he may send
local STAFF = {}
for _, name in ipairs(Config.StaffJobs) do STAFF[name] = true end

local function note(src, key) TriggerClientEvent('cdr_boombox:note', src, key) end

--- Ten requests at once, then four a second. The rest is not answered
local function allowed(src)
    local now, b = GetGameTimer(), budget[src]
    if not b then b = { left = 10, at = now } budget[src] = b end
    b.left = math.min(10, b.left + math.max(0, now - b.at) * 4 / 1000)
    b.at = now
    if b.left < 1 then return false end
    b.left = b.left - 1
    return true
end

local function number(v, limit) return type(v) == 'number' and v == v and v >= -limit and v <= limit end

local function licence(src) return GetPlayerIdentifierByType(src, 'license') end

local function isStaff(src)
    if IsPlayerAceAllowed(src, 'cdr_boombox.admin') then return true end
    local job = next(STAFF) and Bridge.GetJob(src)
    return job and STAFF[job] or false
end

--- Tells a game whether its player is staff: then it also offers him the boxes of others. Only a hint, every button is checked here.
--- Asked when his page loads, when his job changes and when he comes to a box (an ace may be new), never in a loop
local staff = {}        -- src -> what his game was told
local function tellStaff(src, again)
    local is = isStaff(src) and true or false
    if staff[src] == is and not again then return end
    staff[src] = is
    TriggerClientEvent('cdr_boombox:staff', src, is)
end
Boxes.Met = tellStaff
Bridge.OnJob(function(src) if staff[src] ~= nil then tellStaff(src) end end)

--- What this player may do with this box: { own, use, staff, pack }, or nil when it is out of his reach.
--- A box of another script belongs to that script: with access 'none' staff have no right either, and never does a player pack it up
local function rights(src, box)
    local ped = GetPlayerPed(src)
    if not box or ped == 0 or GetPlayerRoutingBucket(src) ~= box.bucket then return end
    if box.holder ~= src and #(GetEntityCoords(ped) - box.coords) > REACH then return end
    local own, special = box.owner == src, box.access ~= 'none' and isStaff(src)
    return { own = own, use = own or box.access == 'near', staff = special, pack = not box.resource and (own or special) }
end

local function away(src, box)
    if box.source then Boxes.Play(box, nil) end
    Boxes.Remove(box)
end

------------------------------------------------------------------------------------------------------------------------
-- Putting down, and a new box
------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent('cdr_boombox:place', function(x, y, z, h)
    local src = source
    if not allowed(src) then return end
    if not (number(x, 20000) and number(y, 20000) and number(z, 20000) and number(h, 100000)) then return end
    local ped, coords = GetPlayerPed(src), vector3(x + 0.0, y + 0.0, z + 0.0)
    if ped == 0 or #(GetEntityCoords(ped) - coords) > THROW then return note(src, 'err_far') end

    local box = Boxes.Of(src)
    if box then -- it is in his hand
        box.holder, box.coords, box.heading, box.bucket = nil, coords, h % 360.0, GetPlayerRoutingBucket(src)
        return Boxes.Tell(box)
    end
    local lic = licence(src)
    if Boxes.Count(src, lic) >= Config.PerPlayer then return note(src, 'err_yours') end
    if Boxes.Count() >= Config.PerServer then return note(src, 'err_full') end
    local was = visits[src]
    if not Bridge.HasItem(src, Config.Item) then return note(src, 'err_item') end
    -- the inventory may have waited: is it still the same player, and has he not placed another one meanwhile?
    if visits[src] ~= was or GetPlayerPed(src) == 0 or Boxes.Count(src, lic) >= Config.PerPlayer or Boxes.Count() >= Config.PerServer then return end
    Boxes.Add({ owner = src, licence = lic, coords = coords, heading = h % 360.0, bucket = GetPlayerRoutingBucket(src), access = 'owner' })
end)

--- He fell, swims or died: the box leaves his hand. x to h: the ground his game has found, however deep, or nothing.
--- Always ends in one of two ways, because his game has already let go: it stands there, or it is packed up
RegisterNetEvent('cdr_boombox:drop', function(x, y, z, h)
    local src = source
    local box = Boxes.Of(src)
    if not box then for _, b in pairs(Boxes.All()) do if b.fell == src then box = b end end end -- he died, and the server was quicker
    if not box then return end
    box.fell, box.dying = nil, nil
    local ped = GetPlayerPed(src)
    local at = ped ~= 0 and GetEntityCoords(ped)
    if at and number(x, 20000) and number(y, 20000) and number(z, 20000) and number(h, 100000) and #(vector3(x, y, 0.0) - vector3(at.x, at.y, 0.0)) <= BEHIND and z <= at.z + BEHIND then
        box.holder, box.coords, box.heading, box.bucket = nil, vector3(x + 0.0, y + 0.0, z + 0.0), h % 360.0, GetPlayerRoutingBucket(src)
        return Boxes.Tell(box)
    end
    away(src, box)
    note(src, 'packed')
end)

--- /boombox pack: his own boxes, wherever they are
RegisterNetEvent('cdr_boombox:pack', function()
    local src = source
    if not allowed(src) then return end
    local mine = {}
    for _, box in pairs(Boxes.All()) do if box.owner == src then mine[#mine + 1] = box end end
    for _, box in ipairs(mine) do away(src, box) end
    note(src, #mine > 0 and 'packed' or 'err_none')
end)

------------------------------------------------------------------------------------------------------------------------
-- The buttons
------------------------------------------------------------------------------------------------------------------------
--- What is played -> a source for Boxes.Play, or nil and why
local PICK = {
    tape = function(id)
        for _, name in ipairs(Config.Tapes) do if name == id then return { kind = 'tape', tape = id, name = Tapes[id].name } end end
        return nil, 'err_link'
    end,
    station = function(i)
        local s = math.type(i) == 'integer' and Config.Stations[i]
        if not s then return nil, 'err_link' end
        return { kind = 'station', station = i, name = s.name, url = s.url }
    end,
    link = function(url)
        if not Config.Links.enabled then return nil, 'err_link' end
        local clean, why = Address.Check(url, Config.Links.hosts, Config.Links.maxLength)
        if not clean then return nil, why end
        return { kind = 'link', url = clean, name = clean:match('^https://([^/]+)') }
    end,
}

local ACT = {
    play = { 'use', function(src, box, value)
        if type(value) ~= 'table' or not PICK[value.kind] then return end
        local found, why = PICK[value.kind](value.what)
        if not found then return note(src, why) end
        Boxes.Play(box, found)
    end },
    stop = { 'stop', function(_, box) if box.source then Boxes.Play(box, nil) end end },
    next = { 'use', function(_, box)
        local s = box.source
        if not s then return end
        if s.kind == 'tape' then return Boxes.Wind(box) end
        if s.kind == 'station' then Boxes.Play(box, PICK.station(s.station % #Config.Stations + 1)) end
    end },
    volume = { 'use', function(_, box, value)
        if not number(value, 100) or value < 0 then return end
        box.volume = math.floor(value)
        Boxes.Tell(box)
    end },
    access = { 'own', function(_, box, value)
        if value ~= 'owner' and value ~= 'near' then return end
        box.access = value
        Boxes.Tell(box)
    end },
    carry = { 'own', function(src, box)
        local ped = GetPlayerPed(src)
        if box.holder or Boxes.Of(src) or GetVehiclePedIsIn(ped, false) ~= 0 then return end
        box.fell, box.holder, box.coords = nil, src, GetEntityCoords(ped)
        Boxes.Tell(box)
    end },
    pack = { 'pack', away },
}

RegisterNetEvent('cdr_boombox:act', function(id, what, value)
    local src = source
    if not allowed(src) then return end
    local box, act = Boxes.Get(id), type(what) == 'string' and ACT[what]
    if not box or not act then return end
    local may = rights(src, box)
    if not may then return note(src, 'err_far') end
    local need = act[1]
    if not (need == 'own' and may.own or need == 'use' and may.use or need == 'stop' and (may.use or may.staff) or need == 'pack' and may.pack) then
        return note(src, 'err_denied')
    end
    if Boxes.Get(id) ~= box then return end -- asking for the job may have waited
    act[2](src, box, value)
end)

--- He wants to see the front of the box
RegisterNetEvent('cdr_boombox:open', function(id)
    local src = source
    if not allowed(src) then return end
    local box = Boxes.Get(id)
    if not box then return end
    local may = rights(src, box)
    if not may then return note(src, 'err_far') end
    if not (may.own or may.use or may.staff) then return note(src, 'err_denied') end
    local stations = {}
    for i, s in ipairs(Config.Stations) do stations[i] = s.name end
    TriggerClientEvent('cdr_boombox:panel', src, id, may, stations)
end)

------------------------------------------------------------------------------------------------------------------------
-- Coming and going
------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent('cdr_boombox:ready', function()
    local src = source
    if not allowed(src) then return end
    local lic = licence(src)
    for _, box in pairs(Boxes.All()) do
        if lic and box.ends and box.licence == lic then box.owner, box.ends = src, nil end -- he is back in time
    end
    tellStaff(src, true)
    Boxes.Join(src)
end)

-- The clock: a few questions when a box comes near, nothing in between
local asked = {}
RegisterNetEvent('cdr_boombox:ping', function(sent)
    local src, now = source, GetGameTimer()
    if type(sent) ~= 'number' then return end
    local a = asked[src]
    if not a or math.abs(now - a.at) > 5000 then a = { at = now, count = 0 } asked[src] = a end
    a.count = a.count + 1
    if a.count <= 20 then TriggerClientEvent('cdr_boombox:pong', src, sent, now) end
end)

AddEventHandler('playerDropped', function()
    local src = source
    visits[src] = (visits[src] or 0) + 1
    budget[src], asked[src], staff[src] = nil, nil, nil
    Boxes.Leave(src)
    local mine = {}
    for _, box in pairs(Boxes.All()) do if box.owner == src or box.holder == src then mine[#mine + 1] = box end end
    for _, box in ipairs(mine) do
        if box.holder == src then Boxes.Drop(box) end
        box.owner, box.fell = nil, nil
        if Config.KeepMinutes > 0 and box.licence then
            box.ends = os.time() + math.floor(Config.KeepMinutes * 60)
            Boxes.Tell(box)
        else
            away(src, box)
        end
    end
end)

if Config.Item and Bridge.framework ~= 'none' then
    Bridge.OnUse(Config.Item, function(src) TriggerClientEvent('cdr_boombox:begin', src) end)
end

if GetConvar('onesync', 'on') == 'off' then
    print('^3OneSync is off. The server then does not know where players are, and nobody hears a box. Add `set onesync on` to server.cfg.^0')
end

------------------------------------------------------------------------------------------------------------------------
-- For other scripts (server). Boxes made here belong to nobody, count for no limit and go when that script stops.
------------------------------------------------------------------------------------------------------------------------
local function theirs(id)
    local box = Boxes.Get(id)
    return box and box.resource and box or nil
end

--- o (all optional) = { heading, volume = 0-100, range = metres, bucket, model = false for sound without a box, access = 'near' lets players use it }
--- coords = a vector3, a vector4 (its w is the heading) or a table with x, y, z
--- @return integer? id
exports('Create', function(coords, o)
    o = type(o) == 'table' and o or {}
    local kind = type(coords)
    if kind ~= 'table' and kind ~= 'vector3' and kind ~= 'vector4' then return end
    local x, y, z, turn = coords.x, coords.y, coords.z, o.heading or kind == 'vector4' and coords.w
    if not (number(x, 20000) and number(y, 20000) and number(z, 20000)) then return end
    return Boxes.Add({
        resource = GetInvokingResource() or GetCurrentResourceName(), coords = vector3(x + 0.0, y + 0.0, z + 0.0), heading = number(turn, 100000) and turn % 360.0 or 0.0,
        bucket = math.type(o.bucket) == 'integer' and o.bucket or 0, access = o.access == 'near' and 'near' or 'none', model = o.model ~= false,
        volume = number(o.volume, 100) and math.floor(math.max(0, o.volume)) or nil, range = number(o.range, Config.Range) and math.max(3.0, o.range + 0.0) or nil,
    }).id
end)

--- what = { tape = 'porch' } or { station = 1 } or { url = 'https://...' } (its host has to be in Config.Links.hosts)
--- @return boolean
exports('Play', function(id, what)
    local box = theirs(id)
    if not box or type(what) ~= 'table' then return false end
    local found
    if Tapes[what.tape or ''] then found = { kind = 'tape', tape = what.tape, name = Tapes[what.tape].name }
    elseif what.station then found = PICK.station(what.station)
    elseif what.url then
        local url = Address.Check(what.url, Config.Links.hosts, 500)
        found = url and { kind = 'link', url = url, name = url:match('^https://([^/]+)') }
    end
    if not found then return false end
    Boxes.Play(box, found)
    return true
end)

exports('Stop', function(id)
    local box = theirs(id)
    if not box then return false end
    if box.source then Boxes.Play(box, nil) end
    return true
end)

exports('Remove', function(id)
    local box = theirs(id)
    if not box then return false end
    away(0, box)
    return true
end)

AddEventHandler('onResourceStop', function(name)
    local gone = {}
    for _, box in pairs(Boxes.All()) do if box.resource == name then gone[#gone + 1] = box end end
    for _, box in ipairs(gone) do away(0, box) end
end)
