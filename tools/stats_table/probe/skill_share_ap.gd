extends "res://tools/sim/game_autopilot.gd"
## 진짜 판 자동 조작 + 기술별 피해 몫 + 손맛 줄 (수치표 세션 2026-12-06·07). 보고용, 게임 코드는 그대로. 손맛 연구와 같이 쓰는 탐침 하나.
## 피해 몫: 적 Health.damaged(applied)를 모두 더하고, 그중 SkillContext.hit을 거친 피해를 기술 id로 가른다
## (SynergyState.active 끝에 '세기만 하는 짝'을 매 틱 붙여 hit 직전 adjust(ctx, en, dmg)를 받음). 나머지(평타·기술 탄 등) = other.
## 적 등급: boss(is_boss) · mid(boss_feel) · elite(is_elite) · trash.
## 손맛 줄 (판 하나, 적이 있는 틱만, 틱 = 게임 1/60초): 아래 [feel] 줄 칸 설명.
## 돌리기 (뽑은 판 폴더에서, make.sh처럼 이 파일은 밖에 둠):
##   HH_HUMAN=1 HH_AP_PORTRAIT=1 HH_AP_STAGE=chochungdo HH_AP_HERO=shin_saimdang HH_AP_SEEDS=11_23 HH_AP_MISS=0.2 \
##   godot --headless --fixed-fps 240 --path <판 폴더> -s <이 파일>
## 결과 줄:
##   [share] <전장>/<영웅> miss <m> seed <s> result <r> <등급> total <피해> | <기술id> <피해> <몫%> ; ...
##   [feel] <전장>/<영웅> miss <m> seed <s> result <r> fight <초> still <%> atk_speed <배> free_speed <배> hits_s <수>
##          stop_pct <%> stops_min <수> shakes_min <수> dash_min <수> after_dash <%> kills_min <수> unseen_hit <%> casts_min <수>

const ATK_WINDOW := 0.25  ## 영웅 피해가 들어간 뒤 이만큼(초)은 '공격 중'
const STILL_PX := 15.0  ## 이보다 느리면(px/초) 멈춰 있음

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
var _p: Player
## 손맛 셈 (판마다 비움)
var _f := {}
var _last_hit_tick := -100000
var _dash_end_tick := -100000
var _was_stop := false
var _trauma := 0.0


func _initialize() -> void:
	_tag_def = SynergyDef.new()
	_tag_def.id = &"_probe_tag"
	var t := Tag.new()
	t.probe = self
	_tag_def.effect = t
	node_added.connect(_on_added)
	physics_frame.connect(_probe_tick)
	super._initialize()


func _on_added(n: Node) -> void:
	if n is Health and n.get_parent() is Enemy:
		(n as Health).damaged.connect(_on_damaged.bind(n.get_parent()))
		(n as Health).died.connect(_on_died.bind(n.get_parent()))
	elif n is Player:
		_p = n as Player
		_p.dash_started.connect(func(_d: Vector2) -> void: _add("dashes", 1))
		_p.dash_ended.connect(func() -> void: _dash_end_tick = Engine.get_physics_frames())
		(func() -> void:
			if is_instance_valid(_p) and _p.health:
				_p.health.damaged.connect(_on_hurt)).call_deferred()
	elif n is SkillCaster:
		(n as SkillCaster).skill_started.connect(_on_cast)


func _add(k: String, v: float) -> void:
	_f[k] = float(_f.get(k, 0.0)) + v


func _probe_tick() -> void:
	var a := SynergyState.active
	if a.is_empty() or a[a.size() - 1] != _tag_def:  # 늘 맨 끝 (다른 짝이 고친 뒤의 피해를 본다)
		a.erase(_tag_def)
		a.append(_tag_def)
	if _p == null or not is_instance_valid(_p) or not _p.is_inside_tree():
		return
	var fighting := false
	for e in _p.get_tree().get_nodes_in_group(Enemy.GROUP):
		if is_instance_valid(e) and VsTally.on_screen((e as Node2D).global_position, _p.global_position):
			fighting = true
			break
	var stop := GameTime.is_stopped()
	if stop and not _was_stop:
		_add("stops", 1)
	_was_stop = stop
	if Feedback.instance:
		if Feedback.instance.trauma > _trauma + 0.02:
			_add("shakes", 1)
		_trauma = Feedback.instance.trauma
	if not fighting:
		return
	_add("ticks", 1)
	if stop:
		_add("stop_ticks", 1)
	var sp := _p.velocity.length()
	if sp < STILL_PX and not _p.is_dashing():
		_add("still", 1)
	if not _p.is_dashing():
		var rel := sp / maxf(_p.move_speed, 1.0)
		if Engine.get_physics_frames() - _last_hit_tick <= int(ATK_WINDOW * 60.0):
			_add("atk_ticks", 1)
			_add("atk_speed", rel)
		else:
			_add("free_ticks", 1)
			_add("free_speed", rel)


func _on_cast(_slot: int, _def: SkillDef) -> void:
	_add("casts", 1)
	var kit: SkillKit = _p.hero.kit if _p and _p.hero else null
	var win := kit.dash_link_window if kit else 0.45
	if _p and (_p.is_dashing() or Engine.get_physics_frames() - _dash_end_tick <= int(win * 60.0)):
		_add("after_dash", 1)


func _on_hurt(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, applied: int) -> void:
	if applied == 0 or _p == null:
		return
	_add("hurt", absi(applied))
	var best: Enemy = null
	var bd := INF
	for e in _p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en and is_instance_valid(en) and en.global_position.distance_to(_p.global_position) < bd:
			bd = en.global_position.distance_to(_p.global_position)
			best = en
	# [추정] 친 적 = 가장 가까운 적. 탄은 쏜 적이 멀 수 있어 화면 밖 몫이 낮게 나올 수 있음.
	if best and not VsTally.on_screen(best.global_position, _p.global_position):
		_add("hurt_unseen", absi(applied))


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
	if applied != 0:
		_add("hits", 1)
		_last_hit_tick = Engine.get_physics_frames()


func _on_died(_entity: Node, e: Enemy) -> void:
	if is_instance_valid(e) and _tier(e) == "trash":
		_add("kills", 1)


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_acc = {}
	_f = {}
	var r: Dictionary = await super._one(st, hero_path, s, miss)
	var lab := "%s/%s miss %d%% seed %d result %s" % [_stage, hero_path.get_file().get_basename(), roundi(miss * 100.0), s, str(r.get("result", "?"))]
	for tier in ["trash", "elite", "mid", "boss"]:
		if not _acc.has(tier):
			continue
		var d: Dictionary = _acc[tier]
		var tot := maxi(int(d["_total"]), 1)
		var parts := []
		for k in d.keys():
			if k != "_total":
				parts.append("%s %d %.1f%%" % [k, d[k], 100.0 * d[k] / tot])
		print("[share] %s %s total %d | %s" % [lab, tier, tot, " ; ".join(parts)])
	print(_feel_line(lab))
	return r


func _feel_line(lab: String) -> String:
	var g := func(k: String) -> float: return float(_f.get(k, 0.0))
	var sec := maxf(g.call("ticks") / 60.0, 0.01)
	var mins := sec / 60.0
	return "[feel] %s fight %.0f still %.1f atk_speed %.2f free_speed %.2f hits_s %.2f stop_pct %.1f stops_min %.1f shakes_min %.1f dash_min %.1f after_dash %.1f kills_min %.1f unseen_hit %.1f casts_min %.1f" % [
		lab, sec, 100.0 * g.call("still") / maxf(g.call("ticks"), 1.0),
		g.call("atk_speed") / maxf(g.call("atk_ticks"), 1.0), g.call("free_speed") / maxf(g.call("free_ticks"), 1.0),
		g.call("hits") / sec, 100.0 * g.call("stop_ticks") / maxf(g.call("ticks"), 1.0), g.call("stops") / mins,
		g.call("shakes") / mins, g.call("dashes") / mins, 100.0 * g.call("after_dash") / maxf(g.call("casts"), 1.0),
		g.call("kills") / mins, 100.0 * g.call("hurt_unseen") / maxf(g.call("hurt"), 1.0), g.call("casts") / mins]
