class_name UpgradeReadout
extends RefCounted
## 강화 패가 바꾸는 값을 "지금 → 고른 뒤"로 계산한다 (순수 로직). 값은 패 데이터(StatMod)와 이번 판 수치(RunBuild)에서.
## 숫자로 못 읽는 패(큰 변형처럼 0에서 켜지는 값)는 빈 목록 → 화면은 설명 한 줄.

const DATA_PATH := "res://data/ui/upgrade_readout.tres"

static var _data: UpgradeReadoutData


static func data() -> UpgradeReadoutData:
	if _data == null:
		_data = load(DATA_PATH) as UpgradeReadoutData
	return _data


## 패의 종류 (첫 번째로 바꾸는 속성으로).
static func kind(u: UpgradeDef) -> StringName:
	if u is FillerCard and (u as FillerCard).kind != &"":
		return (u as FillerCard).kind  # 기본 보상 패: 데이터가 정한 종류 (회복·막기, 12-15)
	if u == null or u.mods.is_empty():
		return data().default_kind
	return data().kind_of(u.mods[0].property)


## 값 줄들: [{label, from, to}] 또는 [{label, text}] (화면 글). steps = 이번에 오르는 단계 수.
## 값은 실제로 쓰이는 크기 (UpgradeEffect.real: 모습 단계 배율, 4타 마무리·자동 2번 배율, 마무리 간격, 상한).
## 판정 크기(범위·폭·길이)는 실제로 커지는 비율 "+47%"로. 패가 기술 모습 단계를 올려 판정이 같이 커지면
## (피해 패라도) 그 기술의 대표 크기 줄을 하나 더, 상한이 걸린 값(풀벌레 수명)이 같이 바뀌면 그 줄도 더 보인다.
## 바뀌지 않는 값과 이 영웅이 쓰지 않는 값(원거리 평타가 없는 영웅의 원거리 피해)은 뺀다.
## 같은 한 줄 이름(shared_labels)을 가진 속성들이 값까지 같거나 하나만 남으면 그 이름으로 한 줄
## (근접·원거리 피해가 같이 오르는 "평타 피해"), 값이 다르면 각자 이름("베기 피해" / "날림 피해").
static func lines(u: UpgradeDef, build: RunBuild, steps: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if u == null or build == null or build.hero == null or u.form_of != &"":
		return out  # 형 패(큰 변형)는 숫자 대신 설명 + UpgradeCardHints.major_numbers 한 줄
	var d := data()
	steps = maxi(steps, 1)
	var shared := {}  # 한 줄 이름 → 첫 줄의 자리
	var members := {}  # 한 줄 이름 → 그 묶음 줄 수
	var after := {}  # 이 패가 건드리는 기술 → 패를 적용해 본 사본
	var said := {}  # 기술 → 이미 보인 속성들
	for m in u.mods:
		var obj := build.target_of(m.target)
		if obj == null or not (m.property in obj) or d.label(m.property) == "" or unused(build, m.property):
			continue
		var cur: Variant = obj.get(m.property)
		if float(cur) == 0.0 and u.max_stacks <= 1:
			return []  # 0에서 켜지는 큰 변형: 숫자 대신 설명 (일반 패는 "0 → 2"처럼 보인다: 칼물결·막기·짧은 멈춤)
		var next: Variant = _applied(m, cur, steps)
		var lv := _levels(u, obj, steps)
		var a := UpgradeEffect.real(build, obj, m.property, cur, lv.x)
		var b := UpgradeEffect.real(build, obj, m.property, next, lv.y, _copy(after, build, u, obj, steps))
		if obj is SkillDef:
			said[obj] = said.get(obj, []) + [m.property]
		if is_equal_approx(a, b):
			if is_equal_approx(b, SkillGrowthData.get_default().free_cap(obj, m.property)):  # 곁 모드: 범위가 끝에 닿았다 (다른 몫은 그대로 붙는다)
				out.append({"label": d.label(m.property), "text": "가장 넓음"})
			continue
		var line := _line(d, obj, m.property, cur, a, b)
		var sl := d.shared_label(m.property)
		if sl != "" and shared.has(sl):
			var first: Dictionary = out[shared[sl]]
			if first.get("from") == line.get("from") and first.get("to") == line.get("to"):
				continue
			members[sl] += 1
		elif sl != "":
			shared[sl] = out.size()
			members[sl] = 1
		if not out.has(line) and not _flat(line):
			out.append(line)
	for sl in shared:
		if members[sl] == 1:
			out[shared[sl]]["label"] = sl
	for obj in after:  # 같이 바뀌는 몫: 모습 단계로 커지는 판정, 상한이 걸린 값
		out.append_array(_side_lines(d, build, u, obj, after[obj], said.get(obj, []), steps))
	return out


## 패 한 장을 steps번 적용한 값.
static func _applied(m: StatMod, cur: Variant, steps: int) -> Variant:
	var next: Variant = cur
	for i in steps:
		next = m.apply_to(next)
	return next


## (지금 모습 단계, 고른 뒤 모습 단계). 기술이 아니면 (0, 0).
static func _levels(u: UpgradeDef, obj: Object, steps: int) -> Vector2i:
	if not (obj is SkillDef):
		return Vector2i.ZERO
	var sk := obj as SkillDef  # 고른 뒤 값도 패 문턱으로 자른다 (경지만으로는 2단계까지)
	return Vector2i(sk.vfx_level, SkillGrowthData.get_default().gated(RunBuild.raw_of(sk) + u.vfx_level_gain * steps,
		RunBuild.cards_of(sk) + steps))


## 패가 건드리는 기술에 이 패의 값들을 적용해 본 사본 (상한 계산용, 기술마다 한 번만 만든다).
static func _copy(after: Dictionary, build: RunBuild, u: UpgradeDef, obj: Object, steps: int) -> SkillDef:
	if not (obj is SkillDef):
		return null
	if not after.has(obj):
		var c := (obj as SkillDef).duplicate() as SkillDef
		for m in u.mods:
			if build.target_of(m.target) == obj and m.property in c:
				c.set(m.property, _applied(m, c.get(m.property), steps))
		after[obj] = c
	return after[obj]


## 한 줄: 판정 크기는 실제 비율, 나머지는 "지금 → 뒤".
static func _line(d: UpgradeReadoutData, obj: Object, prop: StringName, cur: Variant, a: float, b: float) -> Dictionary:
	if UpgradeEffect.is_hit_prop(obj, prop):
		return {"label": d.label(prop), "text": pct(a, b)}
	if typeof(cur) == TYPE_INT:
		return {"label": d.label(prop), "from": d.fmt(prop, roundi(a)), "to": d.fmt(prop, roundi(b))}
	return {"label": d.label(prop), "from": d.fmt(prop, a), "to": d.fmt(prop, b)}


## 반올림하면 안 바뀐 것으로 보이는 줄 ("+0%"): 보이지 않는다. 화폭처럼 단계로는 거의 안 커지고 넓게 패로만 커지는 기술에서 나왔다.
static func _flat(line: Dictionary) -> bool:
	return line.get("text", "") == "+0%"


## 바뀐 비율 글 ("+47%", "-20%").
static func pct(a: float, b: float) -> String:
	if a == 0.0:
		return ""
	var p := roundi((b / a - 1.0) * 100.0)
	return ("+%d%%" % p) if p >= 0 else ("%d%%" % p)


## 패가 말하지 않지만 같이 바뀌는 줄들: 모습 단계로 커지는 대표 판정 크기, 상한이 걸린 값.
static func _side_lines(d: UpgradeReadoutData, build: RunBuild, u: UpgradeDef, obj: SkillDef, copy: SkillDef,
		said: Array, steps: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var lv := _levels(u, obj, steps)
	var hp := UpgradeEffect.main_hit_prop(obj, func(p: StringName) -> bool: return d.label(p) != "")
	var g := SkillGrowthData.get_default()
	if hp != &"" and d.label(hp) != "" and not said.any(func(p: StringName) -> bool: return UpgradeEffect.is_hit_prop(obj, p)):
		var k0 := g.size_for(obj as SkillDef, lv.x, hp)
		var k1 := g.size_for(obj as SkillDef, lv.y, hp)
		var line := {"label": d.label(hp), "text": pct(k0, k1)}
		if not _flat(line):
			out.append(line)
	for cp in obj.capped_props():
		if cp in said or d.label(cp) == "":
			continue
		var a := UpgradeEffect.real(build, obj, cp, obj.get(cp), lv.x)
		var b := UpgradeEffect.real(build, obj, cp, copy.get(cp), lv.y, copy)
		var line := _line(d, obj, cp, obj.get(cp), a, b)
		if not is_equal_approx(a, b) and not _flat(line):
			out.append(line)
	return out


## 이 영웅이 쓰지 않는 평타 값인지 (원거리 평타도 원거리 탭도 없으면 원거리 피해·간격).
static func unused(build: RunBuild, prop: StringName) -> bool:
	if not (prop in [&"ranged_damage", &"ranged_interval"]) or build.hero.attack == null:
		return false
	var kit := build.hero.kit
	return not build.hero.attack.use_ranged and not (kit != null and kit.ranged_taps)
