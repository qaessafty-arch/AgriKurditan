extends TestCase


func test_running_drains_and_exhausts() -> void:
	var s := Stamina.new()
	var ran := 0
	for i in 600:  # up to 10 s at 60 Hz, until first exhaustion
		if s.tick(1.0 / 60.0, true):
			ran += 1
		if s.exhausted:
			break
	assert_true(s.exhausted, "should be exhausted after a long sprint")
	assert_between(ran / 60.0, 4.0, 5.0, "sprint seconds at 22/s from 100")
	assert_false(s.tick(1.0 / 60.0, true), "cannot run while exhausted")


func test_regen_after_delay_and_recovery() -> void:
	var s := Stamina.new()
	while not s.exhausted:
		s.tick(0.1, true)
	s.tick(0.3, false)
	assert_eq(s.value, 0.0, "no regen during the delay")
	for i in 60 * 3:
		s.tick(1.0 / 60.0, false)
	assert_true(s.value >= s.recover_at, "regenerated past the recovery threshold")
	assert_false(s.exhausted, "exhaustion clears past recover_at")
	assert_true(s.tick(1.0 / 60.0, true), "can run again")


func test_never_exceeds_bounds() -> void:
	var s := Stamina.new()
	for i in 1000:
		s.tick(0.1, false)
	assert_eq(s.value, s.max_value)
