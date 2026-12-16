class_name ChapterCard
extends CanvasLayer
## "Chapter Three — The Bronze Shore": a title card that fades in over a
## dark band, holds, and fades out. Emits `done`.

signal done

var _root: Control


static func show_chapter(parent: Node, n: int) -> ChapterCard:
	var c := ChapterCard.new()
	parent.add_child(c)
	c._build(n)
	return c


func _build(n: int) -> void:
	layer = 25
	var data := ChapterData.get_chapter(n)
	var accent := ThemeRegistry.accent(ChapterData.dimension_of(n))
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(_root)
	var band := ColorRect.new()
	band.color = Color(0.02, 0.02, 0.04, 0.82)
	band.set_anchors_preset(Control.PRESET_FULL_RECT)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(band)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	_root.add_child(v)
	for row: Array in [["CHAPTER %s" % ChapterData.ordinal_word(n).to_upper(), 20, accent],
			[data.title, 52, UITheme.CREAM], [data.place, 22, UITheme.MUSTARD],
			["DIMENSION: %s" % String(ArtStyle.of(n).get("name", "")).to_upper(), 20, Color(String(ArtStyle.of(n).get("tint", "ffffff"))).lightened(0.25)],
			[String(ArtStyle.of(n).get("tag", "")), 18, UITheme.CREAM], ["", 10, UITheme.CREAM], [data.epigraph, 18, UITheme.MUTED]]:
		var l := UITheme.label(row[0], row[1], row[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(minf(900, _root.get_viewport_rect().size.x - 60), 0)
		v.add_child(l)
	_root.modulate.a = 0.0
	var reduced: bool = Settings.get_value("ui/reduced_motion")
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.5)
	tw.tween_interval(2.6 if not reduced else 2.0)
	tw.tween_property(_root, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		done.emit()
		queue_free())
	Sfx.play_ui(&"chapter_fanfare", -2.0)
