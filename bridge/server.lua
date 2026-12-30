-- Framework bridge: Qbox (qbx_core), QBCore (qb-core), ESX (es_extended) or none. Edit freely.
Bridge = {}

local QBCore, ESX
local function started(name) return GetResourceState(name) == 'started' end

local CORE = { qbx = 'qbx_core', qb = 'qb-core', esx = 'es_extended' }
Bridge.framework = started(CORE.qbx) and 'qbx' or started(CORE.qb) and 'qb' or started(CORE.esx) and 'esx' or 'none'

local function connect()
    if Bridge.framework == 'qb' then QBCore = exports['qb-core']:GetCoreObject()
    elseif Bridge.framework == 'esx' then ESX = exports.es_extended:getSharedObject() end
end
connect()

local function count(src, item)
    if started('ox_inventory') then return exports.ox_inventory:GetItemCount(src, item) end
    if Bridge.framework == 'qb' then
        local player = QBCore.Functions.GetPlayer(src)
        local found = player and player.Functions.GetItemByName(item)
        return found and (found.amount or found.count) or 0
    elseif Bridge.framework == 'esx' then
        local player = ESX.GetPlayerFromId(src)
        local found = player and player.getInventoryItem(item)
        return found and found.count or 0
    end
    return 0
end

--- Has the player a boombox with him? Without a framework nobody needs one
function Bridge.HasItem(src, item)
    if not item or Bridge.framework == 'none' then return true end
    local ok, n = pcall(count, src, item)
    if not ok then print(('^1the inventory gave no answer: %s^0'):format(n)) end
    return ok and (tonumber(n) or 0) > 0
end

local function job(src)
    if Bridge.framework == 'qbx' then
        local player = exports.qbx_core:GetPlayer(src)
        return player and player.PlayerData.job.name
    elseif Bridge.framework == 'qb' then
        local player = QBCore.Functions.GetPlayer(src)
        return player and player.PlayerData.job.name
    elseif Bridge.framework == 'esx' then
        local player = ESX.GetPlayerFromId(src)
        return player and player.job and player.job.name
    end
end

--- Name of the job, nil without a framework or before a character is chosen
function Bridge.GetJob(src)
    local ok, name = pcall(job, src)
    return ok and name or nil
end

--- fn(src): the job of a player may have changed, or his character has just been loaded
function Bridge.OnJob(fn)
    if Bridge.framework == 'qbx' or Bridge.framework == 'qb' then
        AddEventHandler('QBCore:Server:OnJobUpdate', function(src) fn(src) end)
        AddEventHandler('QBCore:Server:PlayerLoaded', function(player) fn(player.PlayerData.source) end)
    elseif Bridge.framework == 'esx' then
        AddEventHandler('esx:setJob', function(src) fn(src) end)
        AddEventHandler('esx:playerLoaded', function(src) fn(src) end)
    end
end

local usable
local function register()
    local item, fn = usable.item, usable.fn
    if Bridge.framework == 'qbx' then
        exports.qbx_core:CreateUseableItem(item, function(source) fn(source) end)
    elseif Bridge.framework == 'qb' then
        QBCore.Functions.CreateUseableItem(item, function(source) fn(source) end)
    elseif Bridge.framework == 'esx' then
        ESX.RegisterUsableItem(item, function(source) fn(source) end)
    end
end

--- fn(src): the player has used the item
function Bridge.OnUse(item, fn)
    usable = { item = item, fn = fn }
    register()
end

-- A framework that was restarted has forgotten the item, and its old object is dead
AddEventHandler('onServerResourceStart', function(name)
    if name ~= CORE[Bridge.framework] then return end
    connect()
    if usable then register() end
end)
