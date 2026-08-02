hl.config({
	input = {
		kb_layout = "fr",
	},
})

hl.on("hyprland.start", function()
	hl.exec_cmd("safeeyes")
end)

hl.bind("SUPER + SHIFT + I", hl.dsp.exec_cmd("pkill fuzzel || caelestia emoji -p"))

hl.bind("CTRL + SUPER + ALT + Left", hl.dsp.window.move({ workspace = "-1" }))
hl.bind("CTRL + SUPER + ALT + Right", hl.dsp.window.move({ workspace = "+1" }))
