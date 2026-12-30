-- The page: messages to it, the texts of the player's language, short notes and key hints.
local RES = GetCurrentResourceName()
local LANGUAGES = { [0] = 'en', [1] = 'fr', [2] = 'de', [3] = 'it', [4] = 'es', [5] = 'pt-br', [6] = 'pl', [11] = 'es' } -- GetCurrentLanguage

local function strings(code)
    return code and json.decode(LoadResourceFile(RES, ('locales/%s.json'):format(code:lower())) or 'null')
end
local wanted = Config.Locale ~= 'auto' and Config.Locale or GetConvar('ox:locale', '')
local language = (wanted ~= '' and wanted or LANGUAGES[GetCurrentLanguage()] or 'en'):lower()
L = strings(language)
if not L then L, language = strings('en'), 'en' end

local loaded, waiting = false, {}

--- Sends a message to the page. Until it has loaded, messages wait in line
function Page(action, data)
    if loaded then SendNUIMessage({ action = action, data = data }) else waiting[#waiting + 1] = { action = action, data = data } end
end

function Note(key, value) if L[key] then Page('note', value ~= nil and L[key]:format(value) or L[key]) end end
RegisterNetEvent('cdr_boombox:note', function(key)
    if key ~= 'err_yours' or not Config.Command then return Note(key) end
    -- the two signs around the command keep it readable inside Arabic
    Page('note', ('%s. %s'):format(L.err_yours, L.pack_hint:format(('\u{2066}/%s pack\u{2069}'):format(Config.Command))))
end)

local shown
--- A line at the edge of the screen, or nil. The same line is sent once
function Hint(text)
    if text == shown then return end
    shown = text
    Page('hint', text or false)
end

--- The key a player has on one of our commands now
function KeyOf(command, default)
    local label = GetControlInstructionalButton(0, joaat(command) | 0x80000000, true)
    return type(label) == 'string' and label:match('^t_(.+)$') or default
end

--- The page asks for its texts when it has loaded: at the start, and again if the game loads all pages anew
RegisterNUICallback('ready', function(_, cb)
    local tapes = {}
    for i, id in ipairs(Config.Tapes) do tapes[i] = { id = id, name = Tapes[id].name } end
    -- With player links on, the page itself loads sound from these hosts only, also when a host sends it on to another one
    local hosts
    if Config.Links.enabled then
        local set = {}
        for host in pairs(Config.Links.hosts) do set[host] = true end
        for _, s in ipairs(Config.Stations) do set[s.url:match('^https://([^/]+)')] = true end
        hosts = {}
        for host in pairs(set) do hosts[#hosts + 1] = host end
        table.sort(hosts)
    end
    cb({ texts = L, lang = language, rtl = language == 'ar', tapes = tapes, links = Config.Links.enabled, maxLength = Config.Links.maxLength, hosts = hosts })
    loaded, shown = true, nil
    Page('begin') -- what was sent to the page before it asked does not count
    for _, m in ipairs(waiting) do SendNUIMessage(m) end
    waiting = {}
    World.Fresh()
    TriggerServerEvent('cdr_boombox:ready') -- only now does the server tell him about boxes
end)

-- The clock: how far this game's timer is from the server's -----------------------------------------------------------
local measured, measuring, turn = nil, false, 0

RegisterNetEvent('cdr_boombox:pong', function(sent, server) Clock.Sample(sent, server, GetGameTimer()) end)

--- Five questions to the server when a box begins to sound, and again every five minutes while one does. The best answer counts
function Measure()
    if measuring or measured and GetGameTimer() - measured < 300000 then return end
    measuring = true
    CreateThread(function()
        Clock.Begin()
        for _ = 1, 5 do
            TriggerServerEvent('cdr_boombox:ping', GetGameTimer())
            Wait(200)
        end
        Wait(800)
        if Clock.Finish(false) > 0 then turn = turn + 1 end -- the page glides over to it
        measured = GetGameTimer() - (Clock.ready and 0 or 290000) -- no answer at all: again in ten seconds
        measuring = false
    end)
end

RegisterNUICallback('clock', function(_, cb)
    cb({ at = Clock.ready and Clock.Now(GetGameTimer()) or false, turn = turn })
end)
