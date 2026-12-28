extends StormShadowWorld


func test_probe() -> void:
	var e := _enemy_at(Vector2(0, -150))
	_cast()
	var s := _storm()
	print("PROBE lvl=", s.vfx_level, " full=", _full(), " n=", s.cut_count(1.0), " total=", s.cut_total(1.0), " extra=", s.extra_cuts, " share=", s.final_share)
	var last := 0
	for i in ceili((s.cut_total(1.0) + 0.3) / DT):
		_tick(Vector2.ZERO)
		var t := _taken(e)
		if t != last:
			print("PROBE tick ", i, " +", t - last, " total ", t)
			last = t
	assert_int(1).is_equal(1)
