extends Control
## Screenshot fixture: the loadout menu with a mid-game character.
##   tools/screenshot.sh out.png 1280x720 --scene=res://tests/tools/menu_preview.gd --tab=1

var panel: LoadoutPanel


func _ready() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	Campaign.save_path = "user://preview_campaign.json"
	Campaign.autosave_enabled = false
	Campaign.new_campaign()
	Campaign.add_xp(Campaign.xp_to_reach(14))
	for k in ["str", "str", "str", "vit", "vit", "agi", "dim", "int"]:
		Campaign.spend_attribute(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 14:
		Campaign.loot(ItemDB.roll(rng, 3 + i % 8, i % 4 == 0))
	Campaign.inventory.essence = 46
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	panel = LoadoutPanel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 40
	panel.offset_top = 30
	panel.offset_right = -40
	panel.offset_bottom = -30
	add_child(panel)


func shot_setup(args: Dictionary) -> void:
	await get_tree().process_frame
	panel._tabs.current_tab = int(args.get("tab", "0"))
