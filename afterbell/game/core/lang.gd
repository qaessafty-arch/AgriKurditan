class_name Lang
extends RefCounted
## The game's languages. The English in the code is the key: every Label and
## Button looks its text up by itself, so a screen needs no change to be
## translated. i18n/words.json holds one row a text, English to
## [Sorani, Kurmanji, Arabic]; a text without a row stays English.
##
## THE TRANSLATIONS ARE DRAFTS: nobody fluent has checked them yet
## (docs/LANGUAGE_REVIEW.md). So the game stays English until the player
## chooses a language ("auto" too), and Settings calls them drafts.

const WORDS := "res://i18n/words.json"
## code -> [its own name, column in WORDS, written right to left]. Our own
## column says the direction: the engine takes Central Kurdish (ckb) for a
## left-to-right language and every Kurdish "ku" for a right-to-left one.
const ALL := {
	"en": ["English", -1, false],
	"ckb": ["کوردی (سۆرانی)", 0, true],
	"kmr": ["Kurdî (Kurmancî)", 1, false],
	"ar": ["العربية", 2, true],
}

## Sorani and Arabic are written here with their own figures. A draft like the
## words: Latin ones are common too, and the reader says which (LANGUAGE_REVIEW).
const FIGURES := {"ckb": "٠١٢٣٤٥٦٧٨٩", "ar": "٠١٢٣٤٥٦٧٨٩"}

const PAGES := &"lang_pages"
## Nodes told `language_changed()` after a change.
const FOLLOW := &"lang_follow"

static var now := "en"
static var _table: LangTable


static func use(code: String) -> void:
	var to := code if ALL.has(code) else "en"
	if to == now and TranslationServer.get_locale() == to:
		return
	if _table:
		TranslationServer.remove_translation(_table)
		_table = null
	now = to
	if int(ALL[to][1]) >= 0:
		_table = LangTable.new().fill((load(WORDS) as JSON).data, int(ALL[to][1]))
		_table.locale = to
		_table.figures = str(FIGURES.get(to, ""))
		TranslationServer.add_translation(_table)
	TranslationServer.set_locale(to)
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		for p: Node in tree.get_nodes_in_group(PAGES):
			(p as Control).layout_direction = direction()
		tree.call_group(FOLLOW, &"language_changed")


## Before the game closes: the engine lets go of its translations after the
## scripts are gone, and a table written in script crashed it there.
static func put_away() -> void:
	if _table:
		TranslationServer.remove_translation(_table)
		_table = null
	now = "en"


## `control` is a page of words: it starts on the side the language is written
## from, now and when the language changes. What is placed by hand (the HUD's
## buttons, the map) is no page and stays where it is.
static func page(control: Control) -> void:
	control.layout_direction = direction()
	control.add_to_group(PAGES)


static func direction() -> Control.LayoutDirection:
	return Control.LAYOUT_DIRECTION_RTL if ALL[now][2] else Control.LAYOUT_DIRECTION_LTR


## A text's words in the chosen language, for text that is drawn, not set.
static func words(text: String) -> String:
	return text if now == "en" or text == "" else String(TranslationServer.translate(text))


## A number, or a text with numbers, for text that is drawn: the words if it
## has any, and the language's own figures either way.
static func figures(text: String) -> String:
	if _table == null or text == "":
		return text
	var out := _table.find(text)
	return _table.in_figures(out if out != "" else text)


static func from_right() -> bool:
	return ALL[now][2]
