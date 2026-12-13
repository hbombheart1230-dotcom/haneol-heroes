class_name ApTrace
extends RefCounted
## 같은 씨앗 = 같은 판 (자동 조작 측정 전용, 난이도 세션 12-08). 판 첫 틱부터 N틱마다 영웅·적·처치 상태 한 줄.
##   HH_AP_TRACE=N        [vs-trace] 줄을 찍음 (두 판의 첫 다른 줄 = 갈린 곳)
##   HH_AP_TRACE_MAX=F    F틱까지만, 적마다 버릇 씨앗:자리 + 화면 중심·생성기 난수 상태
##   HH_AP_TRACE_RNG=1    전역 난수 표본 한 개 (모든 판이 똑같이 하나씩 더 뽑으니 판끼리 견주기는 그대로)
##   HH_AP_DETCHECK=1     씨앗·miss마다 판을 두 번 돌려 결과 줄과 상태 줄 해시를 견줌 → [vs-det-check], 다르면 끝에 종료코드 1
## 견주기 줄은 찍지 않아도 30틱마다 해시로 쌓는다 (DETCHECK).

const STEP := 30
const SizeLogS := preload("res://tools/sim/size_log.gd")

var every := _env_int("HH_AP_TRACE")
var max_f := _env_int("HH_AP_TRACE_MAX")
var rng_sample := OS.get_environment("HH_AP_TRACE_RNG") == "1"
var det := OS.get_environment("HH_AP_DETCHECK") == "1"
var f0 := 0
## 이 판 상태 줄들의 해시 (DETCHECK).
var digest := 0


static func _env_int(n: String) -> int:
	var v := OS.get_environment(n)
	return int(v) if v.is_valid_int() else 0


func on() -> bool:
	return every > 0 or det or SizeLogS.every > 0


## 판 첫 틱.
func start() -> void:
	f0 = Engine.get_physics_frames()
	digest = 0


## 물리 틱마다 (_tick 맨 앞).
func tick(m: Node, bot: StageSim, miss: float, game_seed: int, cam: Camera2D) -> void:
	var f := Engine.get_physics_frames() - f0
	SizeLogS.tick(f, bot, m.state.elapsed)  # 측정 전용 (measure/boss-size)
	var step := every if every > 0 else STEP
	if f % step != 0 or (max_f > 0 and f > max_f):
		return
	var ln := line(m, bot, miss, game_seed, f, cam)
	digest = hash([digest, ln])
	if every > 0:
		print("[vs-trace] " + ln)


func line(m: Node, bot: StageSim, miss: float, game_seed: int, f: int, cam: Camera2D) -> String:
	var list := bot.enemies()
	var sp := Vector2.ZERO
	var ehp := 0
	for e: Enemy in list:
		sp += e.global_position
		ehp += e.health.current
	var p: Player = bot.player
	var each := ""
	if max_f > 0:
		each += " pv (%.2f,%.2f) dash %s ch %d in (%.3f,%.3f) sw %.3f/%.2f" % [p.velocity.x, p.velocity.y, str(p.is_dashing()), p.dash.charges if p.dash else -1,
			p.move_input.x, p.move_input.y, float(p.get("_swing_left")), float(p.get("_swing_mult"))]
		for e: Enemy in list:
			each += " %d:%.2f,%.2f" % [e.ai_seed, e.global_position.x, e.global_position.y]
		if cam:
			each = " cam (%.3f,%.3f) sr %d" % [cam.get_screen_center_position().x, cam.get_screen_center_position().y, m.spawner.rng.state % 100000] + each
	if rng_sample:
		each = " r %d" % (randi() % 100000) + each
	return "seed %d miss %d f %d t %.3f ts %.2f p (%.2f,%.2f) hp %d n %d ch %d sp (%.1f,%.1f) ehp %d k %d" % [game_seed, roundi(miss * 100.0), f,
		m.state.elapsed, Engine.time_scale, p.global_position.x, p.global_position.y, p.health.current, list.size(), m.spawner.get_child_count(), sp.x, sp.y,
		ehp, m.state.kills] + each
