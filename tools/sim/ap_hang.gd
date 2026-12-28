class_name ApHang
extends RefCounted
## 안 끝나는 판 지킴이 (12-23 메인: 출시 전 안전 점검 — 물결이 있는 온 판에서 조각이 50분 넘게 안 끝났다).
## game_autopilot의 판 루프가 틱마다 부른다. 실제 시계(판 시계 아님)로 본다:
##  - 판 시간(m.state.elapsed)이 STALL초 동안 안 흐르면 (멈춤·고르기 화면에 갇힘 등) → [vs-hang] 한 줄 + 상태를 찍고 그 판을 끊는다 (결과 TIMEOUT).
##  - 한 판이 MAX초를 넘겨도 같다. 판 시간 BEAT_GAME초마다 (멈췄으면 실제 BEAT초마다) [vs-beat] 한 줄: 메모리(정적 MB)·물체 수·노드 수·떠도는 노드 수
##    (메인 12-23: test/23 계열 시험이 메모리 부족으로 죽은 적 있음). 한 틀 안에서 도는 무한 루프면 지킴이도 못 도니, 마지막 박자 줄이 어디였는지 알려 준다.
const STALL := 30.0
## HH_AP_HANG_MAX=초: 한 판이 긴 재기 (적장 사냥은 한 판이 서른 싸움).
static var MAX: float = float(OS.get_environment("HH_AP_HANG_MAX")) if OS.get_environment("HH_AP_HANG_MAX") != "" else 900.0
const BEAT := 20.0
const BEAT_GAME := 10.0

var _t0 := Time.get_ticks_msec()
var _last_el := -1.0
var _last_move := Time.get_ticks_msec()
var _beat := Time.get_ticks_msec()
var _beat_el := 0.0


func stuck(m: Node, bot: StageSim, game_seed: int, wave: String) -> bool:
	var now := Time.get_ticks_msec()
	var el: float = m.state.elapsed
	if el != _last_el:
		_last_el = el
		_last_move = now
	if now - _beat >= BEAT * 1000.0 or el - _beat_el >= BEAT_GAME:
		_beat = now
		_beat_el = el
		print("[vs-beat] seed %d real %.0fs game %.1fs wave %s enemies %d mem %.0fMB objects %d nodes %d orphans %d %s" % [game_seed, (now - _t0) / 1000.0, el, wave, bot.enemies().size(),
			OS.get_static_memory_usage() / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), _flags(m)])
	var why := ""
	if now - _last_move >= STALL * 1000.0:
		why = "판 시간이 %.0f초(실제) 동안 안 흐름" % STALL
	elif now - _t0 >= MAX * 1000.0:
		why = "한 판이 실제 %.0f초를 넘김" % MAX
	if why == "":
		return false
	print("[vs-hang] seed %d: %s | real %.0fs game %.1fs wave %s %s" % [game_seed, why, (now - _t0) / 1000.0, el, wave, _flags(m)])
	var p := bot.player
	if is_instance_valid(p):
		print("[vs-hang] hero at %s hp %d/%d dashing %s dead %s move_locked %s" % [str(p.global_position.round()), p.health.current, p.health.max, str(p.is_dashing()), str(p.is_dead()), str(p.walk_locked)])
	var n := 0
	for e: Enemy in bot.enemies():
		if n >= 12:
			break
		n += 1
		print("[vs-hang] enemy %s at %s hp %d attack %s boss %s" % [String(e.data.id) if e.data else "?", str(e.global_position.round()), e.health.current if e.health else -1,
			str(e.attack.state) if e.attack else "-", str(e.data.is_boss) if e.data else "?"])
	for c in m.get_children():
		if c is CanvasLayer or c is Control:
			print("[vs-hang] ui %s visible %s" % [c.name, str(c.visible)])
	return true


static func _flags(m: Node) -> String:
	var tree := m.get_tree()
	return "paused %s choosing %s time_scale %.2f base %.2f playing %s" % [str(tree.paused) if tree else "?", str(m.is_choosing()), Engine.time_scale, GameTime.base, str(m.state.is_playing())]
