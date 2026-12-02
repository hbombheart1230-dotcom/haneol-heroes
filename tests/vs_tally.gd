class_name VsTally
extends RefCounted
## 게임·시뮬 견주기 칸 (시뮬 점검 2026-12-02, build/plan/sim_audit.md): 진짜 게임 판(tools/sim/game_autopilot.gd)과
## 시뮬 판(tests/test_game_vs_sim_sim.gd)이 같은 칸을 같은 식으로 센다. 읽기만 한다 (게임 코드·값은 그대로).
##   windups    적이 예고를 시작한 횟수 (잡몹·정예·우두머리 모두)
##   offscreen  그중 시작할 때 화면 밖이던 적의 예고 (봇은 화면 밖 예고도 보고 피한다 — 사람은 못 본다)
##   dashes     영웅 내닫기 시작 수
##   taken      받은 피해 합 (회복이 있어도 받은 만큼)
##   bog        영웅이 바닥 장판(GroundPatch: 개구리 늪·얼음·흙먼지) 안에 있던 초 (보스 세션 2026-12-02 '늪이 안 걸리는 듯')
##   walls      한때 서 있던 세운 것(움직이지 않는 적: 목책·덩굴 기둥·깃발 빼고)의 최대 수 (경복궁 목책 3→2쌍)

## 세로 폰(720×1280)에 보이는 세계 크기: 무대 camera_zoom 1.09 (data/stages/*.tres). 카메라 끝 묶음·부드러움은 뺀 근사.
const VIEW := Vector2(720.0, 1280.0) / 1.09

var windups := 0
var offscreen := 0
var dashes := 0
var taken := 0
var _last := {}
var _was_dash := false
var _hp := -1
var bog := 0.0
var walls := 0


static func on_screen(at: Vector2, center: Vector2) -> bool:
	return absf(at.x - center.x) <= VIEW.x * 0.5 and absf(at.y - center.y) <= VIEW.y * 0.5


## 한 틱: 살아 있는 적 목록과 영웅.
func tick(list: Array, p: Player) -> void:
	if p == null or not is_instance_valid(p):
		return
	if _last.size() > 4000:
		_last.clear()
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null:
			continue
		var st: int = e.attack.state
		if st == EnemyAttack.State.WINDUP and int(_last.get(e, -1)) != EnemyAttack.State.WINDUP:
			windups += 1
			if not on_screen(e.global_position, p.global_position):
				offscreen += 1
		_last[e] = st
	var standing := 0
	for e: Enemy in list:
		if is_instance_valid(e) and e.data and e.data.move_speed <= 0.0 and not e.data.aura and not e.data.is_boss:
			standing += 1
	walls = maxi(walls, standing)
	for g in p.get_tree().get_nodes_in_group(GroundPatch.GROUP):
		var gp := g as GroundPatch
		if gp and not gp.is_queued_for_deletion() and gp.data and p.global_position.distance_to(gp.global_position) <= gp.data.radius:
			bog += 1.0 / 60.0
			break
	var d := p.is_dashing()
	if d and not _was_dash:
		dashes += 1
	_was_dash = d
	var hp := p.health.current
	if _hp >= 0 and hp < _hp:
		taken += _hp - hp
	_hp = hp


## 결과 한 줄 ([vs-game] / [vs-sim]): 같은 모양이라 tools/sim/vs_compare.py가 나란히 읽는다.
static func line(kind: String, stage: String, miss: float, s: int, r: Dictionary) -> String:
	return "[vs-%s] %s miss %d%% seed %d: %s total %.1f, boss_at %.1f, boss %.1f, hp %d/%d, taken %d, level %d, potions %d, hops %d, windups %d, offscreen %d, dashes %d, bog %.1f, walls %d, died %s" % [
		kind, stage, roundi(miss * 100.0), s, r.get("result", "?"), float(r.get("total", 0.0)), float(r.get("boss_at", -1.0)),
		float(r.get("boss", 0.0)), int(r.get("hp", 0)), int(r.get("max_hp", 0)), int(r.get("taken", 0)), int(r.get("level", 1)),
		int(r.get("potions", 0)), int(r.get("hops", 0)), int(r.get("windups", 0)), int(r.get("offscreen", 0)), int(r.get("dashes", 0)),
		float(r.get("bog", 0.0)), int(r.get("walls", 0)), str(r.get("died", ""))]


func write(r: Dictionary) -> void:
	r["windups"] = windups
	r["offscreen"] = offscreen
	r["dashes"] = dashes
	r["taken"] = taken
	r["bog"] = snappedf(bog, 0.1)
	r["walls"] = walls
