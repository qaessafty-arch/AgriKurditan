class_name LangTable
extends Translation
## One language's words (Lang). Beyond exact texts it knows texts with
## something filled in: the row "%s is clear" also serves "Sniper Ridge is
## clear", and what was filled in is looked up in its turn. Capitals do not
## matter ("JUMP" is "Jump"). Answers are remembered, so a text costs its
## search once.

const REMEMBER := 600

var _exact := {}          ## english, lower case -> words
var _filled: Array = []   ## [RegEx, words with {0}, {1}…], the most particular first
var _known := {}
## Figures in the language's own hand ("" = as they are): ٠ to ٩.
var figures := ""
## For the tours and tests: a Dictionary here gathers the texts without words.
static var missed: Variant = null
static var _typed: RegEx


func fill(rows: Dictionary, column: int) -> LangTable:
	var slot := RegEx.create_from_string("%[-+0-9.]*[sdf]")
	var special := RegEx.create_from_string("([\\\\^$.|?*+()\\[\\]{}])")
	for english: String in rows:
		var row: Array = rows[english]
		if column >= row.size() or str(row[column]) == "":
			continue
		var found := slot.search_all(english)
		if found.is_empty():
			_exact[english.to_lower()] = str(row[column])
			continue
		var pattern := "(?is)^"
		var at := 0
		var letters := 0
		for m in found:
			var plain := english.substr(at, m.get_start() - at)
			letters += plain.length()
			pattern += special.sub(plain, "\\$1", true)
			pattern += "(.+?)" if m.get_string().ends_with("s") else "([-+0-9.]+)"
			at = m.get_end()
		var rest := english.substr(at)
		letters += rest.length()
		_filled.append([RegEx.create_from_string(pattern + special.sub(rest, "\\$1", true) + "$"), str(row[column]), letters, english.contains("\n")])
	_filled.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return self


func _get_message(source: StringName, _context: StringName) -> StringName:
	return StringName(find(String(source)))


## The words for `text`, "" when this language has none.
func find(text: String) -> String:
	if not _known.has(text):
		if _known.size() >= REMEMBER:
			_known.clear()
		var out := _search(text)
		if missed is Dictionary and out == "" and _has_words(text):
			missed[text] = true
		_known[text] = in_figures(out if out != "" or _has_words(text) else text)
	return _known[text]


## Any letter in it? A bare number needs no row, only its figures.
static func _has_words(text: String) -> bool:
	return text.to_lower() != text.to_upper()


## `text` with its figures in the language's own hand. An address or a
## version (two points or more between figures) stays as it must be typed,
## and so does what follows a Latin letter: a square of the map, a key.
func in_figures(text: String) -> String:
	if figures == "" or text == "":
		return text
	if _typed == null:
		_typed = RegEx.create_from_string("(?s)[A-Za-z]+ ?\\d[\\d.]*|\\d+(?:\\.\\d+){2,}|\\d+|.")
	var out := ""
	for m in _typed.search_all(text):
		var part := m.get_string()
		if not part.is_valid_int() or part.begins_with("-") or part.begins_with("+"):
			out += part
			continue
		for ch in part:
			out += figures[ch.unicode_at(0) - 48]
	return out


func _search(text: String) -> String:
	var out: String = _exact.get(text.to_lower(), "")
	if out != "":
		return out.to_upper() if text.length() > 1 and text == text.to_upper() else out
	var several := text.contains("\n")
	for f: Array in _filled:
		if several and not f[3]:
			continue   # lines under one another are looked up one by one, below
		var m := (f[0] as RegEx).search(text)
		if m:
			var parts := []
			for i in range(1, m.get_group_count() + 1):
				var part := m.get_string(i)
				var words := _search(part) if part.length() < text.length() else ""
				parts.append(words if words != "" else part)
			return str(f[1]).format(parts)
	if several:
		# several texts under one another: each its own
		var lines := text.split("\n")
		var some := false
		for i in lines.size():
			var words := _search(lines[i]) if lines[i] != "" else ""
			some = some or words != ""
			lines[i] = words if words != "" else lines[i]
		return "\n".join(lines) if some else ""
	return ""
