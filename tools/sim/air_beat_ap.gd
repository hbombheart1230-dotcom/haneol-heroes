extends "res://tools/sim/game_autopilot.gd"
## 띄우기 박자 재기 (12-17 사용자 '띄우는 거랑 광개토 타격이랑 박자가 안 맞아, 너무 빨리 후닥 떨어짐'): 자동 봇 판을 그대로 돌리며
## 띄워 묶인 잡몹마다 한 줄 [air-beat] — 뜬 동안 맞은 사이 간격(초, 적 물리 시간 = 멈춤에 같이 느려짐, EnemyAir 시계와 같음)·
## 뜬 시간·내려앉은 뒤 다음 맞기까지(late, 짧으면 '치려는 참에 떨어짐')·다시 띄운 수.
## godot --headless --path . -s res://tools/sim/air_beat_ap.gd  (env는 game_autopilot과 같음)


class AirBeatNode:
	extends Node
	var on := false
	var t := 0.0
	var last := 0.0
	var gaps: PackedFloat32Array = []
	var landed_at := -1.0
	var lifts := 0
	var clock := 0.0

	func _ready() -> void:
		var e := get_parent() as Enemy
		e.health.damaged.connect(_on_hit)

	func _on_hit(_en: Node, _ty: int, _a: int, _i: int, _m: float, _ap: int) -> void:
		if on:
			gaps.append(t - last)
			last = t
		elif landed_at >= 0.0:
			print("[air-late] after_land=%.3f" % (clock - landed_at))
			landed_at = -1.0

	func _physics_process(delta: float) -> void:
		var e := get_parent() as Enemy
		if e == null or e.data == null:
			return
		clock += delta
		if landed_at >= 0.0 and clock - landed_at > 1.0:
			landed_at = -1.0
		var a := AirJuggle.of(e)
		var held := a != null and a.flying_held()
		if held and not on:
			on = true
			t = 0.0
			last = 0.0
			gaps = []
			lifts = 0
		if not on:
			return
		t += delta
		lifts = maxi(lifts, a.lifts) if a and a.active() else lifts
		if not held:
			on = false
			landed_at = clock
			print("[air-beat] id=%s air=%.3f lifts=%d gaps=%s dead=%s" % [e.data.id, t, lifts,
				",".join(Array(gaps).map(func(g: float) -> String: return "%.3f" % g)), e.health.is_dead()])


var _set := false


func _on_node_added(n: Node) -> void:
	super(n)
	if n is Enemy and not _set:  # HH_AIR_DROP="0.75,1.5" = drop_after,drop_mult (비교 판)
		_set = true
		var v := OS.get_environment("HH_AIR_DROP").split(",")
		if v.size() == 2:
			AirJuggle.data().drop_after = float(v[0])
			AirJuggle.data().drop_mult = float(v[1])
		var ft := OS.get_environment("HH_AIR_FLOAT")
		if ft != "":
			AirJuggle.data().float_time = float(ft)
		print("[air-beat] float_time=%.2f drop_after=%.2f drop_mult=%.2f" % [AirJuggle.data().float_time, AirJuggle.data().drop_after, AirJuggle.data().drop_mult])
	if n is Enemy:
		n.add_child.call_deferred(AirBeatNode.new())
