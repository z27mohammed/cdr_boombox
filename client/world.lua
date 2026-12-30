-- The boxes around this player: their models, the hand that carries one, who is near enough to use one. No box around, no loop.
World = {}

local HAND = { bone = 57005, x = 0.27, y = 0.0, z = 0.0, rx = 0.0, ry = 263.0, rz = 58.0, dict = 'move_weapon@jerrycan@generic', clip = 'idle' }
local NEAR = 2.5

local boxes = {}        -- id -> what the server has told
local props = {}        -- id -> { entity, holder = ped or nil }
local running, missing = false, false
local nearest, keyed    -- ids of the nearest box he may open, and of the nearest one ox_target does not offer him already
local staff = false     -- he may switch off and pack up the boxes of others: the server says so and checks it again
local useTarget = Config.Target ~= 'key' and GetResourceState('ox_target') == 'started'

function World.Get(id) return boxes[id] end
function World.Nearest() return nearest end
function World.Keyed() return keyed end
function World.Missing() return missing end

--- The box this player carries
function World.Mine()
    local me = GetPlayerServerId(PlayerId())
    for _, box in pairs(boxes) do if box.holder == me then return box end end
end

--- The ped that carries it, 0 when this game does not know him
function World.Holder(box)
    local player = box.holder and GetPlayerFromServerId(box.holder) or -1
    return player ~= -1 and GetPlayerPed(player) or 0
end

function World.Where(box)
    local ped = World.Holder(box)
    return ped ~= 0 and GetEntityCoords(ped) or box.coords
end

--- Loads the model. nil when it does not exist or never comes
function World.Model()
    local hash = joaat(Config.Prop)
    if missing or not IsModelInCdimage(hash) then
        if not missing then print(('^3the model "%s" does not exist in this game build^0'):format(Config.Prop)) end
        missing = true
        return
    end
    RequestModel(hash)
    local stop = GetGameTimer() + 5000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > stop then return end
        Wait(25)
    end
    return hash
end

local function away(id)
    local p = props[id]
    props[id] = nil
    if p and DoesEntityExist(p.entity) then
        if useTarget then exports.ox_target:removeLocalEntity(p.entity, 'cdr_boombox') end
        DeleteEntity(p.entity)
    end
end

--- Brings the model of a box to where it belongs: on the floor, in a hand, or nowhere (its bearer sits in a car or is out of sight)
local function show(id, box)
    local ped = World.Holder(box)
    if box.model == false or box.holder and (ped == 0 or IsPedInAnyVehicle(ped, false)) then return away(id) end
    local p = props[id]
    if p and DoesEntityExist(p.entity) and p.holder == (box.holder and ped or nil) and p.coords == box.coords then return end
    away(id)
    local hash = World.Model()
    if not hash or boxes[id] ~= box or props[id] then return end -- loading takes a moment, and it may have gone meanwhile
    local low = GetModelDimensions(hash)
    local e = CreateObjectNoOffset(hash, box.coords.x, box.coords.y, box.coords.z - low.z, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    props[id] = { entity = e, holder = box.holder and ped or nil, coords = box.coords }
    if box.holder then
        SetEntityCollision(e, false, false)
        AttachEntityToEntity(e, ped, GetPedBoneIndex(ped, HAND.bone), HAND.x, HAND.y, HAND.z, HAND.rx, HAND.ry, HAND.rz, true, true, false, true, 1, true)
        return
    end
    SetEntityHeading(e, box.h)
    FreezeEntityPosition(e, true)
    SetEntityInvincible(e, true)
    if useTarget and box.access ~= 'none' then
        exports.ox_target:addLocalEntity(e, {
            { name = 'cdr_boombox', icon = 'fa-solid fa-radio', label = L.title, distance = NEAR, onSelect = function() Panel.Ask(id) end },
        })
    end
end

-- Carrying --------------------------------------------------------------------------------------------------------------
local arm = false

local function lower()
    if arm then
        arm = false
        StopAnimTask(PlayerPedId(), HAND.dict, HAND.clip, 2.0)
    end
end

--- Twice a second while he carries one: the arm stays bent, and the box is put down when he can't hold it
local function carry(box)
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, true) then return lower() end
    if IsPedDeadOrDying(ped, true) or IsPedSwimming(ped) or IsPedRagdoll(ped) then
        lower()
        local c = GetEntityCoords(ped)
        local found, z = GetGroundZFor_3dCoord(c.x, c.y, c.z + 0.5, false)
        box.holder = nil -- he is not asked twice
        if found == 1 or found == true then return TriggerServerEvent('cdr_boombox:drop', c.x, c.y, z, GetEntityHeading(ped)) end
        return TriggerServerEvent('cdr_boombox:drop') -- no ground below him: the server packs it up
    end
    if IsEntityPlayingAnim(ped, HAND.dict, HAND.clip, 3) then return end
    if not HasAnimDictLoaded(HAND.dict) then return RequestAnimDict(HAND.dict) end -- the next step will find it
    TaskPlayAnim(ped, HAND.dict, HAND.clip, 4.0, -4.0, -1, 49, 0.0, false, false, false)
    arm = true
end

------------------------------------------------------------------------------------------------------------------------
local function step(round)
    local list = {}
    for id, box in pairs(boxes) do list[#list + 1] = { id, box } end -- show waits, and the list may change meanwhile
    if round % 4 == 1 then
        for _, e in ipairs(list) do if boxes[e[1]] == e[2] then show(e[1], e[2]) end end
        local mine = World.Mine()
        if mine then carry(mine) else lower() end

        nearest, keyed = nil, nil
        local here, best, bestKey = GetEntityCoords(PlayerPedId()), NEAR, NEAR
        if not mine and not IsPedInAnyVehicle(PlayerPedId(), true) then
            for id, box in pairs(boxes) do
                local d = #(World.Where(box) - here)
                if box.mine or box.access == 'near' or staff and box.access ~= 'none' then -- 'none': it belongs to another script
                    if d < best then nearest, best = id, d end
                    -- in a hand, in a car or without a model there is nothing ox_target could show
                    if d < bestKey and not (useTarget and props[id] and not props[id].holder) then keyed, bestKey = id, d end
                end
            end
        end
        Panel.Watch()
        if not Placement.Busy() then
            Hint(keyed and not Panel.Open() and Config.Keys.near and ('[%s] %s'):format(KeyOf('cdr_boombox_near', Config.Keys.near), L.title) or nil)
        end
    end
    Hearing.Step(boxes)
end

local function run()
    if running then return end
    running = true
    CreateThread(function()
        local round = 0
        while next(boxes) do
            round = round + 1
            step(round)
            Wait(125)
        end
        running, nearest, keyed = false, nil, nil
        lower()
        Hearing.Silence()
        if not Placement.Busy() then Hint(nil) end
    end)
end

RegisterNetEvent('cdr_boombox:box', function(box)
    local old = boxes[box.id]
    box.coords = vector3(box.x, box.y, box.z)
    if box.holder and not (old and old.holder == box.holder) and box.holder == GetPlayerServerId(PlayerId()) then Note('carry_help', KeyOf('cdr_boombox_hand', Config.Keys.hand or '-')) end
    boxes[box.id] = box
    if old and old.access ~= box.access then away(box.id) end -- the target is made again
    Panel.Update(box)
    run()
end)

RegisterNetEvent('cdr_boombox:gone', function(id)
    boxes[id] = nil
    away(id)
    Panel.Gone(id)
end)

RegisterNetEvent('cdr_boombox:staff', function(is) staff = is end)

--- The page has loaded, maybe a second time: the server sends everything again
function World.Fresh()
    for id in pairs(props) do away(id) end
    boxes = {}
    Hearing.Fresh()
    Panel.Close()
end

-- ox_target forgets its options when it is restarted: take the models away, the loop above builds them again
AddEventHandler('onClientResourceStart', function(name)
    if name == 'ox_target' and Config.Target ~= 'key' then
        for id in pairs(props) do away(id) end
        useTarget = true
    end
end)
AddEventHandler('onClientResourceStop', function(name)
    if name == 'ox_target' then useTarget = false end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    lower()
    Placement.Clear()
    for id in pairs(props) do away(id) end
    if Panel.Open() then SetNuiFocus(false, false) end
end)
