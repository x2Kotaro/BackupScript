-- Valkyrie Relauncher heartbeat — put in the executor's autoexec folder.
-- Hub scripts can report state too:
--   getgenv().ValkyrieRelauncher.report("disconnected", "detail")

local CONFIG = {
    Url = "http://127.0.0.1:7963/hb",
    Interval = 5,
}

local env = getgenv and getgenv() or _G
if env.ValkyrieRelauncher then return end

local httpRequest = (syn and syn.request) or (http and http.request) or http_request or request
if not httpRequest then
    warn("[Relauncher] executor has no request(), heartbeat disabled")
    return
end

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

while not Players.LocalPlayer do task.wait() end
local player = Players.LocalPlayer

local forced -- { status, detail } set by hub scripts
local errorText

local function send(status, detail)
    local body = HttpService:JSONEncode({
        user_id = player.UserId,
        place_id = game.PlaceId,
        job_id = game.JobId,
        status = status,
        detail = detail or "",
    })
    pcall(httpRequest, {
        Url = CONFIG.Url,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = body,
    })
end

env.ValkyrieRelauncher = {
    report = function(status, detail)
        forced = { status, detail }
        task.spawn(send, status, detail)
    end,
    clear = function()
        forced = nil
    end,
}

pcall(function()
    GuiService.ErrorMessageChanged:Connect(function(msg)
        if msg and msg ~= "" then errorText = msg end
    end)
end)

local function errorPrompt()
    local ok, text = pcall(function()
        local prompt = CoreGui.RobloxPromptGui.promptOverlay:FindFirstChild("ErrorPrompt")
        if prompt and prompt.Visible then
            local msg = prompt:FindFirstChild("ErrorMessage", true)
            return msg and msg.Text or "error prompt"
        end
    end)
    return ok and text or nil
end

task.spawn(function()
    while true do
        local status, detail = "ok", ""
        local err = errorPrompt()
        if forced then
            status, detail = forced[1], forced[2]
        elseif err or errorText then
            status, detail = "disconnected", err or errorText
        end
        send(status, detail)
        task.wait(CONFIG.Interval)
    end
end)
