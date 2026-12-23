extends GdUnitTestSuite
## 주머니 지도(ReachField) 빠르게 만들기가 예전과 같은 답인지: 예전 함수(아래 그대로 옮김)와 칸마다 견준다. 끊김 12-04.


func _mask(rng: RandomNumberGenerator, w: int, h: int, fill: float) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(w * h)
	for i in w * h:
		m[i] = 1 if rng.randf() < fill else 0
	return m


func test_largest_and_grow_match_the_old_ones_on_random_masks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for t in 40:
		var w := rng.randi_range(2, 60)  # 폭 1은 예전 셈이 위아래 이웃을 빠뜨렸다 (게임 지도는 폭 2 이상)
		var h := rng.randi_range(1, 60)
		var m := _mask(rng, w, h, rng.randf_range(0.2, 0.9))
		var a := ReachField._largest(m, w, h)
		assert_that(a).is_equal(_old_largest(m, w, h))
		var steps := rng.randi_range(0, 4)
		assert_that(ReachField._grow(a, w, h, steps)).is_equal(_old_grow(a, w, h, steps))


## 전장마다 실제 지도: 덩어리·닿는 곳이 예전 셈과 칸마다 같다.
func test_every_stage_field_matches_the_old_build() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres"):
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st == null or st.walk_area.size() < 3:
			continue
		var r := ReachField.build(st.map_blockers, st.walk_area, Rect2(-900, -1400, 1800, 2800), Enemy.ai_data().pocket_hero_r)
		var free := PackedByteArray()
		free.resize(r._w * r._h)
		for j in r._h:
			for i in r._w:
				free[j * r._w + i] = 1 if WalkArea.contains(st.walk_area, r._center(i, j)) else 0
		for c in st.map_blockers:
			var rad := c.z + Enemy.ai_data().pocket_hero_r
			for j in r._h:
				for i in r._w:
					if r._center(i, j).distance_to(Vector2(c.x, c.y)) < rad:
						free[j * r._w + i] = 0
		var main := _old_largest(free, r._w, r._h)
		assert_that(r._main).override_failure_message(f).is_equal(main)
		assert_that(r._reach).override_failure_message(f).is_equal(_old_grow(main, r._w, r._h, int(ceil(Enemy.ai_data().pocket_hero_r / r._px)) + 1))  # 칸 크기는 지도마다 (큰 지도 32, 지금 전장 16)
		n += 1
	assert_int(n).is_greater_equal(4)


## ---- 예전 함수 (scripts/world/reach_field.gd, 72a52311) 그대로 ----

## 이어진 덩어리(4방향) 중 가장 큰 것만 1.
static func _old_largest(free: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var label := PackedInt32Array()
	label.resize(w * h)
	label.fill(0)
	var best_id := 0
	var best_n := 0
	var id := 0
	for s in w * h:
		if free[s] == 0 or label[s] != 0:
			continue
		id += 1
		var n := 0
		var q := [s]
		label[s] = id
		while not q.is_empty():
			var k: int = q.pop_back()
			n += 1
			for nb in [k - 1, k + 1, k - w, k + w]:
				if nb < 0 or nb >= w * h or (absi(k - nb) == 1 and nb / w != k / w):
					continue
				if free[nb] == 1 and label[nb] == 0:
					label[nb] = id
					q.append(nb)
		if n > best_n:
			best_n = n
			best_id = id
	var out := PackedByteArray()
	out.resize(w * h)
	for s in w * h:
		out[s] = 1 if best_id > 0 and label[s] == best_id else 0
	return out


## 덩어리를 steps칸(8방향) 넓힌다.
static func _old_grow(src: PackedByteArray, w: int, h: int, steps: int) -> PackedByteArray:
	var out := src.duplicate()
	var front: Array = []
	for s in w * h:
		if src[s] == 1:
			front.append(s)
	for _step in steps:
		var next: Array = []
		for k: int in front:
			var x := k % w
			var y := k / w
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := x + dx
					var ny := y + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var nb := ny * w + nx
					if out[nb] == 0:
						out[nb] = 1
						next.append(nb)
		front = next
	return out
