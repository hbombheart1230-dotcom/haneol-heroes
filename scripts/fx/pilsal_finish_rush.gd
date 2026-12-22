class_name PilsalFinishRush
extends Node2D
## 답 물체를 다 없앤 뒤 원인 → 대장으로 이어지는 한 장면 (12-22 메인, 이만주 사냥개): 물체가 섰던 자리마다 finish_art가 우두머리에게
## 달려들어 닿는 순간 blast_art가 터지고, 그때 기꺾 + 그로기가 열린다. 그동안 답 창은 닫히지 않는다.
## 판정(시각)은 hold가, 그림은 노드가 (시뮬에서는 그림 없이 시각만).

const SPOTS := &"pilsal_answer_spots"  # 답 물체가 섰던 자리들 (BossPilsalAnswer.start)
const AT := &"pilsal_finish_at"
const TURN := 0.32  # 이만큼(비율)은 영웅 쪽으로 달려들다가 홱 돌아선다 (Codex 12-22: 돌아선 까닭이 바로 안 읽힘)
const LUNGE := 0.3  # 돌아서기 전 영웅까지 거리의 몇 할까지 오나

var data: PilsalAnswerData
var boss: WeakRef
var from := PackedVector2Array()
var _t := 0.0


## 다 없앴다 (BossPilsalAnswer.tick): 장면이 끝날 때까지 true (기꺾을 미룬다). 장면이 없는 답이면 늘 false.
static func hold(e: Enemy, d: PilsalAnswerData) -> bool:
	if d == null or d.finish_art == null:
		return false
	var now := EnemyAttack.now_sec()
	if not e.has_meta(AT):
		e.set_meta(AT, now + d.finish_time)
		e.set_meta(BossPilsalAnswer.UNTIL, now + d.finish_time + 1.0)
		BossPilsalAnswer.hold_back(e, d.finish_time + 0.3)
		_begin(e, d)
		return true
	if now < float(e.get_meta(AT)):
		return true
	e.remove_meta(AT)
	PilsalKegBlast.play(e.get_parent(), e.global_position + Vector2(0, -60), d)
	return false


static func _begin(e: Enemy, d: PilsalAnswerData) -> void:
	if GameTime.clock.is_valid() or e.get_parent() == null:
		return
	var r := PilsalFinishRush.new()
	r.data = d
	r.boss = weakref(e)
	r.from = e.get_meta(SPOTS, PackedVector2Array())
	r.z_as_relative = false
	r.z_index = 18
	e.get_parent().add_child(r)
	r.global_position = Vector2.ZERO
	BigBeatCueView.stagger(e, d.finish_text, d.finish_time + 0.2, 70, 0.2)
	GameTime.stop(e.get_tree(), 0.1, 0.05, 0.0, true, 0.0, &"pilsal_finish")
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 0.75)


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.finish_time + 0.12 or boss.get_ref() == null:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var e := boss.get_ref() as Enemy
	if e == null or data.finish_art == null:
		return
	var k := clampf(_t / maxf(data.finish_time, 0.01), 0.0, 1.0)
	var to := e.global_position + Vector2(0, -60)
	var hero := MetaRef.valid(e.target) as Node2D
	for p in from:
		var turn := p.lerp(hero.global_position, LUNGE) if hero else p
		var back := k < TURN  # 아직 영웅에게 달려드는 중
		var r := clampf((k - TURN) / (1.0 - TURN), 0.0, 1.0)
		var aim := hero.global_position.x if back and hero else to.x
		var side := 1.0 if aim >= (p.x if back else turn.x) else -1.0  # 그림은 오른쪽이 앞: 왼쪽으로 달리면 뒤집는다
		var at := p.lerp(turn, ease(k / TURN, 0.5)) if back else turn.lerp(to, ease(r, 1.7)) - Vector2(0, 50.0 * sin(r * PI))
		var w := data.finish_px * lerpf(0.75, 1.1, k)
		var h := w * data.finish_art.get_height() / data.finish_art.get_width()
		draw_set_transform(at, 0.18 * side * (k - 0.4), Vector2(side, 1.0))
		draw_texture_rect(data.finish_art, Rect2(-w * 0.7, -h * 0.5, w, h), false, Color(1, 1, 1, minf(_t / 0.12, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
