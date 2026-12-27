class_name SkillGrowthData
extends Resource
## 강화할수록 기술 모습이 단계적으로 커지고 화려해진다 (사용자: "초반엔 작게 나중엔 크고 화려하게").
## 입력은 SkillDef.vfx_level 하나. 오르는 길: 그 기술 패 한 장마다 +vfx_level_gain(보통 1), 경지 2에 모든 기술 +1 뒤 2경지마다 +1 (LevelRules).
## 경지 오름만으로는 2단계(금빛 고리, 1.0배)까지: 3단계(1.3배·컷인)·4단계(1.45배)는 그 기술 패를 card_gate장 골라야 열리고,
## 4단계는 경지 15(top_open)도 필요하다 (사용자 '다', 2026-12-01). 막힌 몫은 RunBuild가 gated()로 자른다.
## vfx_level → 단계 (stage_from [0,1,3,6,9]): 0 기본 · 1 (1~2) · 2 (3~5) · 3 (6~8) · 4 (9 이상) (판 흐름: 숨① 뒤 1단계, 숨② 뒤 2단계, 숨④ 뒤 최대 — docs/research/skill_growth.md). 단계마다 크기·입자·빛·겹·화면 상한.
## 판정은 SkillDef.growth가 켜진 기술, 그림 단계는 SkillVfxData.growth가 켜진 효과에 (켜지 않은 효과는 예전 level_size 방식).
## 판정도 같은 비율로 (사용자 결정: 보이는 대로 맞게, 성장이 손에도) — 발동 때 hit_props 수치를 size배 한 기술 사본 (scaled_def).

const PATH := "res://data/feel/skill_growth.tres"

## 이 vfx_level부터 그 단계 (오름차순, 첫 값 0).
@export var stage_from: PackedInt32Array = PackedInt32Array([0, 1, 3, 6, 9])
## 단계마다 그 기술 패를 몇 장 골라야 열리나 (stage_from과 같은 칸, 쌓인 수). 3단계 3장·4단계 4장: 예전 고른 패 기록으로
## 우두머리 앞 3단계 기술 44%·4단계 27% (목표 40~55%·15~30%, build/plan 메인 결정 2026-12-01).
@export var card_gate: PackedInt32Array = PackedInt32Array([0, 0, 0, 3, 4])
## 큰 변형(한 판 한 번, max_stacks 1)도 패 수에 넣을지. 끔: 몰아준 기술만 튀게.
@export var count_major_cards: bool = false
## 판정·그림 크기 배율 (기본 0.75는 tests/test_growth_sim.gd 근거). 기본은 지금보다 작게 시작한다.
@export var size: PackedFloat32Array = PackedFloat32Array([0.75, 0.88, 1.0, 1.3, 1.45])
## 입자 수 배율, 빛 세기 배율, 밝기 배율.
@export var count: PackedFloat32Array = PackedFloat32Array([0.6, 1.0, 1.5, 2.2, 2.6])
@export var glow: PackedFloat32Array = PackedFloat32Array([0.6, 1.0, 1.4, 1.9, 2.2])
@export var bright: PackedFloat32Array = PackedFloat32Array([0.9, 1.0, 1.15, 1.3, 1.35])
## 그림 겹 추가 (돌며 겹치는 그림 한 장씩 더).
@export var layers: PackedInt32Array = PackedInt32Array([0, 0, 1, 2, 2])
## 이 단계부터 금빛 고리.
@export var ring_stage: int = 2
## 맨 위 이 수만큼의 단계는 많이 깬 영웅의 판에서만 열린다 (top_open, HeroGrowth가 판 시작에 정한다).
## 성장 0인 판은 우두머리 때 이미 vfx_level 7~14라, 닫아 두지 않으면 성장 0 기준 균형이 바뀐다.
@export var gated_stages: int = 1
## 난이도(보통·어려움·지옥 = EnemySpawner.difficulty_mode)마다 오를 수 있는 맨 위 단계 (모양·판정 크기 모두).
## 사용자 시험판 12: "보통에서 스킬 효과 끝까지 열지 말자" → 보통 3, 어려움·지옥 4. 이 단계를 넘기는 패는 그 난이도에 나오지 않는다 (card_blocked).
@export var max_stage_by_mode: PackedInt32Array = PackedInt32Array([3, 4, 4])
## 화면 너비 대비 상한 (SkillStageFeel.screen_cap 대신). 마지막 단계는 지금(0.58)보다 크게.
@export var screen_cap: PackedFloat32Array = PackedFloat32Array([0.36, 0.46, 0.58, 0.75, 0.75])

## 판정 크기 속성 이름 (있는 것만, 숫자면 size배). 기술 vfx_impact.growth가 켜진 기술에만.
@export var hit_props: PackedStringArray = PackedStringArray(["radius", "outer_radius", "end_burst_radius",
	"star_burst_radius", "min_radius", "max_radius", "width", "length", "line_width", "splash_radius", "fall_size",
	"critter_size", "min_scale", "max_scale", "steer_radius", "bite_radius", "glyph_hit_radius", "touch_radius", "trail_slow_radius", "gather_radius"])

## 두 줄 셈 (SkillRows): 난이도(보통·어려움·지옥)마다 한 줄의 장 수. 셋이나 넷.
@export var row_full_by_mode: PackedInt32Array = PackedInt32Array([3, 3, 3])
## 모으던 기술이 조금 더 잘 뜨게 (31, 메인 12-25): 그 기술의 찬 점이 row_pull_from 이상이면 그 기술 패의 뽑기 가중치 × 난이도별 이 값.
## 1이면 끔. 새 기술·속도·생존 패의 가중치는 그대로라 계속 뜨고, 한 기술의 패는 넓게·많이 둘뿐이라 세 장이 한 기술로 차지 않는다.
@export var row_pull_by_mode: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
@export var row_pull_from: int = 2
## 켜면 아직 안 끝난 기술 가운데 가장 많이 모은 하나에만 (같으면 먼저 모으기 시작한 쪽). 끝나면 다음 기술로 넘어간다.
@export var row_pull_top: bool = false

@export_group("곁 모드 범위 끝 (사용자 12-23)")
## 곁 모드(끝없는 싸움·적장 사냥, CardFree.on)에서만: 모든 패를 끝까지 익혀도 맞는 범위의 끝은 보이는 화면까지.
## 둥근 것·부채 = 영웅에서 닿는 끝(반지름 × 그 기술의 닿는 배율)이 이 값까지. 0이면 끔.
@export var free_radius_cap: float = 340.0
@export var free_radius_props: PackedStringArray = PackedStringArray(["radius", "outer_radius", "end_burst_radius", "star_burst_radius",
	"min_radius", "max_radius", "splash_radius"])
## 긴 것(파도격 등)의 길이는 이 값까지. 0이면 끔.
@export var free_length_cap: float = 700.0
@export var free_length_props: PackedStringArray = PackedStringArray(["length"])
## 그림 띠의 끝 이만큼(px)을 옅게 (화면 안에서 끝나는 띠가 네모로 잘려 보이지 않게, StripTip). 0이면 끔.
@export var free_tip_fade: float = 60.0
## 켜면 곁 모드가 아닌 보통 전장에도 위 범위 끝이 걸린다 (CardFree.cap_all, 12-23; 끝까지 닿으면 화면 밖이라도 맞는다, 12-27). 패 규칙은 그대로.
@export var cap_normal: bool = true
## 부채가 이 각 이하로 좁아진 기술(칼바람 외줄기 = 곧게 뻗는 한 줄)은 둥근 끝(free_radius_cap) 대신 긴 것의 끝(free_length_cap)까지 (12-24: 둥근 끝에 걸려 '두 배 멀리'가 하나도 안 멀어졌음). 0이면 끔.
@export var narrow_cone_deg: float = 60.0

@export_group("발동 연출")
## 발동 순간 화면 흔들림 (단계별, 0이면 없음).
@export var cast_shake: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.08, 0.16, 0.16])
## 발동 순간 더 겹쳐 울리는 소리 (단계별, 빈 이름 = 없음).
@export var cast_sfx: Array[StringName] = [&"", &"", &"gugak_buk", &"gugak_big", &"gugak_big"]

static var _cached: SkillGrowthData
## 이번 판에 맨 위 단계(gated_stages)가 열렸나. 판마다 GrowthApply가 정하고, 시뮬은 reset_globals가 닫는다.
static var top_open: bool = false
## 이번 판 난이도 (StageApply가 판마다 넣는다). -1 = 모름 (시험): 난이도 상한을 걸지 않는다.
static var mode: int = -1


static func get_default() -> SkillGrowthData:
	if _cached == null:
		_cached = load(PATH) as SkillGrowthData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = SkillGrowthData.new()
	return _cached


## vfx_level → 단계 번호 (0 ~ stage_from.size() - 1).
func stage_of(level: int) -> int:
	if SkillRows.packed(level):
		return mini(SkillRows.flair_of(level), stage_from.size() - 1)
	var s := 0
	var last := mini(stage_from.size() - 1 - (0 if top_open else maxi(gated_stages, 0)), mode_cap())
	for i in mini(stage_from.size(), last + 1):
		if level >= stage_from[i]:
			s = i
	return s


## 두 줄 셈에서 한 줄의 장 수 (이번 난이도, 곁 모드·난이도 없음은 끝 값).
func row_full() -> int:
	if row_full_by_mode.is_empty():
		return 3
	var i := row_full_by_mode.size() - 1
	return row_full_by_mode[i if mode < 0 or CardFree.on else mini(mode, i)]


## 모으던 기술의 뽑기 배율 (이번 난이도, 난이도 없음·곁 모드는 끝 값).
func row_pull() -> float:
	if row_pull_by_mode.is_empty():
		return 1.0
	var i := row_pull_by_mode.size() - 1
	return row_pull_by_mode[i if mode < 0 or CardFree.on else mini(mode, i)]


## 이번 난이도의 맨 위 단계 (상한 없으면 마지막 단계).
func mode_cap() -> int:
	var top := stage_from.size() - 1
	if mode < 0 or max_stage_by_mode.is_empty() or CardFree.on:  # 곁 모드: 난이도와 상관없이 맨 위 단계까지
		return top
	return clampi(max_stage_by_mode[mini(mode, max_stage_by_mode.size() - 1)], 0, top)


## 그 기술에 cards장 고른 뒤 steps장 더 고르면 이번 난이도 상한 위 단계의 패 문턱(card_gate)에 닿는지:
## 닿는 패는 이 난이도에 내지 않는다 (모습은 상한에 막혀 빈 패, 위력만 더 오르지 않게).
func card_blocked(cards: int, steps: int) -> bool:
	var next := mode_cap() + 1
	if next >= stage_from.size() or next >= card_gate.size() or card_gate[next] <= 0:
		return false
	return cards + steps >= card_gate[next]


func size_at(level: int) -> float:
	return size[mini(wide_cards(level), size.size() - 1)]


## 판정 크기 배율: 기술이 growth_size를 가지면 그 단계 값, 아니면 공통 size.
func judge_size(d: SkillDef) -> float:
	if d != null and not d.growth_size.is_empty():
		return d.growth_size[mini(wide_cards(d.vfx_level), d.growth_size.size() - 1)]
	return size_at(d.vfx_level)


## 그 기술의 그 경지(level)에서의 크기 배율: growth_size가 있으면 그 단계 값 (judge_size와 같은 셈), 없으면 공통 size_at. 읽는 글·조준 길 폭용.
## prop = 그 속성 (폭만 따로 크는 기술이 있다: SkillDef.width_growth).
func size_for(d: SkillDef, level: int, prop: StringName = &"") -> float:
	if prop == &"width" and d != null and not d.width_growth.is_empty():
		var w := d.width_growth if mode == 0 and not CardFree.on or d.width_growth_hard.is_empty() else d.width_growth_hard
		return w[mini(wide_cards(level), w.size() - 1)]
	if d != null and not d.growth_size.is_empty():
		return d.growth_size[mini(wide_cards(level), d.growth_size.size() - 1)]
	return size_at(level)


func count_at(level: int) -> float:
	return _f(count, level, 1.0) if not SkillRows.packed(level) else count[mini(SkillRows.many_of(level), count.size() - 1)]


func glow_at(level: int) -> float:
	return _f(glow, level, 1.0)


func bright_at(level: int) -> float:
	return _f(bright, level, 1.0)


func cap_at(level: int) -> float:
	return _f(screen_cap, level, 0.58)


func layers_at(level: int) -> int:
	var s := stage_of(level)
	return layers[s] if s < layers.size() else 0


func ring_at(level: int) -> bool:
	return stage_of(level) >= ring_stage


## 크기를 정하는 칸: 두 줄 셈이면 넓게 장 수, 아니면 단계.
func wide_cards(level: int) -> int:
	return SkillRows.wide_of(level) if SkillRows.packed(level) else stage_of(level)


func _f(arr: PackedFloat32Array, level: int, fallback: float) -> float:
	var s := stage_of(level)
	return arr[s] if s < arr.size() else (arr[arr.size() - 1] if not arr.is_empty() else fallback)


## 이 기술이 성장 단계를 쓰는지 (SkillDef.growth).
static func applies(d: SkillDef) -> bool:
	return d != null and d.growth


## 발동 순간: 단계별 흔들림·소리 층 (기술 컷인은 없앰 — 컷인은 영웅 대사 때, 사용자 12-09).
func on_cast(d: SkillDef) -> void:
	if not applies(d):
		return
	var s := stage_of(d.vfx_level)
	if s < cast_shake.size() and cast_shake[s] > 0.0 and d.shake_once <= 0.0:
		Feedback.shake(cast_shake[s])
	if s < cast_sfx.size() and cast_sfx[s] != &"" and Feedback.instance:
		Feedback.instance.play(SoundSlots.skill(cast_sfx[s]), 0.0)


## 발동할 기술: 성장 단계면 판정 크기 속성을 단계 배율로 키운(줄인) 사본, 아니면 그대로. 곁 모드면 범위 끝까지만 (free_cap).
func scaled_def(d: SkillDef) -> SkillDef:
	var c := _scaled_def(d)
	if c is BladeStormSkill:
		return BladeStormStages.apply(c)
	return CounterSlashSkill.staged(c) if c is CounterSlashSkill else c


func _scaled_def(d: SkillDef) -> SkillDef:
	if not applies(d):
		return _free_capped(d, d)
	var k := judge_size(d)
	var top := is_top(d)
	if is_equal_approx(k, 1.0) and not top and d.width_growth.is_empty():
		return _free_capped(d, d)
	var c := d.duplicate() as SkillDef
	for n in hit_props:
		if not (n in c):
			continue
		var v: Variant = c.get(n)
		if typeof(v) == TYPE_FLOAT and float(v) > 0.0:
			c.set(n, minf(float(v) * (size_for(d, d.vfx_level, &"width") if n == "width" else k), width_cap(d, StringName(n))))
	if top:
		add_top(c)
	return _free_capped(c, d)


## 폭의 끝 (SkillDef.width_max, 없으면 INF).
func width_cap(d: SkillDef, prop: StringName) -> float:
	if prop != &"width" or d == null or d.width_max == Vector2.ZERO:
		return INF
	return d.width_max.x if mode == 0 and not CardFree.on else d.width_max.y


## 곁 모드에서 이 속성 값의 끝 (그 밖이면 INF). d = 그 기술 (부채처럼 반지름보다 멀리 닿으면 그만큼 줄여 잡는다).
func free_cap(d: Object, prop: StringName) -> float:
	if not CardFree.range_capped():
		return INF
	if free_length_cap > 0.0 and String(prop) in free_length_props:
		return free_length_cap
	if free_radius_cap > 0.0 and String(prop) in free_radius_props:
		if free_length_cap > 0.0 and narrow_cone_deg > 0.0 and d != null and "cone_deg" in d and float(d.get("cone_deg")) <= narrow_cone_deg:
			return free_length_cap / maxf(float(d.call(&"reach_scale")) if d.has_method(&"reach_scale") else 1.0, 0.01)  # 곧게 뻗는 좁은 부채: 긴 것의 끝
		var end := float(d.get("range_end")) if d != null and "range_end" in d else 0.0  # 기술마다의 끝 (0 = 모두의 끝)
		return (end if end > 0.0 else free_radius_cap) / maxf(float(d.call(&"reach_scale")) if d and d.has_method(&"reach_scale") else 1.0, 0.01)
	return INF


## c의 범위 속성을 끝까지만 (넘는 것이 있을 때만 사본 — src와 같은 것이면 새로 뜬다).
func _free_capped(c: SkillDef, src: SkillDef) -> SkillDef:
	if not CardFree.range_capped() or c == null:
		return c
	for n in free_radius_props + free_length_props:
		if n in c and typeof(c.get(n)) == TYPE_FLOAT and float(c.get(n)) > free_cap(c, StringName(n)):
			if c == src:
				c = src.duplicate() as SkillDef
			c.set(n, free_cap(c, StringName(n)))
	return c


## 맨 위 단계(4단계)이고 '하나 더' 칸이 있나.
func is_top(d: SkillDef) -> bool:
	if SkillRows.packed(d.vfx_level) and row_full() >= stage_from.size() - 1:
		return false  # 넷 + 넷이면 넷째 장이 그 몫 (마지막 한 번 더 없음)
	return not d.top_plus_props.is_empty() and stage_of(d.vfx_level) >= stage_from.size() - 1


## '하나 더': top_plus_props 칸마다 개수 +top_plus (int), 끝 칸 +top_plus (PackedInt32Array), 글 덧붙임 (String).
## 사본(c)에만 — 데이터 원본은 그대로.
static func add_top(c: SkillDef) -> void:
	for n in c.top_plus_props:
		if not (n in c):
			push_warning("top_plus: %s 칸 없음 (%s)" % [n, c.id])
			continue
		var v: Variant = c.get(n)
		match typeof(v):
			TYPE_INT:
				c.set(n, int(v) + c.top_plus)
			TYPE_PACKED_INT32_ARRAY:
				var a: PackedInt32Array = (v as PackedInt32Array).duplicate()  # 묶음 배열은 참조로 넘어간다: 원본 데이터를 바꾸지 않게 사본에
				if not a.is_empty():
					a[a.size() - 1] += c.top_plus
					c.set(n, a)
			TYPE_STRING:
				c.set(n, str(v) + c.top_plus_text)


## 패 문턱으로 자른 모습 단계 (순수): raw = 경지·패로 쌓인 값, cards = 그 기술에 고른 패 수.
## 아직 못 연 단계의 바로 아래 값까지만.
func gated(raw: int, cards: int) -> int:
	for s in mini(stage_from.size(), card_gate.size()):
		if cards < card_gate[s]:
			return mini(raw, maxi(stage_from[s] - 1, 0))
	return raw
