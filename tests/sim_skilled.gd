class_name SimSkilled
extends RefCounted
## '잘하는 봇' (시험판 10 사용자 "봇은 왜 죽어?", 2026-12-01): 지금 봇이 사람보다 약한 까닭을 메운 봇.
## 지금 봇 (확인한 것):
##   - 반격을 거의 안 쓴다: 게임은 피한 뒤 탭이 반격(SkillCaster._instant_slot)인데 봇은 늘 combo_tap()이라 반격 시간을 건너뜀.
##   - 내닫아 치기를 안 쓴다: StageSim.dash_attack 기본 끔 → 내닫기는 피할 때만, 둘째 기술(내닫아 치기)은 우연히만.
##   - 패는 무작위 셋 중 첫 장 (RunGrowth), 큰 변형도 첫 장.
## 이 봇: 반격 시간이 열리면 바로 반격, 내닫기가 차면 적 쪽으로 내닫아 친다, 패는 아래 점수로 고른다.
## 기본 균형 봇 (메인 OK 2026-12-02): 판 안 성장 + 이 봇 + 서툰 봇 놓침 30%. HH_BOT=plain이면 예전 봇 (첫 판 하한 보고).
## 시험이 직접 on을 바꿀 수 있다 (test_skilled_bot_sim의 A·B·C).

static var on: bool = default_on()
## 이번 판 반격 수 (보고용, 켜짐·꺼짐 둘 다 셈 — count로 잇는다).
static var counters: int = 0


## 매 틱 (StageSim·BossSim): 반격 시간이면 반격. 냈으면 true (그 틱 탭은 하지 않음).
static func tick(c: SkillCaster) -> bool:
	if not on or c == null or not c.is_counter_open():
		return false
	c.cast(SkillCaster.Slot.COUNTER)
	return true


## 반격 수 세기 (꺼진 봇도 우연히 나간 반격을 센다).
static func count(c: SkillCaster) -> void:
	counters = 0
	if c and not c.skill_cast.is_connected(_on_cast):
		c.skill_cast.connect(_on_cast)


static func _on_cast(slot: SkillCaster.Slot, _hits: int) -> void:
	if slot == SkillCaster.Slot.COUNTER:
		counters += 1


## 패 고르기 (켜졌을 때): 이미 고른 기술에 몰아주기(같은 대상 패 수) + 기술 패 우대 + 반격·모으기 조금 더,
## 막기는 체력이 반 아래일 때만 크게, 이동 속도는 낮게. 꺼졌으면 첫 장 (지금 봇).
static func pick(choices: Array, build: RunBuild) -> UpgradeDef:
	if choices.is_empty():
		return null
	if not on or choices.size() == 1:
		return choices[0]
	var best: UpgradeDef = choices[0]
	var best_s := -INF
	for u: UpgradeDef in choices:
		var s := _score(u, build)
		if s > best_s:
			best_s = s
			best = u
	return best


static func _score(u: UpgradeDef, build: RunBuild) -> float:
	if u.mods.is_empty():
		return 0.0
	var t: StringName = u.mods[0].target
	var prop: StringName = u.mods[0].property
	var s := 0.0
	if t in [&"tap", &"dash", &"charge", &"counter"]:
		s = 2.0 + _focus(t, build)
		if t in [&"counter", &"charge"]:
			s += 1.0
	elif prop == &"guard_charges":
		var p := build.player
		var low := p != null and p.health != null and p.health.current < p.health.max * 0.5
		s = 4.0 if low else 0.5
	elif prop == &"move_speed":
		s = 0.2
	else:
		s = 1.5  # 공격 속도·충전 등
	return s


## 같은 대상(기술)에 이미 고른 패 겹 수.
static func _focus(target: StringName, build: RunBuild) -> float:
	var n := 0
	for u: UpgradeDef in build.hero.upgrade_pool.upgrades:
		if not u.mods.is_empty() and u.mods[0].target == target:
			n += int(build.picked.get(u.id, 0))
	return n


## 기본 켜짐 여부 (시험이 on을 바꾼 뒤 되돌릴 값).
static func default_on() -> bool:
	return OS.get_environment("HH_BOT") != "plain"
