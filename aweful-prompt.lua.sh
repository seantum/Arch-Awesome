--------------------------------------------------------------------------------
-- Korrigierte prompt.lua für AwesomeWM
--------------------------------------------------------------------------------
local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")

local prompt = {}

-- Sichere Initialisierung und Fehlerbehandlung für Prompt-Eingaben
function prompt.run(args, popup, completion_callback, history_path, history_max, updated_callback)
    args = args or {}
    
    -- Fehlervermeidung bei fehlenden Parametern
    local textbox = args.textbox
    if not textbox then
        return
    end

    awful.prompt.run {
        prompt       = args.prompt or "Run: ",
        textbox      = textbox,
        history_path = history_path or (gears.filesystem.get_cache_dir() .. "/history"),
        history_max  = history_max or 50,
        completion   = completion_callback,
        exe_callback = function(input)
            if not input or input == "" then return end
            if args.exe_callback then
                args.exe_callback(input)
            else
                awful.spawn(input, false)
            end
        end,
        changed_callback = function(input)
            if updated_callback then
                updated_callback(input)
            end
        end
    }
end

return prompt
