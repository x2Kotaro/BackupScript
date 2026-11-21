--!nocheck
-- ========================================================================
--  Generic interceptor -- the way anyone would dump: install hooks, then run
--  ANY loader / script the normal way afterwards (paste it in the executor,
--  autoexec, queue_on_teleport...). Nothing is fetched or run from here, so it
--  shows what actually gets through the real dump guard in the wild.
--
--  Catches every route a script body can take:
--    * loadstring / load            -- every chunk compiled from source
--    * game:HttpGet / HttpGetAsync  -- __namecall AND game.HttpGet(game, ...)
--    * HttpService Get/Post/RequestAsync
--    * request / http_request / syn.request / http.request / fluxus.request
--  STEALTH=true -> newcclosure (islclosure sees the hooks as C closures).
--  Text bodies save as .lua; binary/compressed bodies base64-encode to .b64
--  (writefile corrupts raw NUL bytes). Decode a .b64 with crypt.base64decode.
--  Run once per session; getgenv().VKDUMP.unhook() removes everything.
-- ========================================================================
local STEALTH = true
local genv = getgenv()
if genv.VKDUMP then
    warn("[VKDUMP] already hooked - captured " .. genv.VKDUMP.count() .. " so far -> " .. genv.VKDUMP.dir)
    return
end

local DIR, seen, n = "Valkyrie Hub/vkdump", {}, 0
local unhooks = {}
if typeof(makefolder) == "function" then pcall(makefolder, "Valkyrie Hub") pcall(makefolder, DIR) end
local wrap = (STEALTH and typeof(newcclosure) == "function") and newcclosure or function(f) return f end
local isL  = typeof(islclosure) == "function" and islclosure or function() return "n/a" end

-- base64 encoder: prefer executor native, else pure-lua fallback. Needed
-- because writefile corrupts binary/compressed bodies (gzip HttpGet, sealed
-- payloads with NUL bytes) -- those get a .b64 sidecar that round-trips intact.
local b64enc = (crypt and crypt.base64encode) or (crypt and crypt.base64 and crypt.base64.encode)
            or (syn and syn.crypt and syn.crypt.base64 and syn.crypt.base64.encode)
            or (base64 and base64.encode) or (base64_encode)
if typeof(b64enc) ~= "function" then
    local B = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    b64enc = function(data)
        return ((data:gsub(".", function(c)
            local b, r = c:byte(), ""
            for i = 8, 1, -1 do r = r .. (b % 2 ^ i - b % 2 ^ (i - 1) > 0 and "1" or "0") end
            return r
        end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(x)
            if #x < 6 then return "" end
            local c = 0
            for i = 1, 6 do c = c + (x:sub(i, i) == "1" and 2 ^ (6 - i) or 0) end
            return B:sub(c + 1, c + 1)
        end) .. ({ "", "==", "=" })[#data % 3 + 1])
    end
end

-- binary = has a NUL or a run of non-text bytes; such a body is not valid Lua
-- source and must be stored encoded, not raw.
local function isBinary(body)
    if body:find("\0", 1, true) then return true end
    local _, bad = body:gsub("[^\9\10\13\32-\126]", "")
    return bad > #body * 0.10
end

local function save(tag, body)
    if typeof(body) ~= "string" or #body < 100 then return end
    -- same length can still be a different chunk (polymorphic wrap), so key on
    -- length + head + tail
    local key = #body .. body:sub(1, 64) .. body:sub(-64)
    if seen[key] then return end
    seen[key] = true
    n = n + 1
    local bin = isBinary(body)
    local out, ext = body, "lua"
    if bin then
        local ok, enc = pcall(b64enc, body)
        if ok and typeof(enc) == "string" then out, ext = enc, "b64" end
    end
    local name = ("%s/%02d_%s_%d.%s"):format(DIR, n, tag, #body, ext)
    if typeof(writefile) == "function" then pcall(writefile, name, out) end
    local plain = body:find("DevCameraOcclusionMode", 1, true) ~= nil or body:find("local Players", 1, true) ~= nil
    warn(("[VKDUMP] #%02d %-12s %8d B readable=%s enc=%s -> %s"):format(
        n, tag, #body, tostring(plain), tostring(bin), name))
end

-- hookfunction once per distinct function (request and http_request are often
-- the same function; hooking it twice would save every body twice)
local hookedFns = {}
local function hookFn(fn, tag, make)
    if typeof(fn) ~= "function" or typeof(hookfunction) ~= "function" or hookedFns[fn] then return end
    hookedFns[fn] = true
    local orig
    local ok = pcall(function() orig = hookfunction(fn, wrap(make(function(...) return orig(...) end))) end)
    if not ok or not orig then return end
    table.insert(unhooks, function()
        if typeof(restorefunction) == "function" then pcall(restorefunction, fn) else pcall(hookfunction, fn, orig) end
    end)
    warn(("[VKDUMP] %s hooked (islclosure = %s)"):format(tag, tostring(isL(fn))))
end

local function saveResponse(tag, res)
    if typeof(res) == "string" then
        save(tag, res)
    elseif typeof(res) == "table" then
        save(tag, rawget(res, "Body") or rawget(res, "body"))
    end
end

-- loadstring / load: whatever wraps or seals the body, it ends up here as source
for _, name in ipairs({ "loadstring", "load" }) do
    local fn = rawget(genv, name) or getfenv()[name]
    hookFn(fn, name, function(call)
        return function(src, ...)
            save(name, src)
            return call(src, ...)
        end
    end)
end

-- executor HTTP functions: fetches that bypass game:HttpGet
local reqs = {
    rawget(genv, "request") or request,
    rawget(genv, "http_request") or http_request,
    syn and syn.request,
    http and http.request,
    fluxus and fluxus.request,
}
for i = 1, 5 do
    hookFn(reqs[i], "request", function(call)
        return function(opts, ...)
            local res = table.pack(call(opts, ...))
            saveResponse("request", res[1])
            return table.unpack(res, 1, res.n)
        end
    end)
end

-- game.HttpGet(game, url) / local get = game.HttpGet: goes through the function
-- object itself, not __namecall
for _, name in ipairs({ "HttpGet", "HttpGetAsync" }) do
    local ok, fn = pcall(function() return game[name] end)
    if ok then
        hookFn(fn, "game." .. name, function(call)
            return function(self, ...)
                local res = table.pack(call(self, ...))
                saveResponse("httpget", res[1])
                return table.unpack(res, 1, res.n)
            end
        end)
    end
end

-- __namecall: game:HttpGet(...) and HttpService:GetAsync/PostAsync/RequestAsync
do
    local watch = {
        HttpGet = "httpget", HttpGetAsync = "httpget",
        HttpPost = "httppost", HttpPostAsync = "httppost",
        GetAsync = "getasync", PostAsync = "postasync", RequestAsync = "requestasync",
    }
    local old
    local function hook(self, ...)
        local tag = watch[getnamecallmethod()]
        -- Pass every other call straight through: `local ret = old(...)` keeps
        -- only the first return value and breaks multi-return methods
        -- (TweenService:SmoothDamp, Raycast helpers...) all over the game.
        if not tag then return old(self, ...) end
        local res = table.pack(old(self, ...))
        saveResponse(tag, res[1])
        return table.unpack(res, 1, res.n)
    end
    if typeof(hookmetamethod) == "function" then
        old = hookmetamethod(game, "__namecall", wrap(hook))
        table.insert(unhooks, function() hookmetamethod(game, "__namecall", old) end)
    elseif typeof(getrawmetatable) == "function" then
        local mt = getrawmetatable(game)
        if typeof(setreadonly) == "function" then pcall(setreadonly, mt, false) end
        old = rawget(mt, "__namecall"); mt.__namecall = wrap(hook)
        table.insert(unhooks, function() mt.__namecall = old end)
    end
    warn("[VKDUMP] __namecall hooked")
end

genv.VKDUMP = {
    dir = DIR,
    count = function() return n end,
    unhook = function()
        for i = #unhooks, 1, -1 do pcall(unhooks[i]) end
        table.clear(unhooks)
        genv.VKDUMP = nil
        warn("[VKDUMP] unhooked. captured " .. n .. " file(s) -> " .. DIR)
    end,
}

warn("[VKDUMP] hooks ready (STEALTH=" .. tostring(STEALTH) .. "). Run any loader / script now; captures go to " .. DIR)
