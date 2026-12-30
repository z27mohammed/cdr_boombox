-- The front of the box, the commands and the keys.
Panel = {}

local open              -- id of the box whose front is on the screen
local rights

function Panel.Open() return open end

--- The server says whether he may
function Panel.Ask(id)
    if not open and not Placement.Busy() then TriggerServerEvent('cdr_boombox:open', id) end
end

local function state(box)
    local s = box.source
    return { source = s and { kind = s.kind, tape = s.tape, station = s.station, name = s.name, start = s.start, turn = s.turn }, volume = box.volume, access = box.access, held = box.holder ~= nil, id = box.id }
end

function Panel.Close()
    if not open then return end
    open = nil
    SetNuiFocus(false, false)
    Page('close')
end

RegisterNetEvent('cdr_boombox:panel', function(id, may, stations)
    local box = World.Get(id)
    if not box or open or Placement.Busy() or IsPauseMenuActive() then return end
    open, rights = id, may
    SetNuiFocus(true, true)
    Page('open', { state = state(box), rights = may, stations = stations })
end)

function Panel.Update(box) if box.id == open then Page('state', state(box)) end end
function Panel.Gone(id) if id == open then Panel.Close() end end

--- Twice a second: he has walked away, or can't any more
function Panel.Watch()
    local box = open and World.Get(open)
    if not box then return open and Panel.Close() end
    local ped = PlayerPedId()
    if IsPedDeadOrDying(ped, true) or #(World.Where(box) - GetEntityCoords(ped)) > 4.0 then Panel.Close() end
end

RegisterNUICallback('close', function(_, cb)
    cb(1)
    Panel.Close()
end)

--- Puts down what is in his hand, or a new box
local function put()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, true) or IsPedDeadOrDying(ped, true) or IsPedSwimming(ped) then return Note('err_place') end
    local x, y, z, h = Placement.Run()
    if x then TriggerServerEvent('cdr_boombox:place', x, y, z, h) elseif World.Missing() then Note('err_model') end
end

local BUTTONS = { play = true, stop = true, next = true, volume = true, access = true, carry = true, pack = true }

RegisterNUICallback('act', function(data, cb)
    cb(1)
    local id = open
    if not id or type(data) ~= 'table' then return end
    if data.what == 'down' then
        Panel.Close()
        local mine = World.Mine()
        if mine and mine.id == id then put() end
    elseif BUTTONS[data.what] then
        if data.what == 'carry' or data.what == 'pack' then Panel.Close() end
        TriggerServerEvent('cdr_boombox:act', id, data.what, data.value)
    end
end)

--- An item was used or the command typed: put one down, or open the one that is there
local function begin()
    if open or Placement.Busy() then return end
    local mine = World.Mine()
    if mine then return Panel.Ask(mine.id) end
    if World.Nearest() then return Panel.Ask(World.Nearest()) end
    put()
end
RegisterNetEvent('cdr_boombox:begin', begin)

if Config.Command then
    RegisterCommand(Config.Command, function(_, args)
        if args and args[1] and args[1]:lower() == 'pack' then return TriggerServerEvent('cdr_boombox:pack') end
        begin()
    end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.Command, L.command_help, { { name = 'pack', help = L.pack_help } })
end

local function key(name, default, text, fn)
    if not default then return end
    RegisterCommand(name, fn, false)
    RegisterKeyMapping(name, text, 'keyboard', default)
    TriggerEvent('chat:removeSuggestion', '/' .. name)
end
key('cdr_boombox_near', Config.Keys.near, L.key_near, function() if World.Keyed() and not IsPauseMenuActive() then Panel.Ask(World.Keyed()) end end)
key('cdr_boombox_hand', Config.Keys.hand, L.key_hand, function()
    local mine = World.Mine()
    if mine and not IsPauseMenuActive() then Panel.Ask(mine.id) end
end)
