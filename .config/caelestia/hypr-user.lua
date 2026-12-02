hl.config({
	input = {
		kb_layout = "fr",
	},
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

hl.on("hyprland.start", function()
	hl.exec_cmd("safeeyes")
end)

hl.bind("SUPER + SHIFT + I", hl.dsp.exec_cmd("pkill fuzzel || caelestia emoji -p"))

hl.bind("SUPER + Insert", hl.dsp.exec_cmd("~/.local/bin/voice-toggle.sh"))
hl.bind("SUPER + Delete", hl.dsp.exec_cmd("~/.local/bin/voice-stop.sh"))

hl.bind("CTRL + SUPER + ALT + Left", hl.dsp.window.move({ workspace = "-1" }))
hl.bind("CTRL + SUPER + ALT + Right", hl.dsp.window.move({ workspace = "+1" }))

-- Disable blur for Zen Browser
hl.window_rule({ match = { class = "app.zen_browser.zen" }, no_blur = true, opaque = true })
