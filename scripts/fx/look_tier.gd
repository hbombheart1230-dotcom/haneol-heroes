class_name LookTier
extends RefCounted
## 기술 모습 성장 단계 (HeroLookGrowth): 그 영웅이 처음 이긴 (전장, 난이도) 수, 최대 MAX. 저장은 따로 없다 —
## 난이도별 이긴 무대 기록(GameSettings.level_cleared, DifficultyUnlock.cleared_at)에서 센다 (옛 저장도 그대로).
## 판 시작에 refresh로 영웅마다 단계를 정해 두면 색 띠(VfxRamp)·그림 꾸밈(LookDecor)·소리 겹이 읽는다.

const MAX := 4
## 화면 글 (단계 이름, 외래어 없이).
const NAMES: Array[String] = ["", "물듦", "먹 꼬리", "붓 번짐", "소리 겹"]
const TAIL_FROM := 2
const BLEED_FROM := 3
const LAYER_FROM := 4

## 색 띠 줄(VfxRamp.row)마다 그 영웅의 단계·성장 자료.
static var _tier: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
static var _growth: Array = [null, null, null, null]
## 단계가 막 오른 영웅 (이긴 판 결과에서): 다음 판 첫 기술에 금빛 테. 저장하지 않는다 (앱을 끄면 없음).
static var fresh_hero: StringName = &""
static var _fresh_row: int = -1
## 조각 그림의 첫 기술 금빛 테가 끝나는 때 (색 띠 줄마다, ms).
static var _fresh_pieces_ms: PackedInt64Array = PackedInt64Array([0, 0, 0, 0])


## 처음 이긴 (전장, 난이도) 수.
static func first_clears(hero_id: StringName) -> int:
	var n := 0
	for lv in 3:
		n += DifficultyUnlock.cleared_at(hero_id, lv).size()
	return n


static func of(hero_id: StringName) -> int:
	return mini(first_clears(hero_id), MAX)


## 판 시작: 영웅마다(같이 싸우기 영웅도 색 띠를 쓴다) 단계를 정하고, 막 오른 영웅이 지금 영웅이면 첫 기술 금빛 테.
static func refresh(heroes: Array, current: HeroData = null) -> void:
	reset()
	for h in heroes:
		var hd := h as HeroData
		if hd == null or hd.look_growth == null or hd.look_growth.ramp == null:
			continue
		var row := clampi(hd.look_growth.ramp.row, 0, 3)
		force(row, of(hd.id), hd.look_growth)
		if current and hd.id == current.id and fresh_hero == hd.id and _tier[row] > 0:
			_fresh_row = row
	if current and fresh_hero == current.id:
		fresh_hero = &""


## 모두 0단계 (시험·판 시작 전).
static func reset() -> void:
	_tier = PackedInt32Array([0, 0, 0, 0])
	_growth = [null, null, null, null]
	_fresh_row = -1
	_fresh_pieces_ms = PackedInt64Array([0, 0, 0, 0])
	VfxRamp.deep_rows = PackedInt32Array([0, 0, 0, 0])


## 한 줄의 단계를 바로 정한다 (refresh·시험·도구, row = 색 띠 줄).
static func force(row: int, tier: int, growth: HeroLookGrowth) -> void:
	_tier[row] = clampi(tier, 0, MAX)
	_growth[row] = growth
	VfxRamp.deep_rows[row] = 1 if tier > 0 else 0


## 띠의 영웅 줄 (군대 색 띠 — 대장·정예 그림 — 은 영웅 성장을 따르지 않음: -1). 와키 waki_deep은 row가 비어 0(순신)이라
## 막지 않으면 순신 성장 겹(금빛 테 포함)이 와키 그림에 붙는다 (검토 12-15).
static func _hero_row(ramp: VfxRamp) -> int:
	return -1 if ramp == null or ramp.slot >= VfxRamp.ARMY_SLOT else clampi(ramp.row, 0, 3)


static func tier_for(ramp: VfxRamp) -> int:
	var r := _hero_row(ramp)
	return _tier[r] if r >= 0 else 0


static func growth_for(ramp: VfxRamp) -> HeroLookGrowth:
	var r := _hero_row(ramp)
	return _growth[r] if r >= 0 else null


## 이 띠의 판 첫 기술이면 true (한 번만).
static func take_fresh(ramp: VfxRamp) -> bool:
	var r := _hero_row(ramp)
	if r < 0 or _fresh_row != r:
		return false
	_fresh_row = -1
	return true


## 조각 그림이 첫 기술이면: sec초 동안 그 줄 조각에 금빛 테 (LookDecor.piece).
static func fresh_pieces_until(ramp: VfxRamp, sec: float) -> void:
	var r := _hero_row(ramp)
	if r >= 0:
		_fresh_pieces_ms[r] = Time.get_ticks_msec() + int(sec * 1000.0)


static func pieces_fresh(ramp: VfxRamp) -> bool:
	var r := _hero_row(ramp)
	return r >= 0 and Time.get_ticks_msec() < _fresh_pieces_ms[r]


## 기술을 쓸 때 소리 겹 (4단계): 영웅 자료의 sfx_layer.
static func cast_layer(hero: HeroData) -> void:
	var g := hero.look_growth if hero else null
	if g == null or g.ramp == null or g.sfx_layer == &"" or tier_for(g.ramp) < LAYER_FROM or Feedback.instance == null:
		return
	Feedback.instance.play(g.sfx_layer, 0.2, g.sfx_pitch)


## 이긴 판 결과: 단계가 before보다 올랐으면 결과 화면 한 줄 (아니면 "").
static func rise_line(hero: HeroData, before: int) -> String:
	if hero == null or hero.look_growth == null:
		return ""
	var now := of(hero.id)
	if now <= before:
		return ""
	fresh_hero = hero.id
	return Loc.t("%s의 기술 모습 %d단계 — %s") % [Loc.t(hero.display_name), now, Loc.t(NAMES[now])]
