class_name BossDmgSlots
extends RefCounted
## 12-22 '표 줄 48 대 첫 패 16 초당 깎기' 가르기 (도구만, HH_AP_STATE=1, RushAp가 부름): 우두머리 싸움 동안
##  - 기술 시작 수 칸별 (SkillCaster.skill_started: tap=1번 4타·dash=2번·charge=4번·counter=3번)
##  - 우두머리가 받은 피해(Health.damaged applied)를 그 순간 표시로 나눔:
##      counter / charge_full = BossSkillBreak 종류 표시 (SkillContext.hit가 피해 직전에 붙임),
##      skill_<칸> = 종류 SKILL (1·2번·덜 모은 4번) — 칸은 가장 최근 시작한 기술 칸 (짐작: 남는 장판·탄은 어긋날 수 있음),
##      hero = 표시 없는 영웅 피해 (HeroRally.from — 평타·기술 탄·남는 것), other = 그 밖 (아군·장치).
## 판 끝 [boss-dmg] 한 줄.

static var _on := false
static var _casts := {}
static var _dmg := {}
static var _last_slot := 0
static var _seed := 0


static func start(m: Node, boss: Enemy, seed: int) -> void:
	_on = true
	_seed = seed
	_casts = {}
	_dmg = {}
	_last_slot = 0
	var h := boss.get_node_or_null("Health") as Health
	if h and not h.damaged.is_connected(_on_damaged):
		h.damaged.connect(_on_damaged.bind(boss))
	var c := m.player.get_node_or_null("SkillCaster") as SkillCaster if m.player else null
	if c and not c.skill_started.is_connected(_on_started):
		c.skill_started.connect(_on_started)


static func _slot_name(slot: int) -> String:
	return ["none", "tap", "dash", "charge", "counter"][clampi(slot, 0, 4)]


static func _on_started(slot: int, _d: SkillDef) -> void:
	if not _on:
		return
	var k := _slot_name(slot)
	_casts[k] = int(_casts.get(k, 0)) + 1
	if slot != SkillCaster.Slot.COUNTER:
		_last_slot = slot


static func _on_damaged(_ent: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int, boss: Enemy) -> void:
	if not _on:
		return
	var kind := BossSkillBreak.pending(boss) if is_instance_valid(boss) else BossSkillBreak.Kind.NONE
	var k := "other"
	if kind == BossSkillBreak.Kind.COUNTER:
		k = "counter"
	elif kind == BossSkillBreak.Kind.FULL:
		k = "charge_full"
	elif kind == BossSkillBreak.Kind.SKILL:
		k = "skill_" + _slot_name(_last_slot)
	elif HeroRally.from != null:
		k = "hero"
	_dmg[k] = int(_dmg.get(k, 0)) + absi(applied)


static func flush() -> void:
	if not _on:
		return
	_on = false
	print("[boss-dmg] seed %d: %s" % [_seed, JSON.stringify({"casts": _casts, "dmg": _dmg})])
