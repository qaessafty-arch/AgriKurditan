class_name TouchScroll
extends RefCounted
## Lists that move under a finger. A ScrollContainer only sees a drag that
## its children let through, and buttons (and plain controls) keep every
## press for themselves: a list made of buttons could not be scrolled at all
## on a phone. Everything inside a ScrollContainer that only wants to be
## tapped now passes the drag on; the container takes the press back from a
## button once the finger has moved past the dead zone.
## Watched for the whole game, so no page has to remember it.

const DEAD_ZONE := 14


static func watch(tree: SceneTree) -> void:
	tree.node_added.connect(_added)


static func _added(n: Node) -> void:
	if not n is Control:
		return
	if n is ScrollContainer:
		(n as ScrollContainer).scroll_deadzone = DEAD_ZONE
	elif (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP and _only_tapped(n) and _in_scroll(n):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		if n is OptionButton:     # opens on letting go, or every drag that starts there opens it
			(n as OptionButton).action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE


## Sliders, text fields and controls with a drag of their own (the map) keep it.
static func _only_tapped(c: Control) -> bool:
	return not (c is Range or c is LineEdit or c is TextEdit or c is ItemList or c is Tree or c is TabBar) \
			and (c is BaseButton or not c.has_method(&"_gui_input"))


static func _in_scroll(c: Control) -> bool:
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false
