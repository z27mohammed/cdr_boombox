-- Placement: a see-through copy of the box follows the crosshair until it is confirmed.
Placement = {}

local FLAGS = 1 | 16    -- world and objects
local ghost, placing

function Placement.Busy() return placing end

function Placement.Clear()
    placing = false
    if ghost and DoesEntityExist(ghost) then DeleteEntity(ghost) end
    ghost = nil
    Hint(nil)
end

--- Where the box stands when the crosshair is on nothing in reach (sky, far away): on the floor in front of the player
local function inFront(ped)
    local p = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.0, 0.0)
    local found, z = GetGroundZFor_3dCoord(p.x, p.y, p.z + 0.5, false)
    if not (found == 1 or found == true) or math.abs(z - p.z) > 2.5 then z = p.z - 1.0 end
    return vector3(p.x, p.y, z)
end

local function aim(ped)
    local from, rot = GetGameplayCamCoord(), GetGameplayCamRot(2)
    local up, turn = math.rad(rot.x), math.rad(rot.z)
    local to = vector3(from.x - math.sin(turn) * math.cos(up) * 9.0, from.y + math.cos(turn) * math.cos(up) * 9.0, from.z + math.sin(up) * 9.0)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, FLAGS, ped, 4)
    local _, hit, coords = GetShapeTestResult(ray)
    -- the game answers with 1 or 0, and 0 is true in Lua: a ray that hits nothing says 0 and the middle of the map
    if (hit == 1 or hit == true) and #(coords - GetEntityCoords(ped)) < 4.0 then return coords end
    return inFront(ped)
end

--- Waits until the player has chosen. Returns x, y, z of the floor and the heading, or nil when he does not want to
function Placement.Run()
    if placing then return end
    placing = true
    local hash = World.Model()
    if not hash or not placing then placing = false return end
    local ped = PlayerPedId()
    local start = GetEntityCoords(ped)
    ghost = CreateObjectNoOffset(hash, start.x, start.y, start.z - 1.0, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityAlpha(ghost, 170, false)
    SetEntityCollision(ghost, false, false)
    FreezeEntityPosition(ghost, true)
    local low = GetModelDimensions(hash) -- the lowest point of the model, so it stands on the floor
    local heading, result = (GetEntityHeading(ped) + 180.0) % 360.0, nil
    Hint(L.place_help)
    local ready = GetGameTimer() + 400
    while placing do
        ped = PlayerPedId()
        -- the wheel turns, so weapon and camera controls on the same buttons are off while placing
        for _, c in ipairs({ 14, 15, 16, 17, 24, 25, 37, 44, 140, 141, 142 }) do DisableControlAction(0, c, true) end
        if IsDisabledControlJustPressed(0, 15) then heading = (heading + 10.0) % 360.0 end  -- wheel up
        if IsDisabledControlJustPressed(0, 14) then heading = (heading - 10.0) % 360.0 end  -- wheel down
        local pos = aim(ped)
        SetEntityCoordsNoOffset(ghost, pos.x, pos.y, pos.z - low.z, false, false, false)
        SetEntityHeading(ghost, heading)
        if GetGameTimer() > ready then
            if IsControlJustPressed(0, 191) or IsDisabledControlJustPressed(0, 24) then     -- Enter or the left mouse button
                result = { pos.x, pos.y, pos.z, heading }
                break
            end
            if IsControlJustPressed(0, 194) or IsDisabledControlJustPressed(0, 25) then break end -- Backspace or the right mouse button
        end
        if IsPedDeadOrDying(ped, true) or IsPedInAnyVehicle(ped, true) or IsPedSwimming(ped) then break end
        Wait(0)
    end
    Placement.Clear()
    if result then return table.unpack(result) end
end
