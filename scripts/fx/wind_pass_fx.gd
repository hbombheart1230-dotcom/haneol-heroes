class_name WindPassFx
extends Node2D
## 필살이 스쳐 가는 바람 한 줄기 (PilsalResult.dodged): 붓털 다발 셋이 휘며 지나간다. 게임 시간으로 흐르고 저절로 사라진다.
## 짧고 작게는 활시위 튕기는 바람 (snap): 활 쏘는 정예·중장의 손 (33).

const LIFE := 0.42
const LENGTH := 460.0
const SNAP := preload("res://data/vfx/bow_snap.tres")
const SNAP_LIFE := 0.2
const SNAP_RUN := 110.0
const ALPHA := 1.4  ## 짧게 한 번이라 흐르는 바람보다 진하게

var look: BossWindLookData
var life := LIFE
var run := LENGTH
var lanes := 3
var gap := 24.0  ## 다발 사이 (px)
var _t := 0.0
var _ink := WindHairs.new()


static func add(parent: Node, d: BossWindLookData, at: Vector2, along: Vector2) -> WindPassFx:
	if parent == null or d == null:
		return null
	var v := WindPassFx.new()
	v.look = d
	v.top_level = true
	v.z_index = 2
	parent.add_child(v)
	v.global_position = at
	v.rotation = along.angle()
	return v


## 활을 쏜 정예·중장의 손: 결정·연기 대신 이것만 그리고 true (원소는 화살과 맞는 자리에서만). 대장·조총·표창·활 없는 정예는 false.
static func snap(e: Enemy, d: EnemyAttackData, tip: Vector2) -> bool:
	if not bowed(e, d):
		return false
	var aim := e.attack.aim_dir if e.attack.aim_dir != Vector2.ZERO else Vector2.DOWN
	var v := add(Feedback.instance.fx if Feedback.instance else null, SNAP, tip + aim * SNAP_RUN * 0.12, aim)
	if v:
		v.life = SNAP_LIFE
		v.run = SNAP_RUN
		v.lanes = 2
		v.gap = 13.0
	return true


## 활을 쏘는가 (대장·활 아닌 것으로 쏘는 적은 아님). 졸병 궁수는 제 공격 효과가 없어 이 바람도 원소 꼬리도 없다.
static func bowed(e: Enemy, d: EnemyAttackData) -> bool:
	return e != null and e.data != null and not e.data.is_boss and not e.data.no_bow and d != null and TroopHitFx.is_archer(d)


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_ink.clear()
	var k := _t / life
	for i in lanes:
		var head := (1.0 + look.length) * minf(k * 1.25 - 0.1 * i, 1.0)
		var mid := PackedVector2Array()
		var fade := PackedFloat32Array()
		for n in WindHairs.POINTS:
			var u := head - look.length * (1.0 - float(n) / float(WindHairs.POINTS - 1))
			var x := clampf(u, 0.0, 1.0)
			mid.append(Vector2((x - 0.5) * run, (float(i) - (lanes - 1) * 0.5) * gap - sin(x * PI) * look.bend * (0.7 + 0.3 * i)))
			fade.append(ALPHA * WindHairs.ends(u))
		_ink.bundle(look, mid, fade, Vector2.DOWN, look.pass_mid if i == 1 and look.pass_mid.a > 0.0 else look.tint_a, i)
	_ink.flush(self)
