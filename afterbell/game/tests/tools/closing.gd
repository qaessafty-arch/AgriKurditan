extends Node
## Starts, takes the language after --lang=, and closes: for
## test_zz_languages, which looks at how the program ends.


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			Lang.use(a.trim_prefix("--lang="))
	get_tree().quit()
