local genv = (typeof(getgenv) == "function" and getgenv()) or _G

-- The site fronts the whitelist check over HTTPS. Plain HTTP is refused by a
-- growing number of executors, so the raw-IP check.php is only tried when the
-- HTTPS route cannot be reached at all -- never when it answers with a verdict.
--
-- The `www.` host is deliberate: the apex domain answers 301 to www, and not
-- every executor's request() follows redirects.
local ENDPOINTS = {
    "https://www.valkyriehub.net/api/whitelist/check",
    "http://119.59.99.19/check.php",
}
if type(genv.ValkyrieEndpoint) == "string" and genv.ValkyrieEndpoint ~= "" then
    ENDPOINTS = { genv.ValkyrieEndpoint }
end

local KICK_ON_FAIL = true

-- Where a verified key is remembered, inside the executor's workspace folder.
local KEY_FOLDER    = "Valkyrie Hub"
local KEY_SUBFOLDER = KEY_FOLDER .. "/MyKey"
local KEY_FILE      = KEY_SUBFOLDER .. "/key.txt"

local Place = {
    [6918802270]      = "Haze Seas",
    [14979402479]     = "Haze Seas",
    [99664616626491]  = "Haze Seas",
    [106600795455627] = "Haze Seas",
    [94640181989498]  = "Grow a Chicken Fighter",
    [94939256104840]  = "Grow a Chicken Fighter",
    [107778070777162] = "Steal An Egg"
}

local Scripts = {
    ["Haze Seas"] = "https://www.valkyriehub.net/api/raw/haze-seas",
    ["Grow a Chicken Fighter"] = "https://www.valkyriehub.net/api/raw/grow-a-chicken-fighter",
    ["Steal An Egg"] = "https://www.valkyriehub.net/api/raw/steal-an-egg"
}

local HttpService = game:GetService("HttpService")
local Players     = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlaceId = game.PlaceId
local MapName = Place[PlaceId]

local httpRequest = (syn and syn.request) or (fluxus and fluxus.request) or (http and http.request) or http_request or request

local function fail(reason)
    genv.ValkyrieWhitelisted = false
    warn("[Valkyrie] " .. tostring(reason))
    if KICK_ON_FAIL and LocalPlayer then
        LocalPlayer:Kick("Whitelist: " .. tostring(reason))
    end
    return false
end

-- ── Saved key ──
-- Not every executor exposes a filesystem, so every call is guarded and the
-- loader still works (key required each run) when the API is missing.

local hasFileSystem = typeof(writefile) == "function"
    and typeof(readfile) == "function"
    and typeof(isfile) == "function"
    and typeof(isfolder) == "function"
    and typeof(makefolder) == "function"

-- Keys pasted through some executor editors arrive with invisible passengers: a
-- BOM, zero-width spaces, or hyphens autocorrected into en/em dashes. On screen
-- they are identical to a good key, so the server rejecting one looks like the
-- key itself is wrong.
local function trim(value)
    local s = tostring(value)
    s = s:gsub("\239\187\191", "")           -- BOM (U+FEFF)
    s = s:gsub("\226\128[\139\140\141]", "") -- zero-width space / non-joiner / joiner
    s = s:gsub("\226\128[\144-\149]", "-")   -- U+2010..U+2015 dashes -> plain hyphen
    s = s:gsub("[\"']", "")                  -- quotes dragged along by a sloppy paste
    s = s:gsub("%s", "")                     -- a key never contains whitespace
    return s
end

-- For log lines: enough of the key to tell two keys apart, not enough to reuse.
local function maskKey(key)
    if #key <= 6 then return string.rep("*", #key) end
    return key:sub(1, 3) .. string.rep("*", #key - 6) .. key:sub(-3)
end

local function ensureFolders()
    if not hasFileSystem then return false end
    return (pcall(function()
        if not isfolder(KEY_FOLDER) then makefolder(KEY_FOLDER) end
        if not isfolder(KEY_SUBFOLDER) then makefolder(KEY_SUBFOLDER) end
    end))
end

local function loadSavedKey()
    if not hasFileSystem then return nil end
    local ok, saved = pcall(function()
        if isfile(KEY_FILE) then return readfile(KEY_FILE) end
        return nil
    end)
    if ok and saved then
        saved = trim(saved)
        if saved ~= "" then return saved end
    end
    return nil
end

local function saveKey(key)
    if not hasFileSystem or not ensureFolders() then return end
    pcall(writefile, KEY_FILE, key)
end

-- Called when the server says the key itself is bad, so a stale saved key does
-- not lock the player out of ever entering a new one.
local function forgetKey()
    if typeof(delfile) == "function" then pcall(delfile, KEY_FILE) end
end

-- Executors disagree about which table a loader's getgenv() write actually lands
-- in -- on some of them the loader's getgenv() and the chunk's getgenv() are not
-- the same table at all, and users reasonably reach for _G instead. Read every
-- global table there is rather than betting on one.
local function collectEnvs()
    local envs, seen = {}, {}

    local function add(t)
        if typeof(t) == "table" and not seen[t] then
            seen[t] = true
            envs[#envs + 1] = t
        end
    end

    add(genv)
    add(_G)
    add(shared)

    if typeof(getgenv) == "function" then
        local ok, t = pcall(getgenv)
        if ok then add(t) end
    end
    if typeof(getrenv) == "function" then
        local ok, t = pcall(getrenv)
        if ok then add(t) end
    end

    return envs
end

local KEY_NAMES = { "License", "LicenseKey", "Key", "ValkyrieKey" }
local KEY_SOURCE = "none"

local function readProvidedKey()
    for _, env in ipairs(collectEnvs()) do
        for _, name in ipairs(KEY_NAMES) do
            local ok, value = pcall(function() return env[name] end)
            if ok and type(value) == "string" then
                local cleaned = trim(value)
                if cleaned ~= "" then
                    KEY_SOURCE = "global." .. name
                    return cleaned
                end
            end
        end
    end
    return nil
end

local KEY = readProvidedKey()
local KEY_FROM_STORAGE = false
if not KEY then
    KEY = loadSavedKey()
    KEY_FROM_STORAGE = KEY ~= nil
    if KEY then KEY_SOURCE = "key.txt" end
end
KEY = KEY and trim(KEY) or ""

local function getHWID()
    -- Support can pin a machine's id by hand when an executor reports a new one.
    if type(genv.ValkyrieHWID) == "string" and genv.ValkyrieHWID ~= "" then
        return genv.ValkyrieHWID
    end

    -- A table constructor whose first entry is nil makes ipairs stop before the
    -- first iteration, so the old list silently skipped get_hwid on every
    -- executor that lacks gethwid. Index it directly instead.
    local candidates = { gethwid, get_hwid }
    for i = 1, 2 do
        local fn = candidates[i]
        if typeof(fn) == "function" then
            local ok, h = pcall(fn)
            if ok and h and tostring(h) ~= "" then return tostring(h) end
        end
    end
    local ok, id = pcall(function()
        return game:GetService("RbxAnalyticsService"):GetClientId()
    end)
    if ok and id and tostring(id) ~= "" then return tostring(id) end
    return "unknown"
end

-- request() is tried first because it reports the status code, but a failure
-- there must fall through to game:HttpGet rather than giving up: on some
-- executors request() is present and simply refuses HTTPS or the host.
local function httpGet(url)
    if httpRequest then
        local ok, res = pcall(httpRequest, { Url = url, Method = "GET" })
        if ok and res and res.Body then return res.Body end
    end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok then return body end
    return nil
end

-- The script endpoint only serves executors, and it decides that from the
-- User-Agent. game:HttpGet carries Roblox's own UA, so it must be tried first --
-- an executor's request() sends the executor's UA and gets an HTML error page.
local function fetchScript(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and body and body ~= "" then return body end

    if httpRequest then
        local ok2, res = pcall(httpRequest, {
            Url = url,
            Method = "GET",
            Headers = { ["User-Agent"] = "Roblox/WinInet" },
        })
        if ok2 and res and res.Body then return res.Body end
    end
    return nil
end

-- An HTML body means the endpoint rejected us and served an error page. Parsing
-- it as Lua would only produce a confusing syntax error.
local function htmlReason(body)
    local head = string.lower(string.sub(body, 1, 400))
    if not (string.find(head, "<!doctype", 1, true) or string.find(head, "<html", 1, true)) then
        return nil
    end
    if string.find(body, "ไม่พบสคริปต์", 1, true) then
        return "Script not found on the server (wrong slug in Scripts table)"
    end
    return "Server refused the script request (not public/active, or blocked executor)"
end

-- Asks each endpoint in turn and returns the first decoded verdict. An endpoint
-- that answers -- valid or not -- ends the walk: only an unreachable endpoint,
-- or one that replies with something that is not JSON, falls through to the next.
local function askServer(query)
    local lastError = "Can't connect to the server."
    for _, endpoint in ipairs(ENDPOINTS) do
        local body = httpGet(endpoint .. query)
        if body then
            local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
            if ok and type(data) == "table" then
                return data
            end
            warn("[Valkyrie] " .. endpoint .. " did not return JSON: " .. string.sub(tostring(body), 1, 300))
            lastError = "Bad response from the server."
        end
    end
    return nil, lastError
end

local function checkKey()
    if KEY == "" or KEY == "PUT-YOUR-KEY-HERE" then
        return fail('Key Not Found. Set getgenv().LicenseKey = "YOUR-KEY" above the loader and run again.')
    end

    local hwid = getHWID()
    -- place_id rides along with the map name: it is plain digits, so it survives
    -- executors that mangle the escaping of everything else in the query string.
    local query = ("?token=%s&map=%s&place_id=%d&hwid=%s"):format(
        HttpService:UrlEncode(KEY), HttpService:UrlEncode(MapName), PlaceId, HttpService:UrlEncode(hwid)
    )

    local data, err = askServer(query)
    if not data then
        return fail(err)
    end

    if not data.valid then
        -- Printed before the kick, because the kick dialog cannot say which key
        -- was actually sent -- which is the one thing needed to tell a bad key
        -- apart from a key the loader never received.
        warn(("[Valkyrie] rejected: %s | source=%s | len=%d | key=%s | hwid=%s")
            :format(tostring(data.error), KEY_SOURCE, #KEY, maskKey(KEY), hwid))

        -- The key is only wrong in these two cases. "No Permission" and
        -- "Invalid HWID" mean the key is fine, so it stays saved.
        local keyIsBad = data.error == "Invalid Key" or data.error == "Key Not Found"
        if KEY_FROM_STORAGE and keyIsBad then
            forgetKey()
        end

        if data.error == "Invalid Key" then
            return fail("Invalid Key")
        elseif data.error == "Invalid HWID" then
            return fail("Invalid HWID (reset it in Discord, then run again)")
        elseif data.error == "Key Not Found" then
            return fail("Key Not Found")
        elseif data.error == "No Permission" then
            return fail("You don't own " .. MapName .. ". Please purchase this map first.")
        else
            return fail(data.error or "Invalid or expired key")
        end
    end

    -- Verified: remember it so the next run needs no getgenv().License.
    if not KEY_FROM_STORAGE then
        saveKey(KEY)
    end

    genv.ValkyrieWhitelisted = true
    genv.ValkyrieUser = data
    return true
end

if not MapName then
    fail("game not support!")
    return
end

if not checkKey() then return end

local scriptUrl = Scripts[MapName]
if not scriptUrl then
    fail("Script not found for map: " .. MapName)
    return
end

local body = fetchScript(scriptUrl)
if not body then
    fail("Can't load the script.")
    return
end

local reason = htmlReason(body)
if reason then
    fail(reason)
    return
end

local chunk, err = loadstring(body)
if not chunk then
    fail("Script error: " .. tostring(err))
    return
end

chunk()
