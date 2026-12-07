class_name UpgradeCardHints
extends RefCounted
## 고르기 전 미리 보기 (사용자 12-08 카드 개편 '나'): 패 한 장에 '고르면 무엇이 열리는지' 짧은 줄 (순수 계산, 글만).
##   기술 단계 문턱: 이 패로 3·4단계가 열리면 "기술 3단계 · 1.3배 · 큰 장면", 한 장 모자라면 "1장 더면 기술 3단계 · …"
##   짝 첫 반쪽: 짝의 한쪽인데 아직 상대가 없으면 "짝 반쪽 · <짝 이름>" (짝이 맞는 패는 지금처럼 패 아래 "짝: …")
##   큰 변형 숫자: 설명 글만 있던 큰 변형에 "<값 이름> +<값>" (UpgradeReadoutData.labels, 초 단위는 seconds)
## 갈래 몇 장째(물결 2/3)는 갈래 변형이 생기는 조각에서 붙인다.


## 패 u의 미리 보기 줄들 (위에서부터). build가 없으면 빈 목록.
static func lines(u: UpgradeDef, build: RunBuild, stacks: Dictionary, steps: int, major: bool) -> PackedStringArray:
	var out := PackedStringArray()
	if u == null or build == null or build.hero == null:
		return out
	if major:
		out.append_array(major_numbers(u))
		return out
	var g := growth_line(u, build, steps)
	if g != "":
		out.append(g)
	var p := pair_half_line(u, build.hero.upgrade_pool, stacks)
	if p != "":
		out.append(p)
	return out


## 기술 단계 문턱 (SkillGrowthData.card_gate): 이 패 steps장으로 패 수가 문턱에 닿아 단계가 오르면 그 단계,
## 아니면 한 장 더 고를 때 오르면 "1장 더면". 패 수 문턱이 없는 단계(경지로 오르는 1·2단계)는 말하지 않는다.
static func growth_line(u: UpgradeDef, build: RunBuild, steps: int) -> String:
	var g := SkillGrowthData.get_default()
	if not (u.max_stacks > 1 or g.count_major_cards):
		return ""
	var sk: SkillDef = null
	for m in u.mods:
		sk = build.target_of(m.target) as SkillDef
		if sk:
			break
	if sk == null or not SkillGrowthData.applies(sk):
		return ""
	steps = maxi(steps, 1)
	var now := g.stage_of(sk.vfx_level)
	var cards := RunBuild.cards_of(sk) + steps
	var raw := RunBuild.raw_of(sk) + u.vfx_level_gain * steps
	var after := g.stage_of(g.gated(raw, cards))
	if after > now and _gated(g, after):
		return _stage_text(g, after)
	var more := g.stage_of(g.gated(raw + u.vfx_level_gain, cards + 1))
	if more > after and _gated(g, more):
		return Loc.t("1장 더면 ") + _stage_text(g, more)
	return ""


static func _gated(g: SkillGrowthData, stage: int) -> bool:
	return stage < g.card_gate.size() and g.card_gate[stage] > 0


static func _stage_text(g: SkillGrowthData, stage: int) -> String:
	var s := Loc.t("기술 %d단계") % stage
	if stage < g.size.size():
		s += " · " + Loc.t("%s배") % String.num(g.size[stage], 2).trim_suffix("0").trim_suffix(".")
	if stage >= g.cutin_stage:
		s += " · " + Loc.t("큰 장면")
	return s


## 짝의 한쪽인데 상대 패를 아직 하나도 못 가졌을 때 (짝이 맞는 패·이미 맞은 짝은 아님).
static func pair_half_line(u: UpgradeDef, pool: UpgradePool, stacks: Dictionary) -> String:
	if pool == null:
		return ""
	for syn in pool.synergies:
		if syn and syn.open() and syn.needs.has(u.id) and not syn.met(stacks) and not syn.holds_all_but(u.id, stacks):
			return Loc.t("짝 반쪽 · ") + Loc.t(syn.title)
	return ""


## 큰 변형의 숫자 줄 (값 이름이 있는 것만): "소용돌이 시간 +2초".
static func major_numbers(u: UpgradeDef) -> PackedStringArray:
	var out := PackedStringArray()
	var d := UpgradeReadout.data()
	for m in u.mods:
		var label := d.label(m.property)
		if label == "" or m.op != StatMod.Op.ADD:
			continue
		var v := String.num(float(m.value), 2).trim_suffix("0").trim_suffix(".")
		var unit := Loc.t("초") if d.seconds.has(m.property) else ""
		out.append("%s +%s%s" % [Loc.t(label), v, unit])
	return out
