class_name RunBuild
extends RefCounted
## 이번 판 전용 영웅 수치 사본. 성장(UpgradeDef)을 여기에 적용한다.
## 원본 .tres는 공유 리소스라 건드리지 않는다 (다음 판·다른 노드에 번지지 않게).

var hero: HeroData
var player: Player
var caster: SkillCaster
var attack: AutoAttack
## 이번 판에 적용한 패 (UpgradeDef.id → 횟수): 패 짝(SynergyState)을 센다.
var picked: Dictionary = {}
## 입은 차례 그대로 (경지 오름 능력치 포함): 적장 사냥이 다음 전장에서 다시 입힌다.
var order: Array[StringName] = []
## 두 줄이 다 차서 변형 고르기를 기다리는 기술 칸들 (FormSides, 32).
var pending_forms: Array[StringName] = []
## 짝패(PairCards)가 손에 나온 횟수 (UpgradeDef.id → 횟수).
var pair_shown: Dictionary = {}
## 변형 두 장이 손에 나온 횟수 (기술 칸 → 횟수, FormSides).
var form_shown: Dictionary = {}
## 손으로 고른 변형 (기술 칸 → UpgradeDef.id).
var form_taken: Dictionary = {}
var _finishing := false
## 고른 영웅의 판인지 (같이 싸우는 영웅이면 거짓 — 판 상태를 건드리지 않음).
var own: bool = true


const META_BASE_HERO := &"hero_base"


## 영웅 데이터를 복사해 플레이어·기술·기본 공격이 사본을 쓰게 연결한다.
## 내부 하위 리소스(기술·기본 공격·구성)만 복사하고 텍스처·스프라이트 시트는 공유한다.
## own_run = false: 같이 싸우는 영웅 (AllyHero) — 같은 사본 길이되 고른 영웅의 판 상태(패 짝·막기)는 건드리지 않는다.
func begin(p_player: Player, p_caster: SkillCaster, p_attack: AutoAttack, own_run: bool = true) -> void:
	player = p_player
	caster = p_caster
	attack = p_attack
	own = own_run
	picked.clear()
	order.clear()
	pending_forms.clear()
	pair_shown.clear()
	form_shown.clear()
	form_taken.clear()
	if own_run:
		SynergyState.reset()
	if player == null or player.hero == null:
		return
	player.set_meta(META_BASE_HERO, player.hero)  # 카드가 하나도 안 얹힌 원본 (짝패가 부르는 0장 기술의 바탕)
	hero = player.hero.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	player.hero = hero
	PlayerStats.refresh(player, hero.max_hp)  # 판 시작 시험 스위치(TestToggles)가 바꾼 내닫기 충전 등을 다시 읽는다 (체력은 그대로)
	if caster:
		caster.apply_kit(hero.kit)
	if attack:
		attack.data = hero.attack
	if own_run:
		PlayerGuard.attach(player)


func target_of(name: StringName) -> Object:
	if hero == null:
		return null
	match name:
		&"hero":
			return hero
		&"attack":
			return hero.attack
		&"kit":
			return hero.kit
		&"tap", &"dash", &"charge", &"counter":
			return hero.kit.get(name) if hero.kit else null
	return null


## 성장 하나를 적용한다. 알 수 없는 대상·속성은 건너뛰고 false.
func apply(u: UpgradeDef) -> bool:
	var chosen := u.side != &"" and not _finishing
	if chosen:  # 32: 변형을 고르면 저절로 붙은 완성이 고른 쪽으로 바뀐다
		pending_forms.erase(u.form_of)
		form_shown.erase(u.form_of)
		form_taken[u.form_of] = u.id
		var base := FormSides.auto_of(hero, u.form_of)
		if base != null and int(picked.get(base.id, 0)) > 0:
			if base == u:  # 이미 붙은 완성을 그대로 고름: 값은 다시 얹지 않고 고른 몫(chosen_mods)만 더한다
				_apply_mods(u.chosen_mods)
				picked[u.id] = int(picked.get(u.id, 0)) + 1
				order.append(u.id)  # 고른 것은 남긴다: 다음 전장에서 완성이 저절로 붙은 뒤 이 차례에 고른 몫이 다시 온다
				if caster:
					caster.apply_kit(hero.kit)
				return true
			revert(base)
	var ok := true
	var old_max_hp := hero.max_hp if hero else 0
	var touches_hero := false
	var leveled := {}
	var mods: Array[StatMod] = u.mods + u.chosen_mods if chosen else u.mods
	for m in mods:
		var obj := target_of(m.target)
		if obj == null or not (m.property in obj):
			push_error("RunBuild: %s.%s 없음 (%s)" % [m.target, m.property, u.id])
			ok = false
			continue
		var before: Variant = obj.get(m.property)
		obj.set(m.property, m.apply_to(before))
		if m.scale_with != &"" and m.scale_with in obj:  # +1타: 나눠 치는 총 피해도 같이 (한 타 피해 그대로)
			obj.set(m.scale_with, StatMod.scaled(obj.get(m.scale_with), maxf(float(before), 1.0), float(obj.get(m.property))))
		touches_hero = touches_hero or m.target == &"hero"
		if obj is SkillDef and not leveled.has(obj):  # 강화한 기술은 이펙트도 한 단계 화려하게 (패 수로 3·4단계 문턱)
			leveled[obj] = true
			var sk := obj as SkillDef
			if u.max_stacks > 1 or SkillGrowthData.get_default().count_major_cards:  # 큰 변형(한 번뿐)은 세지 않음 (메인 결정)
				sk.set_meta(&"cards", cards_of(sk) + 1)
			if not SkillRows.on(hero):
				_set_raw(sk, raw_of(sk) + u.vfx_level_gain)
	var finish := SkillRows.add(self, u)
	if finish:  # 넓게 셋 + 많이 셋: 큰 변형이 저절로
		_finishing = true
		apply(finish)
		_finishing = false
	if touches_hero and player:
		player.refresh_stats(old_max_hp)
	picked[u.id] = int(picked.get(u.id, 0)) + 1
	if chosen or not u.auto:  # 저절로 붙는 큰 변형은 여섯째 장을 다시 입힐 때 또 붙는다 (적장 사냥의 다음 전장)
		order.append(u.id)
	SynergyState.refresh(hero.upgrade_pool, picked)
	if own:
		BranchRules.refresh(hero.upgrade_pool, picked)  # 갈래 고유 규칙 (잠긴 갈래, 12-14 '다')
	if caster:
		caster.apply_kit(hero.kit)  # 입력 판정 시간(충전 등)은 캐시되므로 다시 읽힌다
	return ok


## 값만 얹는다 (변형을 그대로 고를 때 고른 몫).
func _apply_mods(list: Array[StatMod]) -> void:
	for m in list:
		var obj := target_of(m.target)
		if obj != null and m.property in obj:
			obj.set(m.property, m.apply_to(obj.get(m.property)))


## 적용한 성장 u의 수치 변화를 되돌린다 (저절로 붙은 완성을 다른 변형으로 바꿀 때).
func revert(u: UpgradeDef) -> void:
	for m in u.mods:
		var obj := target_of(m.target)
		if obj != null and m.property in obj:
			obj.set(m.property, m.revert_to(obj.get(m.property)))
	picked[u.id] = maxi(int(picked.get(u.id, 0)) - 1, 0)
	if caster:
		caster.apply_kit(hero.kit)


## 레벨이 올려 준 기술 모습 단계 (판 안 레벨 → LevelRules.vfx_bonus). 강화로 오른 단계와 더해진다.
var level_vfx: int = 0


## 레벨 보너스를 bonus로 맞춘다: 모든 기술의 모습 단계(SkillDef.vfx_level)에 차이만큼 더한다.
func set_level_vfx(bonus: int) -> void:
	var d := bonus - level_vfx
	if d == 0 or hero == null or hero.kit == null or SkillRows.on(hero):
		return
	level_vfx = bonus
	for slot in [&"tap", &"dash", &"charge", &"counter"]:
		var sk := hero.kit.get(slot) as SkillDef
		if sk:
			_set_raw(sk, maxi(raw_of(sk) + d, 0))


## 문턱 전 모습 단계 값 (경지·패로 쌓인 그대로). 처음엔 vfx_level.
static func raw_of(sk: SkillDef) -> int:
	return int(sk.get_meta(&"raw_vfx", sk.vfx_level))


## 이번 판에 그 기술을 건드린 패 수 (3·4단계 문턱, SkillGrowthData.card_gate).
static func cards_of(sk: SkillDef) -> int:
	return int(sk.get_meta(&"cards", 0))


## 이 패를 steps번 고르면 건드린 기술이 이번 난이도 맨 위 단계를 넘는 문턱에 닿는지 (SkillGrowthData.card_blocked).
## 세지 않는 큰 변형은 해당 없음.
func card_capped(u: UpgradeDef, steps: int) -> bool:
	var g := SkillGrowthData.get_default()
	if u == null or CardFree.on or u.row != &"" or not (u.max_stacks > 1 or g.count_major_cards):  # 곁 모드: 기술당 패 상한 없음
		return false
	if hero and BranchLock.lifts_cap(hero.upgrade_pool, u, picked):  # 잠긴 갈래로 몰면 기술당 패 상한을 넘는다
		return false
	for m in u.mods:
		var sk := target_of(m.target) as SkillDef
		if sk and g.card_blocked(cards_of(sk), maxi(steps, 1)):
			return true
	return false


func _set_raw(sk: SkillDef, raw: int) -> void:
	sk.set_meta(&"raw_vfx", raw)
	sk.vfx_level = SkillGrowthData.get_default().gated(raw, cards_of(sk))
