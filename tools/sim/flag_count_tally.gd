class_name FlagCountTally
extends RefCounted
## 와키 군기 수 재기 (12-25 사용자 "깃발 수가 들쑥날쑥"): 필살 답 창이 열린 순간과 닫힌 순간, 군기를 꽂은 순간을 한 줄씩 (BossBreakTally가 부름).
## [flags] open <차례> mode <난이도> n <수> pair <가장 가까운 두 군기 px> off <화면 밖 수> arrow <그 화살표 사이 가장 작은 각> hero <영웅에서 px 목록> left <창 초>
## [flags] close <차례> mode <난이도> from <시작 수> broke <꺾은 수> <all 다 꺾은 초 | late> · [flags] plant mode <난이도> <전> -> <후> pair <px>


static func gap(at: Array) -> float:
	var out := INF
	for i in at.size():
		for j in i:
			out = minf(out, (at[i] as Vector2).distance_to(at[j]))
	return out


## 화면 밖 군기를 가리키는 화살표들 사이의 가장 작은 각 (도).
static func arrow_gap(off: Array) -> float:
	var out := INF
	for i in off.size():
		for j in i:
			out = minf(out, rad_to_deg(absf((off[i] as Vector2).angle_to(off[j]))))
	return out


static func tick(e: Enemy, r: Dictionary, p: Player) -> void:
	if p == null or not BossFlagSweep.applies(e):
		return
	var at := BossFlag.live(e).map(func(w: Enemy) -> Vector2: return w.global_position)
	var was := int(r.get("_fl_n", 0))
	if at.size() > was:
		print("[flags] plant mode %d %d -> %d pair %.0f" % [e.difficulty_mode, was, at.size(), gap(at)])
	r["_fl_n"] = at.size()
	var on := BossPilsalAnswer.answering(e)
	var now := EnemyAttack.now_sec()
	if on and not bool(r.get("_fl_on", false)):
		r["_fl_no"] = int(r.get("_fl_no", 0)) + 1
		r["_fl_from"] = at.size()
		r["_fl_t"] = now
		r["_fl_done"] = -1.0
		var half := SpawnPlace.view_half(e.get_parent() as EnemySpawner)
		var off := at.map(func(v: Vector2) -> Vector2: return v - p.global_position).filter(func(v: Vector2) -> bool: return absf(v.x) > half.x or absf(v.y) > half.y)
		print("[flags] open %d mode %d n %d pair %.0f off %d arrow %.0f hero %s left %.1f" % [r["_fl_no"], e.difficulty_mode, at.size(), gap(at), off.size(), arrow_gap(off),
			"/".join(at.map(func(v: Vector2) -> String: return str(roundi(v.distance_to(p.global_position))))), float(e.get_meta(BossPilsalAnswer.UNTIL, now)) - now])
	if on and at.is_empty() and float(r["_fl_done"]) < 0.0:
		r["_fl_done"] = now - float(r["_fl_t"])
	if on:
		r["_fl_left"] = at.size()
	elif bool(r.get("_fl_on", false)):
		var ok := int(e.get_meta(BossPilsalAnswer.OK, 0)) > int(r.get("_fl_ok", 0))
		var left := 0 if ok else int(r["_fl_left"])
		print("[flags] close %d mode %d from %d broke %d %s" % [r["_fl_no"], e.difficulty_mode, r["_fl_from"], int(r["_fl_from"]) - left,
			"all %.1f" % (float(r["_fl_done"]) if float(r["_fl_done"]) >= 0.0 else now - float(r["_fl_t"])) if ok else "late"])
	r["_fl_ok"] = int(e.get_meta(BossPilsalAnswer.OK, 0))
	r["_fl_on"] = on
