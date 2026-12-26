extends "res://tests/test_foe_pairs.gd"
## 지옥에서만 폭을 넓힌 협공 (메인 12-26, FoePairWide): 협공마다 하나만, 피해·예고 길이는 그대로, 나갈 자리가 없으면 원래 폭.

const WIDE := 3.5


func before_test() -> void:
	super()
	pairs.data = pairs.data.duplicate() as FoePairData
	pairs.data.ambush_wide = PackedFloat32Array([1.0, 1.0, WIDE])
	pairs.data.herd_wide = PackedFloat32Array([1.0, 1.0, 1.5])


func _mode(m: int) -> void:
	a.difficulty_mode = m
	b.difficulty_mode = m


func _to_ambush() -> void:
	pairs.pair(a, b)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.AMBUSH)


func test_only_hell_is_wide() -> void:
	for m in 3:
		_mode(m)
		_to_ambush()
		var d := b.attack.data
		assert_float(d.width).is_equal_approx(pairs.data.ambush.width * (WIDE if m == 2 else 1.0), 0.1)
		assert_float(d.windup).is_equal(pairs.data.ambush.windup)
		assert_float(d.length).is_equal(pairs.data.ambush.length)
		_run(4.0, func() -> bool: return pairs.step == FoePairs.Step.REST)
	assert_int(pairs.wide.counts.wide).is_equal(1)
	assert_int(pairs.wide.counts.trap).is_equal(0)


## 짝이 찌르면 몰이의 쓸기는 원래 폭 (협공마다 하나만).
func test_the_sweep_stays_when_the_partner_thrusts() -> void:
	_mode(2)
	pairs.pair(a, b)
	_run(8.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_float(a.attack.data.width).is_equal(pairs.data.herd.width)


## 넓힌 띠도 가장 짧은 내닫기 (광개토 200) 한 칸이면 밖.
func test_one_dash_clears_the_wide_band() -> void:
	_mode(2)
	_to_ambush()
	var dash := (load("res://data/heroes/gwanggaeto.tres") as HeroData).dash_distance
	for side: float in [-1.0, 1.0]:
		assert_bool(b.attack.contains(player.global_position + b.attack.aim_dir.orthogonal() * side * dash)).is_false()


## 걸을 자리도 내닫을 자리도 없으면 원래 폭으로.
func test_no_way_out_keeps_the_old_width() -> void:
	_mode(2)
	var h := player.global_position
	sp.walk_area = PackedVector2Array([h + Vector2(-60, -60), h + Vector2(60, -60), h + Vector2(60, 60), h + Vector2(-60, 60)])
	_to_ambush()
	assert_float(b.attack.data.width).is_equal(pairs.data.ambush.width)
	assert_int(pairs.wide.counts.tight).is_equal(1)
