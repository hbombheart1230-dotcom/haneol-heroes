extends "res://tools/sim/game_autopilot.gd"
## 띄우기 실제 길 재기 (12-17 사용자 '띄우기는 또 애들 날아가 버린다 위로 뜨는게 아냐'): 자동 봇 판을 그대로 돌리며
## 뜬 적마다 한 줄 [air-trace] — 등급(TierLookData)·무엇이 띄웠나(juggle = 띄워서 패기, launch = 날려 뜸 EnemyLaunch)·
## 그린 높이 최대·옆으로 간 거리 최대(발 자리 + 그림 옆 비킴)·띄운 순간 영웅과 거리·뜬 시간.
## godot --headless --path . -s res://tools/sim/air_trace_ap.gd  (env는 game_autopilot과 같음: HH_AP_STAGE, HH_AP_HERO, HH_AP_LIMIT …)

const LOOK := "res://scripts/combat/air_look.gd"  # 위로 읽기 (없는 빌드는 20.10 모습)


class AirTraceNode:
	extends Node
	var look: GDScript
	var on := false
	var p0 := Vector2.ZERO
	var t := 0.0
	var rise := 0.0
	var drift := 0.0
	var hero0 := 0.0
	var away := 0.0  # 뜬 동안 영웅에게서 멀어진 가장 큰 거리 (띄운 순간 거리 대비)
	var high := 0.0  # 높이 그려진 동안 (40px 넘게) 땅 자리가 간 거리 — 화면에서 '날아감'으로 읽히는 몫
	var hp0 := Vector2.INF
	var src := {}

	func _physics_process(delta: float) -> void:
		var e := get_parent() as Enemy
		if e == null or e.data == null:
			return
		var jh: float = look.height(e) if look else AirJuggle.height(e)
		var lh: float = e.launch.lift() if e.launch else 0.0
		var side: float = look.side_px(e) if look and look.has_method("side_px") else 0.0  # 20.11 위로 판: 좌우 비킴 없음
		var up := jh + lh
		if up > 0.5 and not on:
			on = true
			p0 = e.global_position
			t = 0.0
			rise = 0.0
			drift = 0.0
			away = 0.0
			high = 0.0
			hp0 = Vector2.INF
			src = {}
			var hero := e.target as Node2D
			hero0 = e.global_position.distance_to(hero.global_position) if is_instance_valid(hero) else -1.0
		if not on:
			return
		t += delta
		if jh > 0.5:
			src["juggle"] = true
		if lh > 0.5:
			src["launch"] = true
		rise = maxf(rise, up)
		drift = maxf(drift, (e.global_position - p0).length() + absf(side))
		if up > 40.0:
			if hp0 == Vector2.INF:
				hp0 = e.global_position
			high = maxf(high, (e.global_position - hp0).length() + absf(side))
		var h := e.target as Node2D
		if is_instance_valid(h) and hero0 >= 0.0:
			away = maxf(away, e.global_position.distance_to(h.global_position) - hero0)
		if up <= 0.5 or e.health.is_dead():
			on = false
			print("[air-trace] tier=%d id=%s src=%s rise=%.0f drift=%.0f high=%.0f away=%.0f hero0=%.0f t=%.2f dead=%s" % [TierLookData.tier(e.data), e.data.id,
				"+".join(src.keys()), rise, drift, high, away, hero0, t, e.health.is_dead()])


func _on_node_added(n: Node) -> void:
	super(n)
	if n is Enemy:
		var tr := AirTraceNode.new()
		tr.look = load(LOOK) as GDScript if ResourceLoader.exists(LOOK) else null
		n.add_child.call_deferred(tr)
