extends GdUnitTestSuite
## 이어치기 뒤 타를 무적 없이 피할 수 있나 (메인 12-23: 무적에 기대야만 피하는 공격은 결함). test_chain_floor_45는 바닥 값을, 여기는 실제 나갈 틈을 본다.
## 대장마다 광폭 전·광폭의 뒤 타(사격 빼고)를 내닫기를 읽혀 가장 짧아진 예고로: 반응 .35초 뒤 내닫아 판정 순간 영웅이 밖이어야 한다.
## 셈은 test_shimazu_cross_escape와 같다: 게임 판정(EnemyAttackHit.contains), 자리 둘(대장 몸에 붙은 곳·닿는 거리 가운데),
## 48방향 가운데 나가는 쪽이 있으면 됨, 남은 예고만큼 직선 비례, 주인 영웅, 보통.

const REACT := 0.35
const STEP := 0.005


func after_test() -> void:
	BossSim.reset_globals()


func _gets_out(a: EnemyAttack, start: Vector2, hero: HeroData, windup: float) -> bool:
	var k := clampf((windup - REACT) / hero.dash_duration, 0.0, 1.0)
	for i in 48:
		if not EnemyAttackHit.contains(a, start + Vector2.from_angle(TAU * i / 48.0) * hero.dash_distance * k):
			return true
	return false


## 두 자리 모두에서 나갈 수 있는 가장 짧은 예고 (초).
func _need(d: EnemyAttackData, body: float, hero: HeroData) -> float:
	var reach := d.length if d.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST] else d.radius
	var need := REACT
	for spot: float in [body + 22.0, reach * 0.5]:
		var a := EnemyAttack.new(d)
		a.aim_origin = Vector2.ZERO
		a.aim_dir = Vector2.DOWN
		a.target_point = Vector2(0, spot)
		while need < 2.0 and not _gets_out(a, a.target_point, hero, need):
			need += STEP
	return need


## 읽혔을 때 가장 짧은 예고 (BossFrameRead.aim: 몫 피해 수는 chain_min_tell 바닥도).
func _shortest(d: EnemyAttackData, f: BossFrameData) -> float:
	if f == null or f.read_window <= 0.0 or d.strike_at_self:
		return d.windup
	return minf(maxf(f.read_min_windup, f.chain_min_tell) if d.frame_hp_frac > 0.0 else f.read_min_windup, d.windup)


func test_every_boss_follow_up_can_be_dashed_out_of() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	add_child(sp)
	sp.set_physics_process(false)
	var target: Node2D = auto_free(Node2D.new())
	add_child(target)
	sp.target = target
	sp.horde_enabled = false
	var bosses := {}
	var bad := PackedStringArray()
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var hero := DodgeBuild.home_of(st.id)
		var data := DodgeBuild.boss(st, hero, 0)
		var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
		e.set_physics_process(false)
		var f: BossFrameData = data.boss_feel.frame if data.boss_feel else null
		var lists: Array = [data.patterns]
		for ph in data.phases:
			if ph:
				lists.append(ph.patterns)
		var seen := {}
		for list: Array in lists:
			for frenzy in [false, true]:
				for root: EnemyAttackData in BossFrenzy.tuned_for(e, list) if frenzy else list:
					var links := DodgeCalc.chain(root)
					for i in range(1, links.size()):
						var d: EnemyAttackData = links[i]
						if d.kind == EnemyAttackData.Kind.SHOOT:
							continue
						var tell := _shortest(d, f)
						var key := "%s %s %d타%s %.3f" % [data.id, DodgeCalc.label(root), i + 1, " 광폭" if frenzy else "", tell]
						if seen.has(key):
							continue
						seen[key] = true
						bosses[data.id] = true
						var need := _need(d, e.body_radius * e.size_mult, hero)
						print("[chain-escape] %s need %.3f 여유 %+.3f" % [key, need, tell - need])
						if tell - need < STEP:
							bad.append("%s (여유 %+.3f)" % [key, tell - need])
		e.free()
	assert_int(bosses.size()).is_greater_equal(11)  # 오이당·구루시마도 이어치기가 있다
	assert_array(Array(bad)).is_empty()
