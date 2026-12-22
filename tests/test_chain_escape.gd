extends GdUnitTestSuite
## 이어치기 뒤 타를 무적 없이 피할 수 있나 (메인 12-23: 무적에 기대야만 피하는 공격은 결함). test_chain_floor_45는 바닥 값을, 여기는 실제 나갈 틈을 본다.
## 대장마다 광폭 전·광폭의 뒤 타(사격 빼고)를 내닫기를 읽혀 가장 짧아진 예고로: 반응 .35초 뒤 내닫아 판정 순간 영웅이 밖이어야 한다.
## 셈은 test_shimazu_cross_escape와 같다: 게임 판정(EnemyAttackHit.contains), 자리 둘(대장 몸에 붙은 곳·닿는 거리 가운데),
## 48방향 가운데 나가는 쪽이 있으면 됨, 남은 예고만큼 직선 비례, 주인 영웅.
## 어려움·지옥도 (메인 12-23: 지옥은 똑똑해서 어려운 것이지 못 피해서가 아니다): 무작위 기술 뽑기는 씨앗 SEEDS개로 훑는다.

const REACT := 0.35
const STEP := 0.005
const SEEDS := 12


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


## 게임 길의 우두머리 사본 (DodgeBuild.boss와 같은 차례, 뽑기 씨앗만 고른다).
func _boss_at(st: StageTheme, hero: HeroData, diff: int, seed_n: int) -> EnemyData:
	var b := BossModePick.apply(st.boss)
	b = BossDraw.apply(BossHpScale.for_hero(b, hero), seed_n, -1, DodgeBuild.smarts(st.id, diff, false), diff)
	b = BossSpeed.apply(BossLevels.apply(b, diff))
	var curve := load(DodgeBuild.CURVE) as DifficultyCurve
	return StatBands.scaled(curve.scaled(b, DodgeBuild.tier(st.id, false)), st.id, diff)


func test_normal() -> void:
	_check(0, 1)


func test_hard() -> void:
	_check(1, SEEDS)


func test_hell() -> void:
	_check(2, SEEDS)


func _check(diff: int, seeds: int) -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	add_child(sp)
	sp.set_physics_process(false)
	var target: Node2D = auto_free(Node2D.new())
	add_child(target)
	sp.target = target
	sp.horde_enabled = false
	var bosses := {}
	var bad: Array[String] = []
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var hero := DodgeBuild.home_of(st.id)
		var seen := {}
		for n in range(1, seeds + 1):
			var data := _boss_at(st, hero, diff, n)
			var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
			e.set_physics_process(false)
			e.difficulty_mode = diff
			var lists: Array = [data.patterns]
			for ph in data.phases:
				if ph:
					lists.append(ph.patterns)
			for list: Array in lists:
				for frenzy in [false, true]:
					for root: EnemyAttackData in BossFrenzy.tuned_for(e, list) if frenzy else list:
						_walk(root, data, e.body_radius * e.size_mult, hero, diff, frenzy, seen, bosses, bad)
			e.free()
	assert_int(bosses.size()).is_greater_equal(11)
	assert_array(bad).is_empty()


## 사슬 하나의 뒤 타들을 재서 못 나가는 것을 bad에 넣는다.
func _walk(root: EnemyAttackData, data: EnemyData, body: float, hero: HeroData, diff: int, frenzy: bool,
		seen: Dictionary, bosses: Dictionary, bad: Array[String]) -> void:
	var links := DodgeCalc.chain(root)
	for i in range(1, links.size()):
		var d: EnemyAttackData = links[i]
		if d.kind == EnemyAttackData.Kind.SHOOT:
			continue
		var tell := minf(_shortest(d, data.boss_feel.frame if data.boss_feel else null), TellShowData.get_default().windup_for(d, diff))
		var key := "%s %s %d타%s %.3f r%d l%d w%d" % [data.id, DodgeCalc.label(root), i + 1, " 광폭" if frenzy else "", tell, d.radius, d.length, d.width]
		if seen.has(key):
			continue
		seen[key] = true
		bosses[data.id] = true
		var room := tell - _need(d, body, hero)
		print("[chain-escape] 난이도%d %s 여유 %+.3f" % [diff, key, room])
		if room < STEP:
			bad.append("난이도%d %s (여유 %+.3f)" % [diff, key, room])
