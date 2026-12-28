class_name BotFloorLog
extends RefCounted
## 손 봇의 바닥 셈 (12-23 메인, 소다 "왜 이렇게 자주 맞나"): 바닥 틱(늪·불길·광폭 고리)에 맞는 것이 손 탓인지 판 탓인지 가르는 자료. 재기만 한다 (움직임 안 바꿈).
##  - in_s: 대장전 동안 보이는 지속 장판·타는 칸(SimFloor.danger) 위에 서 있은 초 · t: 대장전 초
##  - free: 대장 둘레 '싸우는 거리'(bot.want) 원 위 16자리 가운데 걸을 수 있고 장판이 아닌 몫 (시간 평균) · none_s: 그런 자리가 하나도 없던 초
##  - patch_n: 살아 있는 장판 수 (시간 평균) · out_px: 장판에 들어선 순간 가장 가까운 밖까지 거리 평균 (못 찾음 = stuck)
##  - hit: 맞은 원인별 {n, dmg, dist(대장까지 평균 px), fz(광폭 뒤 수), in(그때 장판 위), esc(그때 걸어 나가던 중)}
const SPOTS := 16

static var c := {}
static var hit := {}
static var _was_in := false


static func reset() -> void:
	c = {"t": 0.0, "in_s": 0.0, "free": 0.0, "none_s": 0.0, "patch_n": 0.0, "out_px": 0.0, "out_n": 0, "stuck": 0}
	hit = {}
	_was_in = false


static func tick(bot: StageSim, boss: Enemy, dt: float) -> void:
	var p := bot.player
	if c.is_empty() or boss == null or not is_instance_valid(boss) or p == null or not p.is_inside_tree():
		return
	var tree := p.get_tree()
	var pos := p.global_position
	c["t"] += dt
	var inside := SimFloor.danger(tree, pos, p.body_radius)
	if inside:
		c["in_s"] += dt
		if not _was_in:
			var q: Variant = SimFloor.nearest_out(p, pos)
			if q == null:
				c["stuck"] += 1
			else:
				c["out_px"] += pos.distance_to(q)
				c["out_n"] += 1
	_was_in = inside
	c["patch_n"] += tree.get_nodes_in_group(GroundPatch.GROUP).size() * dt
	var free := 0
	for i in SPOTS:
		var q2 := boss.global_position + Vector2.RIGHT.rotated(TAU * i / SPOTS) * bot.want  # 참자리: 셈만
		if SimFloor.walkable(p, q2) and not SimFloor.danger(tree, q2, p.body_radius):
			free += 1
	c["free"] += float(free) / SPOTS * dt
	if free == 0:
		c["none_s"] += dt


## 맞은 순간 (BotMetrics._hurt): 원인 이름·피해·대장까지 거리·광폭 뒤인가.
static func on_hit(bot_player: Player, name: String, amount: int, boss: Variant, frenzy: bool, escaping: bool) -> void:
	if c.is_empty() or bot_player == null or not bot_player.is_inside_tree():
		return
	if not hit.has(name):
		hit[name] = {"n": 0, "dmg": 0, "dist": 0.0, "fz": 0, "in": 0, "esc": 0}
	var h: Dictionary = hit[name]
	h["n"] += 1
	h["dmg"] += amount
	h["dist"] += bot_player.global_position.distance_to((boss as Enemy).global_position) if boss != null else 0.0  # 참자리: 셈만
	h["fz"] += 1 if frenzy else 0
	h["in"] += 1 if SimFloor.danger(bot_player.get_tree(), bot_player.global_position, bot_player.body_radius) else 0
	h["esc"] += 1 if escaping else 0


static func report() -> Dictionary:
	var d := c.duplicate()
	for k: String in ["t", "in_s", "none_s"]:
		d[k] = snappedf(float(d.get(k, 0.0)), 0.1)
	var t := maxf(float(c.get("t", 0.0)), 0.001)
	d["free"] = snappedf(float(c.get("free", 0.0)) / t, 0.01)
	d["patch_n"] = snappedf(float(c.get("patch_n", 0.0)) / t, 0.01)
	d["out_px"] = snappedf(float(c.get("out_px", 0.0)) / maxi(int(c.get("out_n", 0)), 1), 1.0)
	var hh := {}
	for k: String in hit:
		var h: Dictionary = (hit[k] as Dictionary).duplicate()
		h["dist"] = snappedf(float(h["dist"]) / maxi(int(h["n"]), 1), 1.0)
		hh[k] = h
	d["hit"] = hh
	return d
