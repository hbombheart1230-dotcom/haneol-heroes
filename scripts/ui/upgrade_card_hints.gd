class_name UpgradeCardHints
extends RefCounted
## 고르기 전 미리 보기 (사용자 12-08 카드 개편 '나'): 패 한 장에 '고르면 무엇이 열리는지' 짧은 줄 (순수 계산, 글만).
##   기술 단계 문턱: 이 패로 3·4단계가 열리면 "기술 3단계 · 1.3배", 한 장 모자라면 "1장 더면 기술 3단계 · …"
##   짝 첫 반쪽: 짝의 한쪽인데 아직 상대가 없으면 "짝 반쪽 · <짝 이름>" (짝이 맞는 패는 지금처럼 패 아래 "짝: …")
##   큰 변형 숫자: 설명 글만 있던 큰 변형에 한 줄 (UpgradeReadoutData.major_labels, 예: "소용돌이 2초")
##   갈래 규칙 꼬임: 이 패가 갈래 규칙을 바꾸면 "잠기면 칼자국 · 해룡참은 칼자국 2개" (켜진 뒤엔 "칼자국 · …", RuleTwist)
##   갈래 몇 장째: 갈래 변형(BranchDef.reward)이 있는 갈래만 "물결 2/3 · 3장이면 갈래 변형" (BranchReward)


## 패 u의 미리 보기 줄들 (위에서부터). build가 없으면 빈 목록.
static func lines(u: UpgradeDef, build: RunBuild, stacks: Dictionary, steps: int, major: bool) -> PackedStringArray:
	var out := PackedStringArray()
	if u == null or build == null or build.hero == null:
		return out
	if major:
		out.append_array(major_numbers(u))  # 형 닫힘 줄은 패 아래 큰 글 (BranchShow.draw_close_line)
		return out
	var br := branch_line(u, build.hero.upgrade_pool, stacks, applied_steps(u, build, steps))
	if br != "":
		out.append(br)
	var rl := rule_line(u, build.hero.upgrade_pool)
	if rl != "":
		out.append(rl)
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
	var now := g.stage_of(sk.vfx_level)
	var n := applied_steps(u, build, steps)
	var cards := RunBuild.cards_of(sk) + n
	var raw := RunBuild.raw_of(sk) + u.vfx_level_gain * n
	var after := g.stage_of(g.gated(raw, cards))
	if after > now and _gated(g, after):
		return _stage_text(g, after)
	if g.card_blocked(cards, 1):
		return ""  # 다음 한 장은 이 난이도에 안 나온다 (card_capped)
	var more := g.stage_of(g.gated(raw + u.vfx_level_gain, cards + 1))
	if more > after and _gated(g, more):
		return Loc.t("1장 더면 ") + _stage_text(g, more)
	return ""


## 합친 고르기(steps단계)에서 실제로 붙는 단계 수: RunOffers.on_upgrade_chosen처럼 첫 장은 늘, 그 뒤는
## 난이도 맨 위 문턱(card_capped) 앞에서 멈춘다.
static func applied_steps(u: UpgradeDef, build: RunBuild, steps: int) -> int:
	var g := SkillGrowthData.get_default()
	var sk: SkillDef = null
	for m in u.mods:
		sk = build.target_of(m.target) as SkillDef if build else null
		if sk:
			break
	var n := 1
	var cards := (RunBuild.cards_of(sk) if sk else 0) + 1
	var counted := sk != null and (u.max_stacks > 1 or g.count_major_cards)
	for i in maxi(steps, 1) - 1:
		if counted and g.card_blocked(cards, 1):
			break
		cards += 1
		n += 1
	return n


static func _gated(g: SkillGrowthData, stage: int) -> bool:
	return stage < g.card_gate.size() and g.card_gate[stage] > 0


static func _stage_text(g: SkillGrowthData, stage: int) -> String:
	var s := Loc.t("기술 %d단계") % stage
	if stage < g.size.size():
		s += " · " + Loc.t("%s배") % String.num(g.size[stage], 2).trim_suffix("0").trim_suffix(".")
	return s


## 갈래 몇 장째 (갈래 변형이 있는 갈래만). 이 패가 갈래 변형이면 그렇다고.
static func branch_line(u: UpgradeDef, pool: UpgradePool, stacks: Dictionary, steps: int) -> String:
	return ""  # 갈래 글은 안 쓴다 (패 v4, 갈래 코드는 넣은 뒤 따로 지움)
	var br := pool.branch_of(u) if pool else null
	if br == null or br.reward == null:
		return ""
	var name := Loc.t(br.title)
	if u == br.reward:
		return Loc.t("%s 갈래 변형") % name
	if BranchLock.shut(pool, br.id, stacks):  # 다른 갈래로 잠겨 이 갈래 변형은 안 나온다
		return Loc.t("%s 갈래 변형 닫힘") % name
	if int(stacks.get(br.reward.id, 0)) >= br.reward.max_stacks:
		return Loc.t("%s 갈래로 잠김") % name if BranchLock.locked(pool, stacks) == br.id else ""
	var c := BranchReward.count(pool, br, stacks) + mini(maxi(steps, 1), BranchLock.top(pool, u, stacks) - int(stacks.get(u.id, 0)))
	if c >= br.reward_at:
		return Loc.t("다음 고르기에 %s 갈래 변형") % name
	return Loc.t("%s %d/%d · %d장이면 갈래 변형") % [name, c, br.reward_at, br.reward_at]


## 갈래 규칙 꼬임 (RuleTwist.line): 규칙이 켜져 있으면 "<규칙> · <줄>", 아직이면 "잠기면 <규칙> · <줄>". 규칙 끔이면 빈 줄.
static func rule_line(u: UpgradeDef, pool: UpgradePool) -> String:
	if u == null or pool == null or not UpgradeFormsData.get_default().rules_on:
		return ""
	var br := pool.branch_of(u)
	if br == null or br.rule == null or not (br.rule.effect is BranchRule):
		return ""
	var t := (br.rule.effect as BranchRule).twist_of(u.id)
	if t == null or t.line == "":
		return ""
	var pair := [Loc.t(br.rule.title), Loc.t(t.line)]
	return Loc.t("%s · %s") % pair if BranchRules.is_on(br) or CardFree.on else Loc.t("잠기면 %s · %s") % pair  # 곁 모드: 잠금이 없다


## 짝의 한쪽인데 상대 패를 아직 하나도 못 가졌을 때 (짝이 맞는 패·이미 맞은 짝은 아님).
static func pair_half_line(u: UpgradeDef, pool: UpgradePool, stacks: Dictionary) -> String:
	if pool == null:
		return ""
	for syn in pool.synergies:
		if syn and syn.open() and syn.needs.has(u.id) and not syn.met(stacks) and not syn.holds_all_but(u.id, stacks):
			return Loc.t("짝 반쪽 · ") + Loc.t(syn.title)
	return ""


## 큰 변형의 숫자 줄 (UpgradeReadoutData.major_labels가 있는 것만): "소용돌이 2초", 기본 1배 배율은 "피해 ×2".
static func major_numbers(u: UpgradeDef) -> PackedStringArray:
	var out := PackedStringArray()
	var d := UpgradeReadout.data()
	for m in u.mods:
		var label: String = d.major_labels.get(m.property, "")
		if label == "" or m.op != StatMod.Op.ADD:
			continue
		var v := float(m.value) + (1.0 if d.major_times.has(m.property) else 0.0)
		out.append(Loc.t(label) % String.num(v, 2).trim_suffix("0").trim_suffix("."))
	return out


## 형 (FormPick): "고르면 <같은 기술 다른 형> 닫힘". 형 규칙을 끄면 빈 줄.
static func form_line(u: UpgradeDef, pool: UpgradePool) -> String:
	if u == null or u.form_of == &"" or not UpgradeFormsData.get_default().forms_on or CardFree.on:  # 곁 모드: 형이 닫히지 않는다
		return ""
	var names := PackedStringArray()
	for o in FormPick.siblings(pool, u):
		names.append(short_title(o))
	if names.is_empty():
		return ""
	return Loc.t("고르면 %s 닫힘") % ", ".join(names)


## 패 이름의 뒷부분 ("해룡참 · 소용돌이" → "소용돌이").
static func short_title(u: UpgradeDef) -> String:
	var t := Loc.t(u.title)
	var i := t.find(" · ")
	return t.substr(i + 3) if i >= 0 else t
