-- What this player hears: how loud, from which side, how dull. The page plays it.
Hearing = {}

local on = {}           -- box id -> { turn, wall, sent = { gain, side, far, wall } }: these the page plays now
local own = math.max(0, math.min(100, tonumber(GetResourceKvpString('volume')) or 100))
local mute = GetResourceKvpInt('mute') == 1
local sentVolume, round = nil, 0

local function volume()
    local v = mute and 0.0 or Config.Loudness * own / 100 * (IsPauseMenuActive() and 0.25 or 1.0)
    if v ~= sentVolume then
        sentVolume = v
        Page('volume', v)
    end
end

--- Loud next to the box, half at 5 m, silent at the edge. side: -1 left, 1 right of where the camera looks. far: 0 to 1
local function ear(from, here, look, range)
    local dx, dy = from.x - here.x, from.y - here.y
    local d = #(from - here)
    local part = math.min(1.0, d / range)
    local gain = 3.0 / (3.0 + math.max(0.0, d - 2.0)) * (1.0 - part ^ 3)
    local flat = math.sqrt(dx * dx + dy * dy)
    local side = flat > 0.1 and (dx * math.cos(look) + dy * math.sin(look)) / flat * math.min(1.0, flat / 4.0) * 0.8 or 0.0
    return gain, side, part
end

local OPEN = { [8] = true, [13] = true, [14] = true } -- motorcycles, bicycles, boats

--- A car with a roof, all doors shut and the front windows whole
local function closed(car)
    if car == 0 or OPEN[GetVehicleClass(car)] then return false end
    if IsVehicleAConvertible(car, false) and GetConvertibleRoofState(car) ~= 0 then return false end
    for door = 0, 3 do if GetVehicleDoorAngleRatio(car, door) > 0.1 then return false end end
    return IsVehicleWindowIntact(car, 0) and IsVehicleWindowIntact(car, 1) and true or false
end

local function carOf(ped) return ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0 end

--- 1 = something is between the player and the box. A single ray, twice a second for each box he hears
local function wall(from, me, myCar, car)
    if car ~= 0 and car == myCar then return 0 end
    if closed(car) or closed(myCar) then return 1 end
    local eye = GetPedBoneCoords(me, 31086, 0.0, 0.0, 0.0)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(eye.x, eye.y, eye.z, from.x, from.y, from.z + 0.35, 1, me, 4)
    local _, hit = GetShapeTestResult(ray)
    return (hit == 1 or hit == true) and 1 or 0 -- the game says 1 or 0, and 0 is true in Lua
end

--- Eight times a second while there is a box around. boxes: id -> box, as World knows them
function Hearing.Step(boxes)
    round = round + 1
    volume()
    local me = PlayerPedId()
    local here, look, myCar, near = GetEntityCoords(me), math.rad(GetGameplayCamRot(2).z), carOf(me), {}
    for id, box in pairs(boxes) do
        if box.source then
            local from = World.Where(box)
            local d = #(from - here)
            if d < math.min(box.range or Config.Range, Config.Range) then near[#near + 1] = { id = id, box = box, from = from, d = d - (on[id] and 2.0 or 0.0) } end
        end
    end
    table.sort(near, function(a, b) return a.d < b.d or a.d == b.d and a.id < b.id end)

    local now, list = {}, {}
    for i = 1, math.min(#near, Config.AtOnce) do
        local n = near[i]
        local box, song = n.box, on[n.id]
        now[n.id] = true
        if not song or song.turn ~= box.source.turn then
            song = { turn = box.source.turn, wall = song and song.wall }
            on[n.id] = song
            Page('hear', { id = n.id, source = box.source, level = box.volume / 100 })
        end
        if song.level ~= box.volume then
            if song.level then Page('level', { id = n.id, level = box.volume / 100 }) end
            song.level = box.volume
        end
        local car = box.holder and carOf(World.Holder(box)) or 0
        if Config.Walls and (not song.wall or (round + n.id) % 4 == 0) then song.wall = wall(n.from, me, myCar, car) end
        local gain, side, far = ear(n.from, here, look, math.min(box.range or Config.Range, Config.Range))
        if car ~= 0 and car == myCar then gain, side, far = 1.0, 0.0, 0.0 end
        local s, w = song.sent, song.wall or 0
        if not s or math.abs(gain - s[1]) > 0.01 or math.abs(side - s[2]) > 0.04 or math.abs(far - s[3]) > 0.04 or w ~= s[4] then
            song.sent = { gain, side, far, w }
            list[#list + 1] = { n.id, gain, side, far, w }
        end
    end
    for id in pairs(on) do
        if not now[id] then
            on[id] = nil
            Page('unhear', id)
        end
    end
    if #list > 0 then Page('place', list) end
    if next(on) then Measure() end
end

--- No box is left around: everything still
function Hearing.Silence()
    for id in pairs(on) do Page('unhear', id) end
    on = {}
end

--- A page that has just loaded knows nothing
function Hearing.Fresh() on, sentVolume = {}, nil end

------------------------------------------------------------------------------------------------------------------------
-- The player's own volume, saved on his PC
------------------------------------------------------------------------------------------------------------------------
if Config.VolumeCommand then
    RegisterCommand(Config.VolumeCommand, function(_, args)
        local new = tonumber(args[1])
        if new and new == new then
            own, mute = math.floor(math.max(0, math.min(100, new)) + 0.5), false
            SetResourceKvp('volume', tostring(own))
            SetResourceKvpInt('mute', 0)
            volume()
        end
        Note(mute and 'muted' or 'volume_now', own)
    end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.VolumeCommand, L.volume_help, { { name = '0-100', help = L.volume_help } })
end
if Config.MuteCommand then
    RegisterCommand(Config.MuteCommand, function()
        mute = not mute
        SetResourceKvpInt('mute', mute and 1 or 0)
        volume()
        Note(mute and 'muted' or 'volume_now', own)
    end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.MuteCommand, L.mute_help)
end
