class_name BossPressureTally
extends RefCounted
## 대장 압박 셈 (12-16 사용자 "적장들이 와키랑 시마즈 빼곤 다 그냥 샌드백이야"): 우두머리 싸움 동안 영웅이 얼마나 위협받나.
## BossBreakTally.tick이 같은 틱에 부르고, 그 line 끝에 붙인다 (자동 플레이 결과 줄 [vs-bosscc] 뒤 [vs-press]).
##   free  우두머리가 예고·치기 중이 아니고, 영웅 둘레(NEAR) 졸개도 예고 중이 아닌데 영웅이 우두머리 곁(REACH)에 있던 시간 (마음껏 침)
##   calm  위협(우두머리 예고 시작·졸개가 곁에서 예고·영웅이 맞음) 사이가 GAP초를 넘은 틈의 수와 그 시간 합
##   add   졸개가 영웅 곁에서 예고 중이던 시간 몫 · 맞은 피해 중 졸개(우두머리 아닌 것) 몫
##   bwind 우두머리 예고 시작 수 (분당)
## 읽기만 한다 (게임 코드 그대로).

const NEAR := 260.0
const REACH := 190.0
const GAP := 3.0


static func tick(e: Enemy, r: Dictionary, dt: float, p: Player) -> void:
	if p == null or not is_instance_valid(p):
		return
	var t := float(r.get("p_t", 0.0)) + dt
	r["p_t"] = t
	var pos := p.global_position
	var boss_wind := e.attack != null and e.attack.state == EnemyAttack.State.WINDUP
	if boss_wind and not bool(r.get("_p_bw", false)):
		r["p_bwind"] = int(r.get("p_bwind", 0)) + 1
	r["_p_bw"] = boss_wind
	var add_wind := false
	for n in p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var a := n as Enemy
		if a == null or a == e or a.attack == null or a.health == null or a.health.current <= 0:
			continue
		if a.attack.state == EnemyAttack.State.WINDUP and a.global_position.distance_to(pos) <= NEAR:
			add_wind = true
			break
	if add_wind:
		r["p_add_t"] = float(r.get("p_add_t", 0.0)) + dt
	var hp := p.health.current
	var lost := maxi(int(r.get("_p_hp", hp)) - hp, 0)
	r["_p_hp"] = hp
	if lost > 0:
		var src: Object = p.hit_log.src
		var key := "p_hurt_boss" if src == e else "p_hurt_add"
		r[key] = int(r.get(key, 0)) + lost
	var threat := boss_wind or add_wind or lost > 0
	if not threat and pos.distance_to(e.global_position) <= REACH:
		r["p_free"] = float(r.get("p_free", 0.0)) + dt
	var quiet := 0.0 if threat else float(r.get("_p_q", 0.0)) + dt
	if quiet > GAP and float(r.get("_p_q", 0.0)) <= GAP:
		r["p_gaps"] = int(r.get("p_gaps", 0)) + 1
	if quiet > GAP:
		r["p_gap_t"] = float(r.get("p_gap_t", 0.0)) + dt
	r["_p_q"] = quiet


static func line(hero: String, r: Dictionary) -> String:
	var t := maxf(float(r.get("p_t", 0.0)), 0.01)
	var m := t / 60.0
	var hb := int(r.get("p_hurt_boss", 0))
	var ha := int(r.get("p_hurt_add", 0))
	return "[vs-press] %s t %.1f free %.2f gaps %d gap_t %.2f add_t %.2f hurt_pm %.1f add_share %.2f bwind_pm %.1f" % [hero, t,
		float(r.get("p_free", 0.0)) / t, int(r.get("p_gaps", 0)), float(r.get("p_gap_t", 0.0)) / t,
		float(r.get("p_add_t", 0.0)) / t, float(hb + ha) / m, float(ha) / maxf(float(hb + ha), 1.0),
		float(r.get("p_bwind", 0)) / m]
