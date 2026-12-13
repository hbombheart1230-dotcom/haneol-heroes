
extends RefCounted
## 측정 전용 (measure/boss-size, 합치지 않음): 대장 크기 '잘 안 보임' 따지기 (12-13).
##   HH_AP_SIZE=N 이면 N틱마다 [vs-size] 한 줄 (JSON): 영웅 자리, 우두머리·중간·정예·중장병 자리·등급·크기 배율,
##   우두머리 둘레 220px 안 졸병 자리, 우두머리의 지금 공격(예고 중이면 꼴·거리·폭·겨눈 쪽).

static var every := int(OS.get_environment("HH_AP_SIZE")) if OS.get_environment("HH_AP_SIZE").is_valid_int() else 0


static func tick(f: int, bot: StageSim, t: float) -> void:
	if every <= 0 or f % every != 0:
		return
	var p: Player = bot.player
	if p == null or not is_instance_valid(p):
		return
	var cmd: Array = []
	var boss: Enemy = null
	for e: Enemy in bot.enemies():
		var d := e.data
		if d and d.is_boss and e.health.current > 0:
			boss = e
	var near: Array = []
	for e: Enemy in bot.enemies():
		var d := e.data
		if d == null:
			continue
		var mid := d.boss_feel != null and not d.is_boss
		var tier := "boss" if d.is_boss else ("mid" if mid else ("elite" if d.is_elite else ("heavy" if d.super_armor else "")))
		if tier != "":
			var row := {"id": String(d.resource_path.get_file().get_basename()), "tier": tier, "x": snappedf(e.global_position.x, 0.1),
				"y": snappedf(e.global_position.y, 0.1), "sm": snappedf(e.size_mult, 0.001), "br": d.body_radius}
			if e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.data:
				var a := e.attack.data
				row["tell"] = {"kind": int(a.kind), "r": a.radius, "len": a.length, "w": a.width, "ang": a.angle_degrees,
					"ax": snappedf(e.attack.aim_dir.x, 0.001), "ay": snappedf(e.attack.aim_dir.y, 0.001)}
			cmd.append(row)
		elif boss and e.global_position.distance_to(boss.global_position) < 220.0:
			near.append([snappedf(e.global_position.x, 0.1), snappedf(e.global_position.y, 0.1)])
	if boss == null and cmd.is_empty():
		return
	print("[vs-size] " + JSON.stringify({"t": snappedf(t, 0.01), "px": snappedf(p.global_position.x, 0.1),
		"py": snappedf(p.global_position.y, 0.1), "cmd": cmd, "near": near}))
