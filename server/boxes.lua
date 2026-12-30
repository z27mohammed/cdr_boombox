-- All boxes and who has been told about them. Looks around once a second, and only while there is a box.
Boxes = {}

local VIEW = math.max(60.0, Config.Range + 15.0)   -- metres: within this distance a player's game knows a box
local EDGE = 8.0                                   -- who knows a box forgets it only this far beyond, so nothing flickers at the edge
local LEAD = 1500                                  -- ms between the button and the first note: time for every page to get ready

local all, last = {}, 0
local pages = {}        -- players whose page is loaded -> { [box id] = true }
local looking = false

function Boxes.Get(id) return math.type(id) == 'integer' and all[id] or nil end
function Boxes.All() return all end

--- Boxes of players: of all, or of one. His licence counts too: a kept box is his, although he left and has another number now
function Boxes.Count(owner, licence)
    local n = 0
    for _, box in pairs(all) do if not box.resource and (not owner or box.owner == owner or licence and box.licence == licence) then n = n + 1 end end
    return n
end

--- The box this player carries
function Boxes.Of(holder)
    for _, box in pairs(all) do if box.holder == holder then return box end end
end

--- What a player's game gets to know. No number of the owner, only whether it is him
local function wire(box, player)
    return {
        id = box.id, x = box.coords.x, y = box.coords.y, z = box.coords.z, h = box.heading, holder = box.holder, model = box.model,
        source = box.source, volume = box.volume, access = box.access, mine = box.owner == player, range = box.range,
    }
end

--- Tells everybody who knows the box what it is like now
function Boxes.Tell(box)
    for player, known in pairs(pages) do
        if known[box.id] then TriggerClientEvent('cdr_boombox:box', player, wire(box, player)) end
    end
end

local function drop(box)
    -- the hand is at the height of the hip: the floor is one metre below the middle of a player. fell: his game may still say it better
    box.fell, box.holder, box.coords = box.holder, nil, vector3(box.coords.x, box.coords.y, box.coords.z - 1.0)
end
Boxes.Drop = drop

function Boxes.Remove(box)
    if all[box.id] ~= box then return end
    all[box.id] = nil
    for player, known in pairs(pages) do
        if known[box.id] then
            known[box.id] = nil
            TriggerClientEvent('cdr_boombox:gone', player, box.id)
        end
    end
end

local function look()
    local now = GetGameTimer()
    local list = {}
    for id in pairs(all) do list[#list + 1] = id end
    for _, id in ipairs(list) do
        local box = all[id]
        if box.holder then
            local ped = GetPlayerPed(box.holder)
            if ped ~= 0 then
                box.coords, box.bucket = GetEntityCoords(ped), GetPlayerRoutingBucket(box.holder)
                if GetEntityHealth(ped) > 0 then
                    box.dying = nil
                elseif not box.dying then
                    box.dying = true -- his game knows where the ground is, and has until the next look to say so
                else
                    box.dying = nil
                    drop(box)
                    Boxes.Tell(box)
                end
            end
        end
        if box.ends and os.time() >= box.ends then
            Boxes.Remove(box)
        elseif box.source and box.source.start > now + 60000 then -- the timer of the server begins again after 24 days
            box.source.start = now
            Boxes.Tell(box)
        end
    end
    local met = {}
    for player, known in pairs(pages) do
        local ped = GetPlayerPed(player)
        local here, bucket = ped ~= 0 and GetEntityCoords(ped), GetPlayerRoutingBucket(player)
        for id, box in pairs(all) do
            local near = here and box.bucket == bucket and #(here - box.coords) <= VIEW + (known[id] and EDGE or 0.0)
            if near and not known[id] then
                known[id], met[player] = true, true
                TriggerClientEvent('cdr_boombox:box', player, wire(box, player))
            elseif known[id] and not near then
                known[id] = nil
                TriggerClientEvent('cdr_boombox:gone', player, id)
            end
        end
    end
    for player in pairs(met) do Boxes.Met(player) end
end

--- A player has come near a box that is new to him (server/main.lua)
function Boxes.Met() end

function Boxes.Look()
    look()
    if looking or not next(all) then return end
    looking = true
    CreateThread(function()
        while next(all) do
            Wait(1000)
            look()
        end
        looking = false
    end)
end

--- o = { owner?, licence?, resource?, coords, heading, bucket, access, volume?, model?, range? }
function Boxes.Add(o)
    last = last + 1
    o.id, o.volume = last, o.volume or 60
    all[last] = o
    Boxes.Look()
    return o
end

--- source: { kind = 'tape' | 'station' | 'link', name?, tape?, url? } from our own code, already checked. nil = silence
function Boxes.Play(box, source)
    if source then
        box.turn = (box.turn or 0) + 1
        source.turn, source.start = box.turn, GetGameTimer() + LEAD
        if source.kind == 'tape' then source.seed = math.random(1, 2147483646) end
    end
    box.source = source
    Boxes.Tell(box)
    TriggerEvent('cdr_boombox:changed', box.id, source and source.kind or nil, source and source.name or nil)
end

--- Winds the tape to its next song: the same number, only the beginning moves
function Boxes.Wind(box)
    local s, length = box.source, Tapes[box.source.tape].length * 1000
    local now = GetGameTimer()
    s.start = now + LEAD - (math.max(0, (now - s.start) // length) + 1) * length
    s.turn = s.turn + 1
    box.turn = s.turn
    Boxes.Tell(box)
end

--- The page of a player is loaded: from now on he is told. What was sent earlier is lost, so it comes again
function Boxes.Join(player)
    pages[player] = {}
    if next(all) then look() end
end

function Boxes.Leave(player) pages[player] = nil end
