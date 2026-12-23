extends SceneTree
## 모든 영웅이 쓰는 그리기 재료의 한 번 값 (µs): InkBatch 도장·획·덩어리, 기술 입자(SkillVfx) 걸음, 별빛살(StarRayFx) 셈.
## 화면 없이 돈다. 앞 SHA에 이 파일만 가져가면 앞뒤를 견줄 수 있다. 줄: [micro] <이름> <µs>

const N := 4000


func _initialize() -> void:
	for warm in 2:  # 첫 바퀴는 버린다
		_batch(warm == 1)
		_particles(warm == 1)
	quit()


func _say(on: bool, label: String, t0: int, n: int) -> void:
	if on:
		print("[micro] %s %.3f" % [label, float(Time.get_ticks_usec() - t0) / n])


func _batch(on: bool) -> void:
	var b := InkBatch.new()
	var xf := Transform2D(0.4, Vector2(10, 20))
	var t := Time.get_ticks_usec()
	for i in N:
		b.stamp(xf, Rect2(-3, -4, 6, 8), Color.RED)
		if i % 100 == 99:
			b.clear()
	_say(on, "stamp", t, N)
	t = Time.get_ticks_usec()
	for i in N:
		b.stroke(Vector2(i, 0), Vector2(i, 30), 4.0, Color.RED)
		if i % 100 == 99:
			b.clear()
	_say(on, "stroke", t, N)
	t = Time.get_ticks_usec()
	for i in N:
		b.blob(Vector2(i, 0), 9.0, Color.RED, float(i % 20))
		if i % 40 == 39:
			b.clear()
	_say(on, "blob", t, N)


func _particles(on: bool) -> void:
	var v := SkillVfx.new()
	var d := (load("res://data/vfx/skill/sejong_meteor.tres") as SkillVfxData).duplicate() as SkillVfxData
	d.life = Vector2(100, 100)
	var t := Time.get_ticks_usec()
	for i in 40:
		v.burst(d, Vector2.ZERO)
	_say(on, "particle_burst(열)", t, 40)
	t = Time.get_ticks_usec()
	for i in 200:
		v.step(0.016)
	_say(on, "particle_step(%d개)" % v.count(), t, 200)
	v.free()
