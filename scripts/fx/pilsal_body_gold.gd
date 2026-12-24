class_name PilsalBodyGold
extends Node
## 꺾을 수 있는 필살의 몸빛 (PilsalTell.big, 메인 12-24): 답 창 동안 대장 몸 그림의 바깥 윤곽 먹 테두리가 금빛으로 달아오르고 바로 바깥에 옅은 빛 한 겹.
## 몸 그림 셰이더(enemy_live · enemy_rim)에 이미 있는 테두리 값만 바꾼다 (ink_outline_* · rim_* · halo_alpha) — 갑옷 안쪽 색은 안 건드리고, 그리기 수도 그대로.
## 숨 쉬듯 맥박치다 끝이 가까우면 빨라지고, 풀면 금빛이 깨져 흩어지고 (붓 획 몇 가닥), 놓치면 그냥 꺼진다. 끝나면 원래 값으로. 그림만, 시뮬에서는 만들지 않는다.

const META := &"pilsal_body_gold"
const KEYS: Array[StringName] = [&"ink_outline_px", &"ink_outline_alpha", &"ink_outline_color", &"rim_color", &"rim_width", &"halo_alpha"]

var boss: Enemy
var d: PilsalTellData = PilsalTell.DATA
var _mat: ShaderMaterial
var _was := {}  # 원래 테두리 값
var _t := 0.0
var _phase := 0.0
var _end := -1.0  # 끝난 뒤 흐른 초 (-1 = 아직 답 창)
var _won := false


static func on(e: Enemy) -> bool:
	return MetaRef.live(e, META) != null


static func make(e: Enemy) -> PilsalBodyGold:
	if GameTime.clock.is_valid() or e == null or not e.is_inside_tree():
		return null
	var g := MetaRef.live(e, META) as PilsalBodyGold
	if g and not g.is_queued_for_deletion():  # 앞 필살 빛이 꺼지는 중: 같은 노드로 처음부터 (원래 값은 처음 저장한 것 그대로)
		g._t = 0.0
		g._phase = 0.0
		g._end = -1.0
		g._won = false
		return g
	if g:  # 지워지기를 기다리는 앞 노드: 금빛이 남은 값을 '원래 값'으로 읽지 않게 먼저 되돌린다
		g._restore()
		e.remove_meta(META)
	g = PilsalBodyGold.new()
	g.boss = e
	g.process_mode = Node.PROCESS_MODE_ALWAYS
	g._mat = e.sprite.material as ShaderMaterial if e.sprite else null
	if g._mat:
		for k in KEYS:
			g._was[k] = g._mat.get_shader_parameter(k)
	e.add_child(g)
	e.set_meta(META, g)
	return g


## 순수: 남은 초에 따른 맥박 빠르기 (Hz). 끝이 가까우면 빨라진다.
static func pulse_hz(left: float, t: PilsalTellData) -> float:
	return lerpf(t.pulse_fast_hz, t.pulse_hz, clampf(left / maxf(t.pulse_fast_secs, 0.001), 0.0, 1.0))


## 순수: 지금 세기 (켜진 뒤 t초, 맥박 자리 phase 바퀴).
static func glow(t: float, phase: float, x: PilsalTellData) -> float:
	var beat := 0.5 - 0.5 * cos(phase * TAU)
	return clampf(t / maxf(x.gold_in, 0.001), 0.0, 1.0) * lerpf(x.gold_low, 1.0, beat)


## 순수: 끝난 뒤 u(0~1)의 [세기, 깨짐]. 풀면 번쩍 커졌다 깨지고, 놓치면 그대로 꺼진다.
static func after(u: float, won: bool) -> Vector2:
	u = clampf(u, 0.0, 1.0)
	return Vector2(1.0, u) if won else Vector2(1.0 - u, 0.0)


## 답 창이 끝나기까지 남은 초 (제 박자의 답은 마지막 칼까지).
static func left_of(e: Enemy) -> float:
	var until := float(e.get_meta(BossPilsalAnswer.UNTIL, 0.0))
	return minf(until - EnemyAttack.now_sec() if until > 0.0 else INF, PilsalTime.left(e))


## 테두리 값을 넣는다: on = 금빛으로 바뀐 정도 (0 = 원래 먹 테두리), beat = 맥박 세기, brk = 풀려 깨지는 정도 (굵어지며 흩어짐).
static func paint(m: ShaderMaterial, was: Dictionary, x: PilsalTellData, on: float, beat: float, brk: float) -> void:
	if m == null:
		return
	var px0: float = was.get(&"ink_outline_px", 0.0) if was.get(&"ink_outline_px") != null else 0.0
	var a0: float = was.get(&"ink_outline_alpha", 0.0) if was.get(&"ink_outline_alpha") != null else 0.0
	var c0: Color = was.get(&"ink_outline_color") if was.get(&"ink_outline_color") is Color else Color(0.07, 0.06, 0.07)
	var rim0: Color = was.get(&"rim_color") if was.get(&"rim_color") is Color else Color(0, 0, 0, 0)
	var w0: float = was.get(&"rim_width", 2.0) if was.get(&"rim_width") != null else 2.0
	var h0: float = was.get(&"halo_alpha", 0.0) if was.get(&"halo_alpha") != null else 0.0
	m.set_shader_parameter(&"ink_outline_px", lerpf(px0, x.line_px * (0.8 + 0.2 * beat) * (1.0 + x.break_grow * brk), on))
	m.set_shader_parameter(&"ink_outline_alpha", lerpf(a0, 1.0 - brk, on))
	m.set_shader_parameter(&"ink_outline_color", c0.lerp(x.color, on))
	m.set_shader_parameter(&"rim_color", rim0.lerp(Color(x.light, x.light.a * beat * (1.0 - brk)), on))
	m.set_shader_parameter(&"rim_width", lerpf(w0, x.halo_px * (1.0 + x.break_grow * brk), on))
	m.set_shader_parameter(&"halo_alpha", lerpf(h0, x.halo_far * beat * (1.0 - brk), on))


func _process(delta: float) -> void:
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead():
		queue_free()
		return
	if get_tree().paused:
		return
	var dt := BigBeatCueView.real_step(delta, Engine.time_scale)
	_t += dt
	if _end < 0.0:
		if not BossPilsalAnswer.unjudged(boss):
			_won = boss.has_meta(BossFrame.GROGGY)
			_end = 0.0
			if _won:
				_scatter()
		else:
			_phase += pulse_hz(left_of(boss), d) * dt
			paint(_mat, _was, d, clampf(_t / maxf(d.gold_in, 0.001), 0.0, 1.0), glow(_t, _phase, d), 0.0)
			return
	_end += dt
	var span := d.break_time if _won else d.out_time
	if _end >= span:
		queue_free()
		return
	var k := after(_end / maxf(span, 0.001), _won)
	paint(_mat, _was, d, k.x, k.x, k.y)


## 풀었다: 금빛 붓 획 몇 가닥이 몸에서 밖으로 (한 번).
func _scatter() -> void:
	var fb := Feedback.instance
	if fb == null:
		return
	var r := boss.body_radius * EnemySprite.look(boss)
	var mid := boss.global_position + Vector2(0, -r * 1.2)
	for i in d.shards:
		var dir := Vector2.RIGHT.rotated(TAU * (i + 0.5 * VfxRng.f()) / d.shards)
		fb.vfx_stroke(mid + dir * r * 0.8, mid + dir * r * (1.6 + 0.8 * VfxRng.f()), d.shard_px, d.break_time, d.color)


## 테두리 값을 원래대로 (한 번만: 두 번째부터는 아무것도 안 한다).
func _restore() -> void:
	if _mat:
		for k: StringName in _was:
			_mat.set_shader_parameter(k, _was[k])
	_mat = null
	_was.clear()


func _exit_tree() -> void:
	_restore()
	if is_instance_valid(boss) and boss.has_meta(META) and boss.get_meta(META) == self:
		boss.remove_meta(META)
