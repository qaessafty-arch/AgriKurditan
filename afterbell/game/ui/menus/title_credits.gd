class_name TitleCredits
extends PanelContainer
## The credits page of the title screen.

const CREDITS := [
	["Created by", "Q.brz / null-tech"],
	["Game","Afsanay Chiakan is an original game. Its peoples' names, places and the Varn Militia are invented. No characters, dialogue, maps or missions come from any other work."],
	["Story", "What Remains: Aras and Sherko, from the story written by Q.brz."],
	["Rojan villager (CC BY 4.0)", "\"Kurdish Man\" by AlaPasta. From Sketchfab, licensed under Creative Commons Attribution 4.0; scaled, simplified, given a simple skeleton, one patch on the chest painted over."],
	["Fonts", "Barlow, by The Barlow Project Authors, Vazirmatn, by The Vazirmatn Project Authors, and Noto Kufi Arabic, by The Noto Project Authors. SIL Open Font License 1.1."],
	["Characters and animation", "Quaternius: Universal Base Characters, Universal Animation Library. CC0 1.0."],
	["Rojan's men, walks, runs and gestures (MIT)", "Microsoft Rocketbox Avatar Library: heads, hands, clothes and animations, changed and fitted to this game's people. Copyright (c) 2020 Microsoft. Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions: The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."],
	["Environment", "Quaternius: Stylized Nature MegaKit (rocks and grass). CC0 1.0."],
	["Wildlife", "Quaternius: Ultimate Animated Animals, Animal Pack Vol.2 (eagle, and the dog of the history chapters). CC0 1.0."],
	["Wild animals (CC BY-NC 4.0)", "Wolf, fox, bear, wild boar, deer, wild goat and mountain sheep by WildMesh_3D. From Sketchfab, licensed under Creative Commons Attribution-NonCommercial 4.0; joined, scaled, some recoloured, moved by this game."],
	["Sound", "Made for this project, but for the guns, brass and skidding tyres: CC0 recordings by OpenGameArt and Freesound authors, from the package game-sound-effects."],
	["Engine", "Godot Engine, MIT licence."],
]


func setup(back: Callable) -> TitleCredits:
	add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 60
	offset_right = -60
	offset_top = 30
	offset_bottom = -30
	visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var header := PanelHeader.new("Credits", back)
	box.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for entry: Array in CREDITS:
		var head := UITheme.heading(str(entry[0]))
		list.add_child(head)
		var body := UITheme.label(str(entry[1]), UITheme.FONT_BODY, UITheme.TEXT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(body)
		var gap := Control.new()
		gap.custom_minimum_size.y = 14
		list.add_child(gap)
	return self
