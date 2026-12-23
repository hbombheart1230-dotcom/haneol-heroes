class_name SlumpStagger
extends Node
## 기꺾인 대장이 비틀거리며 온다 (PilsalSlumpIn, 메인 12-23 "미끄러짐이 아니라 비틀거림"): 첫 걸음에 한쪽으로, 둘째 걸음에 반대쪽으로 기울다가
## 마지막에 앞으로 숙이며 무너진다. 있는 기울임(Live3DRig.set_lean)으로 — 3D 몸만, 그림만 (시뮬에는 없음). 걸음이 닿을 때마다 발밑 흙 튐.

const RELEASE := 0.25  # 다 온 뒤 기울임을 푸는 초 (그 뒤는 그로기 자세)

var enemy: Enemy
var data: PilsalAnswerData
var dir := Vector2.DOWN
var secs := 0.4
var _t := 0.0
var _steps := 0


static func start(e: Enemy, way: Vector2, t: float, d: PilsalAnswerData) -> void:
	if GameTime.clock.is_valid() or way.length() < 1.0:
		return
	var old := e.get_node_or_null(^"SlumpStagger")
	if old:
		old.free()
	var n := SlumpStagger.new()
	n.name = "SlumpStagger"
	n.enemy = e
	n.data = d
	n.dir = way.normalized()
	n.secs = maxf(t, 0.05)
	n.process_priority = 10  # 맞은 기울임(EnemyHitLean)보다 나중에
	e.add_child(n)


## 순수: 길의 몫 u(0~1)에서 (옆 기울임 −1~1, 앞 숙임 0~1). 첫 걸음 끝에 한쪽 끝, 멈칫 동안 그대로, 둘째 걸음 가운데서 반대쪽 끝, 끝에서 옆 0 · 숙임 1.
static func pose(u: float, step: float, pause: float) -> Vector2:
	u = clampf(u, 0.0, 1.0)
	var a := maxf(step, 0.01)
	var b := a + maxf(pause, 0.0)
	if u <= a:
		return Vector2(sin(u / a * PI * 0.5), 0.0)
	if u <= b:
		return Vector2(1.0, 0.0)
	var v := (u - b) / maxf(1.0 - b, 0.01)
	if v <= 0.5:
		return Vector2(cos(v * 2.0 * PI), 0.0)
	var w := (v - 0.5) * 2.0
	return Vector2(-(1.0 - w), w * w)


## 순수: 지난 몫이 u0 → u1일 때 닿은 걸음 수 (첫 걸음 끝 · 다 온 때).
static func landed(u0: float, u1: float, step: float) -> int:
	return int(u0 < step and u1 >= step) + int(u0 < 1.0 and u1 >= 1.0)


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		_end()
		return
	var u0 := _t / secs
	_t += delta
	var u1 := _t / secs
	for _i in landed(u0, u1, data.slump_step_time):
		_dust()
	var k := pose(u1, data.slump_step_time, data.slump_pause)
	var fade := 1.0 - clampf((_t - secs) / RELEASE, 0.0, 1.0)
	var rig := EnemySprite3D.rig_of(enemy)
	if rig and bool(rig.call(&"can_lean")):
		var side := dir.orthogonal() * deg_to_rad(data.slump_lean_deg) * k.x * fade
		rig.call(&"set_lean", side, data.slump_dip * k.y * fade, 0.0, HitLeanData.get_default().head_share, 1.0)
	if _t >= secs + RELEASE:
		_end()


func _end() -> void:
	var rig := EnemySprite3D.rig_of(enemy) if is_instance_valid(enemy) else null
	if rig and bool(rig.call(&"can_lean")):
		rig.call(&"set_lean", Vector2.ZERO, 0.0, 0.0, 0.0)
	queue_free()


## 발밑 흙 튐: 디딘 발 뒤로 짧은 흙빛 붓 획 셋.
func _dust() -> void:
	var r := enemy.body_radius * enemy.size_mult
	var at := enemy.global_position + dir.orthogonal() * r * (0.35 if _steps % 2 == 0 else -0.35)
	_steps += 1
	for a: float in [-0.7, 0.0, 0.7]:
		var out := (-dir).rotated(a) * Vector2(1.0, 0.6)
		Feedback.vfx_stroke(at + out * r * 0.2, at + out * r * (0.75 + 0.2 * absf(a)), maxf(r * 0.16, 7.0), 0.28, Color(0.34, 0.27, 0.2, 0.8))
