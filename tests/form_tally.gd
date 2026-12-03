class_name FormTally
extends RefCounted
## 탐침 (probe/form-tally만, 합치지 않음 — 사용자 시험판 12 '만주에서 대형이 다 안 나와'): 물결마다 대형 데이터 수·차례에서 나온 수·
## 실제 세운 대형·자리에 선 구성원·물결이 끝날 때 차례에 남은 대형. 물결이 바뀔 때 [form-tally] 한 줄.

static var wave := -1
static var data := 0
static var popped := 0
static var brains := 0
static var placed := 0
static var skipped := 0
static var joined := 0
static var stage := ""


static func start_wave(i: int, n_forms: int, left_in_queue: int) -> void:
	if wave >= 0:
		report_vis()
		print("[form-tally] %s w%d: data %d, popped %d, brains %d, members placed %d skipped %d joined %d, left in queue at end %d" % [
			stage, wave + 1, data, popped, brains, placed, skipped, joined, left_in_queue])
	wave = i
	stage = OS.get_environment("HH_AP_STAGE")
	data = n_forms
	popped = 0
	brains = 0
	placed = 0
	skipped = 0
	joined = 0


## 보이는지 (사용자 '대형이 다 안 나와'): 구성원마다 [처음 화면에 든 시각, 화면 안 초, 첫 겨눔 했나, 죽음]. 대형이 끝나면 한 줄로 모음.
static var _seen := {}  # Enemy → {"born": t, "first": t or -1, "on": s, "aimed": bool, "dead": bool}
static var _t := 0.0
static var vis := {"members": 0, "never_on_screen": 0, "died_before_aim": 0, "on_screen_s": 0.0, "dead_never_seen": 0}


static func tick_members(sp: EnemySpawner, delta: float) -> void:
	_t += delta
	var cam := sp.get_viewport().get_camera_2d() if sp.is_inside_tree() else null
	if cam == null:
		return
	var half := sp.get_viewport().get_visible_rect().size / cam.zoom * 0.5
	var rect := Rect2(cam.get_screen_center_position() - half, half * 2.0)
	for b: FormationBrain in sp.formations:
		for e in b.members:
			if not is_instance_valid(e) or not (e is Enemy):
				continue
			var s: Dictionary = _seen.get_or_add(e, {"born": _t, "first": -1.0, "on": 0.0, "aimed": false, "dead": false})
			if rect.has_point(e.global_position):
				if s["first"] < 0.0:
					s["first"] = _t
				s["on"] += delta
			if e.attack and e.attack.state == EnemyAttack.State.WINDUP:
				s["aimed"] = true
			if e.health.is_dead() and not s["dead"]:
				s["dead"] = true
	for e in _seen.keys():
		if not is_instance_valid(e) or (e as Enemy).health.is_dead():
			var s: Dictionary = _seen[e]
			vis["members"] += 1
			vis["never_on_screen"] += 1 if s["first"] < 0.0 else 0
			vis["died_before_aim"] += 0 if s["aimed"] else 1
			vis["on_screen_s"] += s["on"]
			_seen.erase(e)


static func report_vis() -> void:
	var n := maxi(int(vis["members"]), 1)
	print("[form-vis] %s: members %d, never on screen %d (%.0f%%), died before first aim %d (%.0f%%), avg on screen %.1fs" % [
		OS.get_environment("HH_AP_STAGE"), vis["members"], vis["never_on_screen"], 100.0 * vis["never_on_screen"] / n,
		vis["died_before_aim"], 100.0 * vis["died_before_aim"] / n, vis["on_screen_s"] / n])
