class_name FarIdleTally
extends RefCounted
## 제자리 대장이 멀리 있는 영웅에게 무엇을 하나 (12-25 사용자 "구루시마 멀리 있으면 멍때리지 않게"): 영웅이 FAR px 밖인 시간을 센다 (BossBreakTally가 부름).
## [vs-far] <영웅> mode <난이도> fight <초> far <초> off <그동안 대장이 화면 밖 초> busy <그동안 예고·회복·필살 초> idle <아무것도 안 한 가장 긴 초> gaps3 <3초 넘게 멍한 수>
##   acts <수 이름=횟수,…> stuck <가장 길게 멍할 때 끼워 둔 수> pulls <바람 수> moved <한 번에 끌린 평균 px> hurt2 <바람 뒤 2초 안에 맞은 수>
##   held <안 닿는 이어치기를 쥐고 선 초 (거리 상관없이)> <그 가운데 가장 긴 초> chains <시작한 이어치기>/<끝까지 친 이어치기>
## 12-26: 이어치기를 쥔 시간은 그 타가 닿을 때만 바쁜 것. 전에는 늘 바쁜 것으로 세어, 안 닿는 이어치기를 쥐고 10초 선 것이 안 보였다.

const FAR := 500.0


static func tick(e: Enemy, r: Dictionary, dt: float, p: Player) -> void:
	var a := e.attack
	if p == null or a == null or e.move_speed > 0.0:
		return
	r["_fr_mode"] = e.difficulty_mode
	var held := _chain(e, r, dt, p)
	_pulls(e, r, p)
	var busy := a.state != EnemyAttack.State.READY or (a.is_chaining() and not held) or BossBigBeat.active(e) or e.is_stunned() or e.phase_invuln > 0.0 \
		or BossFrenzyRoar.roaring(e) or bool(r.get("_fr_blow", false))
	var wound := a.state == EnemyAttack.State.WINDUP and a.windup_serial != int(r.get("_fr_ser", -1))
	r["_fr_ser"] = a.windup_serial
	if p.global_position.distance_to(e.global_position) < FAR:
		r["_fr_run"] = 0.0
		return
	r["far_t"] = float(r.get("far_t", 0.0)) + dt
	var half := SpawnPlace.view_half(e.get_parent() as EnemySpawner)
	var off := (e.global_position - p.global_position).abs()
	if off.x > half.x or off.y > half.y:
		r["far_off"] = float(r.get("far_off", 0.0)) + dt
	if wound:
		var acts: Dictionary = r.get("_fr_acts", {})
		var n := _name(a.data)
		acts[n] = int(acts.get(n, 0)) + 1
		r["_fr_acts"] = acts
	if busy:
		r["far_busy"] = float(r.get("far_busy", 0.0)) + dt
		r["_fr_run"] = 0.0
		return
	var was := float(r.get("_fr_run", 0.0))
	r["_fr_run"] = was + dt
	if was < 3.0 and was + dt >= 3.0:
		r["far_gaps"] = int(r.get("far_gaps", 0)) + 1
	if was + dt > float(r.get("far_idle", 0.0)):
		r["far_idle"] = was + dt
		r["_fr_stuck"] = _name(a.data)


## 이어치기: 시작한 수·친 수를 세고, 안 닿는 타를 쥐고 서 있으면 true (묶임·필살·바람·쉼은 빼고).
static func _chain(e: Enemy, r: Dictionary, dt: float, p: Player) -> bool:
	var a := e.attack
	var on := a.is_chaining()
	if on and not bool(r.get("_fr_ch", false)):
		r["ch_n"] = int(r.get("ch_n", 0)) + 1
	elif not on and bool(r.get("_fr_ch", false)) and a.state == EnemyAttack.State.WINDUP:
		r["ch_ok"] = int(r.get("ch_ok", 0)) + 1
	r["_fr_ch"] = on
	var held := on and a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 and a.hold_left <= 0.0 \
		and p.global_position.distance_to(e.global_position) > a.data.trigger_range and not e.is_stunned() \
		and e.phase_invuln <= 0.0 and not BossBigBeat.active(e) and not e.has_meta(&"far_wind_now")
	if held:
		r["held_t"] = float(r.get("held_t", 0.0)) + dt
		r["_fr_held"] = float(r.get("_fr_held", 0.0)) + dt
		r["held_max"] = maxf(float(r.get("held_max", 0.0)), float(r["_fr_held"]))
	else:
		r["_fr_held"] = 0.0
	return held


static func _name(d: EnemyAttackData) -> String:
	if d == null:
		return "-"
	return (d.move_name if d.move_name != "" else d.draw_name if d.draw_name != "" else String(d.resource_name)).replace(" ", "_")


## 바람 (다른 코드가 우두머리에 남긴 셈, 없으면 0).
static func _pulls(e: Enemy, r: Dictionary, p: Player) -> void:
	r["_fr_blow"] = e.has_meta(&"far_wind_now")
	var n := int(e.get_meta(&"far_wind_count", 0))
	var now := EnemyAttack.now_sec()
	var hp := p.health.current if p.health else 0
	if n > int(r.get("far_pulls", 0)):
		r["far_pulls"] = n
		r["_fr_end"] = now + 2.0
		r["far_moved"] = float(r.get("far_moved", 0.0)) + float(e.get_meta(&"far_wind_moved", 0.0))
	if now < float(r.get("_fr_end", 0.0)) and hp < int(r.get("_fr_hp", hp)):
		r["far_hurt2"] = int(r.get("far_hurt2", 0)) + 1
		r["_fr_end"] = 0.0
	r["_fr_hp"] = hp


static func line(hero: String, r: Dictionary) -> String:
	if not r.has("_fr_mode"):
		return ""
	var acts: Dictionary = r.get("_fr_acts", {})
	var said := PackedStringArray()
	for k: String in acts:
		said.append("%s=%d" % [k, acts[k]])
	var n := int(r.get("far_pulls", 0))
	return "\n[vs-far] %s mode %d fight %.1f far %.1f off %.1f busy %.1f idle %.1f gaps3 %d acts %s stuck %s pulls %d moved %.0f hurt2 %d held %.1f %.1f chains %d/%d" % [hero, r["_fr_mode"], float(r.get("boss", 0.0)),
		float(r.get("far_t", 0.0)), float(r.get("far_off", 0.0)), float(r.get("far_busy", 0.0)), float(r.get("far_idle", 0.0)), int(r.get("far_gaps", 0)),
		",".join(said) if not said.is_empty() else "-", String(r.get("_fr_stuck", "-")), n, float(r.get("far_moved", 0.0)) / maxi(n, 1), int(r.get("far_hurt2", 0)),
		float(r.get("held_t", 0.0)), float(r.get("held_max", 0.0)), int(r.get("ch_n", 0)), int(r.get("ch_ok", 0))]
