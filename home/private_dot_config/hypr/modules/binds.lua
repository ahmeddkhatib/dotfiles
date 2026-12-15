-- █▄▄ █ █▄░█ █▀▄ █▀
-- █▄█ █ █░▀█ █▄▀ ▄█
--
-- Why: every keybinding in one file. Descriptions ("[Group] text") feed the
-- `keyhint` cheat sheet (SUPER+grave). Helper scripts live in ~/.local/bin.
-- Ref: https://wiki.hypr.land/configuring/core/binds/

local apps = require("modules.apps")
local mainMod = "SUPER"
local exec = hl.dsp.exec_cmd

-- bind(keys, action, description, extra options)
local function bind(keys, action, desc, opts)
	opts = opts or {}
	opts.description = desc
	hl.bind(keys, action, opts)
end

local function M(keys)
	return mainMod .. " + " .. keys
end

---- Session ---------------------------------------------------------------
bind(M("L"), exec("pidof hyprlock || hyprlock"), "[Session] lock screen")
bind(M("End"), exec("session-fade uwsm stop"), "[Session] log out")
bind("CONTROL + ALT + Delete", exec("powermenu"), "[Session] power menu")
bind(M("R"), exec("hyprctl reload"), "[Session] reload config")

---- Windows ---------------------------------------------------------------
bind(M("Q"), hl.dsp.window.close(), "[Window] close")
bind("ALT + F4", hl.dsp.window.close(), "[Window] close")
bind(M("F"), hl.dsp.window.fullscreen(), "[Window] toggle fullscreen")
bind(M("S"), hl.dsp.layout("togglesplit"), "[Window] toggle split")
bind(M("Shift + F"), hl.dsp.window.float({ action = "toggle" }), "[Window] toggle floating")
bind("ALT + Tab", hl.dsp.window.cycle_next(), "[Window] cycle focus")

for _, dir in ipairs({ "left", "right", "up", "down" }) do
	bind(M(dir), hl.dsp.focus({ direction = dir }), "[Window] focus " .. dir)
end
-- SUPER+Ctrl+down is taken by "first empty workspace" (see Workspaces):
-- SUPER+Shift+Ctrl+down never reached Hyprland on this laptop.
for _, dir in ipairs({ "left", "right", "up" }) do
	bind(M("CONTROL + " .. dir), hl.dsp.window.move({ direction = dir }), "[Window] move " .. dir, { repeating = true })
end

-- Keyboard resize (30 px steps, held key repeats)
local resize = { right = { 30, 0 }, left = { -30, 0 }, up = { 0, -30 }, down = { 0, 30 } }
for dir, d in pairs(resize) do
	bind(
		M("SHIFT + " .. dir),
		hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }),
		"[Window] resize " .. dir,
		{ repeating = true }
	)
end

-- Mouse: hold SUPER and drag
bind(M("mouse:272"), hl.dsp.window.drag(), "[Window] move with mouse", { mouse = true })
bind(M("mouse:273"), hl.dsp.window.resize(), "[Window] resize with mouse", { mouse = true })

---- Apps ------------------------------------------------------------------
bind(M("Return"), exec(apps.terminal), "[Apps] terminal")
bind(M("D"), exec(apps.fileManager), "[Apps] file manager")
bind(M("B"), exec(apps.browser), "[Apps] browser")
bind(M("E"), exec(apps.editor), "[Apps] editor")
bind(M("SHIFT + Return"), exec("ai-term"), "[Apps] AI agent scratchpad")
bind(M("T"), exec("tutor"), "[Apps] Socratic tutor scratchpad")
bind(M("SHIFT + P"), exec("pomo toggle"), "[Apps] Pomodoro start / pause")

---- Menus (rofi; a second press closes the open menu) ----------------------
local function menu(cmd)
	return exec("pkill -x rofi || " .. cmd)
end
bind(M("A"), exec("rofi-launch launcher"), "[Menu] app launcher")
bind(M("Tab"), exec("rofi-launch window"), "[Menu] window switcher")
bind(M("SHIFT + D"), exec("rofi-launch files"), "[Menu] file browser")
bind(M("SHIFT + T"), menu("theme-pick"), "[Menu] theme picker")
bind(M("SHIFT + W"), menu("wall-pick"), "[Menu] wallpaper picker")
bind(M("SHIFT + G"), menu("gamelauncher"), "[Menu] game launcher")
bind(M("grave"), menu("keyhint"), "[Menu] keybinding cheat sheet")
bind(M("period"), menu("emoji-pick"), "[Menu] emoji to clipboard")
bind(
	M("V"),
	menu("cliphist list | rofi -dmenu -i -display-columns 2 -p clip | cliphist decode | wl-copy"),
	"[Menu] clipboard history"
)

---- Utilities -------------------------------------------------------------
bind(M("Space"), exec("hyprctl switchxkblayout all next"), "[Utility] switch keyboard layout", { locked = true })
bind(M("SHIFT + C"), exec("hyprpicker -an"), "[Utility] colour picker to clipboard")
bind(M("SHIFT + A"), menu("anim-pick"), "[Utility] try animation presets")
bind(M("G"), exec("gamemode toggle && pkill -RTMIN+12 waybar"), "[Utility] game mode on / off")
-- SUPER+Ctrl+arrows move windows; Alt is free. wall-step drops presses mid-switch.
bind(M("ALT + Right"), exec("wall-step next"), "[Utility] next wallpaper")
bind(M("ALT + Left"), exec("wall-step prev"), "[Utility] previous wallpaper")
bind(M("SHIFT + S"), exec("shot region"), "[Screenshot] region")
bind(M("CONTROL + S"), exec("shot freeze"), "[Screenshot] frozen region")
-- locked = also on the lock screen (hyprlock); region/freeze need slurp, so not those
bind(M("P"), exec("shot monitor"), "[Screenshot] focused monitor", { locked = true })
bind("Print", exec("shot all"), "[Screenshot] all monitors", { locked = true })
bind(M("SHIFT + R"), exec("record"), "[Screenshot] record focused monitor")

---- Workspaces ------------------------------------------------------------
for i = 1, 10 do
	local key = tostring(i % 10) -- 10 maps to key 0
	bind(M(key), hl.dsp.focus({ workspace = i }), "[Workspace] go to " .. i)
	bind(M("SHIFT + " .. key), hl.dsp.window.move({ workspace = i }), "[Workspace] move window to " .. i)
	bind(
		M("CONTROL + " .. key),
		hl.dsp.window.move({ workspace = i, follow = false }),
		"[Workspace] move window to " .. i .. " silently"
	)
end

bind(M("SHIFT + CONTROL + Right"), hl.dsp.focus({ workspace = "r+1" }), "[Workspace] next")
bind(M("SHIFT + CONTROL + Left"), hl.dsp.focus({ workspace = "r-1" }), "[Workspace] previous")
bind(M("CONTROL + Down"), hl.dsp.focus({ workspace = "empty" }), "[Workspace] first empty")
bind(M("CONTROL + ALT + Right"), hl.dsp.window.move({ workspace = "r+1" }), "[Workspace] move window to next")
bind(M("CONTROL + ALT + Left"), hl.dsp.window.move({ workspace = "r-1" }), "[Workspace] move window to previous")
bind(M("mouse_down"), hl.dsp.focus({ workspace = "e+1" }), "[Workspace] next (scroll)")
bind(M("mouse_up"), hl.dsp.focus({ workspace = "e-1" }), "[Workspace] previous (scroll)")

---- Hardware keys -----------------
-- locked = also works on the lock screen
local vol_up = exec("osd volume up")
local vol_down = exec("osd volume down")
local vol_mute = exec("osd volume mute")
local hold = { locked = true, repeating = true }

bind("XF86AudioRaiseVolume", vol_up, "[Hardware] volume up", hold)
bind("XF86AudioLowerVolume", vol_down, "[Hardware] volume down", hold)
bind("XF86AudioMute", vol_mute, "[Hardware] mute", { locked = true })
bind("F11", vol_up, "[Hardware] volume up", hold)
bind("F10", vol_down, "[Hardware] volume down", hold)
bind("F9", vol_mute, "[Hardware] mute", { locked = true })
bind("XF86AudioMicMute", exec("osd mic mute"), "[Hardware] mute microphone", { locked = true })

bind("XF86MonBrightnessUp", exec("osd brightness up"), "[Hardware] brightness up", hold)
bind("XF86MonBrightnessDown", exec("osd brightness down"), "[Hardware] brightness down", hold)

bind("XF86AudioPlay", exec("playerctl play-pause"), "[Media] play/pause", { locked = true })
bind("XF86AudioPause", exec("playerctl play-pause"), "[Media] play/pause", { locked = true })
bind("XF86AudioNext", exec("playerctl next"), "[Media] next", { locked = true })
bind("XF86AudioPrev", exec("playerctl previous"), "[Media] previous", { locked = true })
