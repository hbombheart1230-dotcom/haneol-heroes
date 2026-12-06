extends "res://tools/sim/game_autopilot.gd"
## 진짜 판 자동 조작 + 기술별 피해 몫 (수치표 세션 2026-12-06, 메인 "풀벌레 실제로 센가"). 보고용, 게임 코드는 그대로.
## 적 Health.damaged(applied)를 모두 더하고, 그중 SkillContext.hit을 거친 피해를 기술 id로 가른다:
## SynergyState.active 끝에 '세기만 하는 짝'을 매 틱 붙여 두면 hit 직전 adjust(ctx, en, dmg)가 불린다 → 바로 뒤 그 적의 damaged를 그 기술로.
## 나머지(평타·기술 탄·장판 등 hit을 안 거치는 것) = other. 적 등급: boss(is_boss) · mid(boss_feel) · elite(is_elite) · trash.
## 돌리기 (뽑은 판 폴더에서, make.sh처럼 이 파일은 밖에 둠):
##   HH_HUMAN=1 HH_AP_PORTRAIT=1 HH_AP_STAGE=chochungdo HH_AP_HERO=shin_saimdang HH_AP_SEEDS=11_23 HH_AP_MISS=0.2 \
##   godot --headless --fixed-fps 240 --path <판 폴더> -s <이 파일>
## 결과 줄: [share] <전장>/<영웅> miss <m> seed <s> result <r> <등급> total <피해> | <기술id> <피해> <몫%> ; ...

class Tag extends SynergyEffect:
	var probe: Object

	func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
		probe.pending_en = en.get_instance_id() if en else 0
		probe.pending_id = String(ctx.skill.id) if ctx and ctx.skill else "ctx?"
		return dmg


var pending_en := 0
var pending_id := ""
var _tag_def: SynergyDef
## 등급 → {기술 id: 피해, "_total": 합}
var _acc := {}


func _initialize() -> void:
	_tag_def = SynergyDef.new()
	_tag_def.id = &"_probe_tag"
	var t := Tag.new()
	t.probe = self
	_tag_def.effect = t
	node_added.connect(_on_health_added)
	physics_frame.connect(_keep_tag)
	super._initialize()


func _keep_tag() -> void:
	var a := SynergyState.active
	if a.is_empty() or a[a.size() - 1] != _tag_def:  # 늘 맨 끝 (다른 짝이 고친 뒤의 피해를 본다)
		a.erase(_tag_def)
		a.append(_tag_def)


func _on_health_added(n: Node) -> void:
	if n is Health and n.get_parent() is Enemy:
		(n as Health).damaged.connect(_on_damaged.bind(n.get_parent()))


func _tier(e: Enemy) -> String:
	if e.data == null:
		return "trash"
	if e.data.is_boss:
		return "boss"
	if e.data.boss_feel != null:
		return "mid"
	if e.data.is_elite:
		return "elite"
	return "trash"


func _on_damaged(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int, e: Enemy) -> void:
	if not is_instance_valid(e):
		return
	var src := "other"
	if pending_en != 0 and pending_en == e.get_instance_id():
		src = pending_id
	pending_en = 0
	var d: Dictionary = _acc.get_or_add(_tier(e), {})
	d[src] = int(d.get(src, 0)) + absi(applied)
	d["_total"] = int(d.get("_total", 0)) + absi(applied)


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_acc = {}
	var r: Dictionary = await super._one(st, hero_path, s, miss)
	var lab := "%s/%s" % [_stage, hero_path.get_file().get_basename()]
	for tier in ["trash", "elite", "mid", "boss"]:
		if not _acc.has(tier):
			continue
		var d: Dictionary = _acc[tier]
		var tot := maxi(int(d["_total"]), 1)
		var parts := []
		for k in d.keys():
			if k != "_total":
				parts.append("%s %d %.1f%%" % [k, d[k], 100.0 * d[k] / tot])
		print("[share] %s miss %d%% seed %d result %s %s total %d | %s" % [lab, roundi(miss * 100.0), s, str(r.get("result", "?")), tier, tot, " ; ".join(parts)])
	return r
