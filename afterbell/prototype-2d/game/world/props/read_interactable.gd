class_name ReadInteractable
extends Interactable
## Shows a readable text (notice boards, signs, plaques).

var title_key: String = ""
var body_key: String = ""


func interact(actor: Node) -> void:
	Events.message_requested.emit(tr(title_key), tr(body_key))
	Events.haptic_requested.emit("light")
	super.interact(actor)
