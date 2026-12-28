extends GdUnitTestSuite
## 대장 필살 '다 맞으면' 합 = 표시 안에서 다 맞았을 때의 합 (사용자 12-14 "대장 필살기는 50%로 하자, 어려움·지옥에 높일 거를 남겨 둬야지"):
## 가득 찬 체력에서 큰 박자 사슬의 모든 고리를 그 예고(본 공격 자리나 함께 깔린 표시) 안에서 맞으면 주인 영웅 최대 체력의 약 50%가 빠진다 (보통; 어려움 65·지옥 80, pilsal_level_mult).
## 사슬 한 타 = roundi(최대 체력 × BossFrame.chain_frac) — 데이터 피해로 올리지 않는다 (BossFrame.hit_damage).
## 반지름 0인 고리는 본 공격이 아무도 안 치고 표시만 친다 (37): 표시 밖에 서 있던 영웅은 이 합보다 덜 깎이는 것이 맞다.
## 칠 자리가 없는 고리(반지름 0에 표시도 없음)는 합에 안 들고, 사슬에 있으면 실패한다.
## 와키자카(피하기 시험 틀): 잡기가 맞으면 곧장 마지막 칼 (잡기 + 칼), 잡기를 피하면 빠른 두 타 + 칼 — 큰 쪽이 50%.
## [pilsal-total] 줄 (보고용): 고리마다 몫과 합.

## 전장, 우두머리, 주인 영웅.
const CASES := [
	["hansan_1592", "waegun_commander", "yi_sun_sin"],
	["myeongnyang_1597", "myeongnyang_kurushima", "yi_sun_sin"],
	["noryang_1598", "noryang_shimazu", "yi_sun_sin"],
	["manchuria_395", "boss_general", "gwanggaeto"],
	["yodong_402", "yodong_murongxi", "gwanggaeto"],
	["silla_relief_400", "silla_relief_chief", "gwanggaeto"],
	["gyeongbokgung_1433", "jurchen_chieftain", "sejong"],
	["tsushima_1419", "tsushima_pirate_chief", "sejong"],
	["four_garrisons_1443", "four_garrisons_chief", "sejong"],
	["chochungdo", "cc_frog", "shin_saimdang"],
	["chochungdo2_garden", "chochungdo2_mantis", "shin_saimdang"],
	["mukpodo_garden", "mukpodo_squirrel", "shin_saimdang"],
]
## 고른 난이도별 목표 (보통 50·어려움 65·지옥 80, BossFrameData.pilsal_level_mult).
const TARGETS := [0.5, 0.65, 0.8]
const SLACK := 0.03  # 타마다 반올림 (사임당 90: 사마귀 5타 지옥 78%, 개구리 어려움 67%)


## 사슬 고리 (실제로 끼우는 첫 공격부터 follow_up — 메인 승인 12-16: 접은 첫 칸(fold_head 부르기·자세)은 외침 박자로, 고리가 아님).
static func links(bb: BigBeatData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var x := bb.start_attack()
	while x and out.size() < 8:
		out.append(x)
		x = x.follow_up
	return out


## 이 고리의 예고 안에서 맞을 수 있나: 본 공격에 넓이가 있거나, 함께 깔린 표시가 있다.
static func lands(d: EnemyAttackData) -> bool:
	return d.kind != EnemyAttackData.Kind.SLAM or d.radius > 0.0 or d.marks != null


## 고리마다 그 예고 안에서 맞은 합 (최대 체력 hp 대비 몫). 표시의 피해는 그 공격의 몫과 같다 (BossMark.spawn → damage_for).
static func total(f: BossFrameData, ls: Array, hp: int, mode: int = 0) -> float:
	var sum := 0
	for d: EnemyAttackData in ls:
		if not lands(d):
			continue
		sum += roundi(hp * BossFrame.chain_frac(f, d) * BossFrame.level_mult(f, mode))
	return float(sum) / hp


## 우두머리마다 [이름, 틀, 사슬] — 와키자카는 시험 설정마다 (지금 = 출시, 빠름·아주 빠름 = 시험 빌드 고르기).
static func variants(boss: EnemyData) -> Array:
	var s := BossModePick.mode_set()
	if s == null or boss.id != s.boss_id:
		return [[String(boss.id), boss.boss_feel.frame, boss.boss_feel.big_beat]]
	var out := []
	for m: BossModeData in s.modes:
		var d := BossModePick.with_mode(boss, m)
		out.append(["%s/%s" % [boss.id, m.id], d.boss_feel.frame, d.boss_feel.big_beat])
	return out


func _hp(hero: String) -> int:
	return (load("res://data/heroes/%s.tres" % hero) as HeroData).max_hp


func test_every_commander_pilsal_takes_half_on_normal() -> void:
	for c: Array in CASES:
		for v: Array in variants(load("res://data/enemies/%s.tres" % c[1]) as EnemyData):
			_check(v[0], v[1], links(v[2]), c[2])


func _check(name: String, f: BossFrameData, ls: Array[EnemyAttackData], hero: String) -> void:
	for d in ls:
		assert_bool(lands(d)).override_failure_message("%s: 예고 없는 고리" % name).is_true()
	var hp := _hp(hero)
	var paths := {"all": ls}
	if f.pilsal_dodge:  # 잡기가 맞으면 곧장 칼 / 잡기를 피하면 나머지
		paths = {"grab": [ls[0], ls[-1]], "no_grab": ls.slice(1)}
	for mode in TARGETS.size():
		var worst := 0.0
		var parts := PackedStringArray()
		for k in paths:
			var t := total(f, paths[k], hp, mode)
			if f.pilsal_answer and f.pilsal_answer.trap:  # 이만주: 사슬 앞에 덫으로 꾀는 도약들 (답을 다 놓쳤을 때)
				t += f.pilsal_answer.trap.leap_frac * f.pilsal_answer.trap.leaps * BossFrame.level_mult(f, mode)
			worst = maxf(worst, t)
			parts.append("%s %d hits %.0f%%" % [k, (paths[k] as Array).size(), t * 100.0])
		print("[pilsal-total] %-27s %-13s mode %d hp %d frac %.3f | %s" % [name, hero, mode, hp, f.pilsal_hit_frac, " | ".join(parts)])
		var want: float = TARGETS[mode]
		assert_float(worst).override_failure_message("%s mode %d pilsal total %.2f" % [name, mode, worst]).is_between(want - SLACK, want + SLACK)

