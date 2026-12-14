class_name TestCase
extends Node
## Minimal test base. Test files live in res://tests/unit/test_*.gd, extend
## TestCase and define methods named test_*. Methods may await (physics
## frames, signals). Run all tests with tools/run_tests.sh.

var failures: PackedStringArray = []
var current_test := ""


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func fail(msg: String) -> void:
	failures.append("%s: %s" % [current_test, msg])


func assert_true(cond: bool, msg := "expected true") -> void:
	if not cond:
		fail(msg)


func assert_false(cond: bool, msg := "expected false") -> void:
	if cond:
		fail(msg)


func assert_eq(actual: Variant, expected: Variant, msg := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		fail("%s expected <%s> got <%s>" % [msg, str(expected), str(actual)])


func assert_near(actual: float, expected: float, eps: float, msg := "") -> void:
	if absf(actual - expected) > eps:
		fail("%s expected %.3f±%.3f got %.3f" % [msg, expected, eps, actual])


func assert_between(actual: float, lo: float, hi: float, msg := "") -> void:
	if actual < lo or actual > hi:
		fail("%s expected in [%.3f, %.3f] got %.3f" % [msg, lo, hi, actual])


func physics_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
