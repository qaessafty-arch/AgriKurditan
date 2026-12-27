class_name TitleCredits
extends PanelContainer
## The credits page of the title screen.

const CREDITS := [
	["Created by", "Q.brz / null-tech"],
	["Game","NULL-METHOLOGY is an original game. Its peoples' names, places and the Varn Militia are invented. No characters, dialogue, maps or missions come from any other work."],
	["Story", "What Remains: Aras and Sherko, from the story written by Q.brz."],
	["Rojan villager (CC BY 4.0)", "\"Kurdish Man\" by AlaPasta. From Sketchfab, licensed under Creative Commons Attribution 4.0; scaled, simplified, given a simple skeleton, one patch on the chest painted over."],
	["Fonts", "Barlow, by The Barlow Project Authors, and Vazirmatn, by The Vazirmatn Project Authors. SIL Open Font License 1.1."],
	["Characters and animation", "Quaternius: Universal Base Characters, Universal Animation Library, Modular Character Outfits. CC0 1.0."],
	["Walks, runs and gestures (MIT)", "Microsoft Rocketbox Avatar Library, animations, fitted to this game's people. Copyright (c) 2020 Microsoft. Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions: The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."],
	["Environment", "Quaternius: Stylized Nature MegaKit. ambientCG: brick, stone, wood, plaster and ground materials. CC0 1.0."],
	["Wildlife", "Quaternius: Ultimate Animated Animals, Animal Pack Vol.2 (wolf, eagle, piranha). CC0 1.0."],
	["Houses and deadwood", "The Aegean stone houses, fallen trunks and stumps are modelled for this project with Sculta, an open-source modelling engine (GPL-3.0-or-later)."],
	["Sound", "All sound effects are synthesised for this project."],
	["Engine", "Godot Engine, MIT licence."],
	["In the files, not in the game now (CC BY 4.0)", "\"The Winged Huntress\" by Marcus Rain Skoog (mistrain), from an original concept by Colombe Fretel. From Sketchfab, licensed under Creative Commons Attribution 4.0; re-rigged to the humanoid skeleton, rifle and knife removed, the game's sword in hand."],
	["In the files, not in the game now: animals (CC BY 4.0)", "\"Infernal Magma Hound\" and \"Minotaur Berserker\" by Yury Misiyuk (Tim0). \"Hell Hound\" by Mateus Schwaab (Mehrus), also the Rime Hound. \"Pegasus\" by Batuhan13. \"Prowler Dragon Variant Rig\" by DM-913 (SuperKapoo913). \"Orca (Killer-Whale)\" by planeta-elefante. From Sketchfab, licensed under Creative Commons Attribution 4.0; re-scaled, re-tinted, with auras and motion added."],
	["In the files, not in the game now: buildings and rocks (CC BY 4.0)", "\"Roman Greco Temple Aged\" by mdsz13. \"Doric Order Columns\" by Samuel Francis Johnson (Oneironauticus). \"Old Ruined Temple\" by Muhammet Gündel. \"Pack of old towers in ruins\" by JB3D. \"Cliff\", \"Rockcliff\" and \"Stone Entrance\" by DJMaesen. \"Free_cliff_rock\" by Kwinto. \"lighthouse\" by Lora. From Sketchfab, licensed under Creative Commons Attribution 4.0; scaled and set into the lands."],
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
