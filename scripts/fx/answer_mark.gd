class_name AnswerMark
extends Node2D
## 필살 답 공용 표식 (12-18 메인 '하나의 묶음'): 답 창 동안 답 대상마다
##   발밑 숨쉬는 한지빛 고리 (가장 가까운 것은 크게) · 몸 한지빛 테 · 가장 가까운 것 위 화살 · 화면 밖이면 가장자리 화살 ·
##   영웅에서 가장 가까운 대상까지 흐르는 옅은 먹 번짐 길 · 대장 몸을 조금 낮춤.
## 남은 수 띠는 BossPilsalAnswer._top_text (PilsalAnswerData.count_text). 수치는 AnswerMarkData. 대장마다 하나, 답 창이 끝나면 걷힌다.

const META := &"answer_mark"
const SMALL := 0.5  # 작은 화살 (대숲 화살과 같은 크기)
const DEFAULT := preload("res://data/combat/answer_mark.tres")

var boss: Enemy
var d: AnswerMarkData = DEFAULT
var _top: Node2D  # 화살 층 (위)
var _t := 0.0
var _rims := {}  # 테를 바꾼 대상 instance id -> [WeakRef 대상, 원래 그림 재질]
var _boss_mod := Color.WHITE


static func ensure(e: Enemy) -> AnswerMark:
	if GameTime.clock.is_valid() or e == null or e.get_parent() == null:
		return null
	var m := MetaRef.live(e, META) as AnswerMark
	if m == null:
		m = AnswerMark.new()
		m.boss = e
		m.z_as_relative = false
		m.z_index = m.d.ground_z
		m.add_to_group(HurtCue.LIT)
		m._top = Node2D.new()
		m._top.z_as_relative = false
		m._top.z_index = m.d.top_z
		m._top.draw.connect(m._draw_top)
		m.add_child(m._top)
		e.get_parent().add_child(m)
		e.get_parent().move_child(m, 0)  # 같은 층(0)에서 몸보다 먼저 그림 = 몸 밑
		e.set_meta(META, m)
		m._boss_mod = e.modulate
		e.modulate = Color(e.modulate.r * m.d.boss_dim, e.modulate.g * m.d.boss_dim, e.modulate.b * m.d.boss_dim, e.modulate.a)
	return m


## 답 창에 표식을 받을 대상: 군기 답(BANNERS)이면 산 군기 모두, 아니면 답 물체 (PilsalAnswerData.mark_targets).
static func targets(e: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var pd := BossPilsalAnswer.data_of(e)
	if pd == null:
		return out
	var src: Array = BossFlag.live(e) if pd.kind == PilsalAnswerData.Kind.BANNERS else (e.get_meta(BossPilsalAnswer.TARGETS, []) if pd.mark_targets else [])
	for w: Variant in src:
		if is_instance_valid(w) and (w as Enemy).health and not (w as Enemy).health.is_dead():
			out.append(w as Enemy)
	return out


## 순수 (시험): 영웅에게 가장 가까운 대상.
static func nearest(list: Array[Enemy], from: Vector2) -> Enemy:
	var best: Enemy = null
	for f in list:
		if best == null or f.global_position.distance_squared_to(from) < best.global_position.distance_squared_to(from):
			best = f
	return best


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead() or not BossPilsalAnswer.answering(boss):
		_end()
		return
	for f in targets(boss):
		_rim(f)
	queue_redraw()
	_top.queue_redraw()


func _end() -> void:
	for k: int in _rims:
		var w := (_rims[k][0] as WeakRef).get_ref() as Enemy
		if w and is_instance_valid(w) and w.sprite:
			w.sprite.material = _rims[k][1]
	_rims.clear()
	if is_instance_valid(boss):
		boss.modulate = _boss_mod
		boss.remove_meta(META)
	queue_free()


## 몸 테: 그림 셰이더가 있는 몸만 (재질을 이 대상 것으로 복사해 테 색·굵기만 바꿈, 끝나면 되돌림).
func _rim(f: Enemy) -> void:
	var id := f.get_instance_id()
	if _rims.has(id) or f.sprite == null or not (f.sprite.material is ShaderMaterial):
		return
	var orig := f.sprite.material
	var m := orig.duplicate() as ShaderMaterial
	m.set_shader_parameter("rim_color", d.rim_color)
	m.set_shader_parameter("rim_width", d.rim_width)
	f.sprite.material = m
	_rims[id] = [weakref(f), orig]


## 제 몸으로 서 있는 답 물건: 고리·먹 방울 없이 작은 화살만 (PilsalAnswerData.mark_small).
func _small() -> bool:
	var pd := BossPilsalAnswer.data_of(boss) if is_instance_valid(boss) else null
	return pd != null and pd.mark_small


func _pulse() -> float:
	return 0.75 + 0.25 * sin(_t * TAU * d.pulse_hz)


func _hero() -> Node2D:
	return MetaRef.valid(boss.target) as Node2D if is_instance_valid(boss) else null


## 땅 층: 고리 + 길.
func _draw() -> void:
	var list := targets(boss) if is_instance_valid(boss) else ([] as Array[Enemy])
	var p := _hero()
	var near := nearest(list, p.global_position) if p else null
	var pulse := _pulse()
	for f in ([] as Array[Enemy]) if _small() else list:
		var r := d.ring * (0.9 + 0.15 * pulse) * (d.near_mult if f == near else 1.0)
		var at := f.global_position - global_position
		InkPaint.stamp(self, InkPaint.BRUSH_RING, at, _t * 0.6, Vector2.ONE * r * 2.3, d.shadow)
		InkPaint.stamp(self, InkPaint.BRUSH_RING, at, _t * 0.6, Vector2.ONE * r * 2.0, Color(d.color, d.color.a * pulse))
	if p and near:
		_path(p.global_position, near.global_position)


## 영웅 → 대상 옅은 먹 번짐 방울 길 (대상 쪽으로 흐름, 양끝은 비움).
func _path(a: Vector2, b: Vector2) -> void:
	var len := a.distance_to(b)
	var gap := d.ring + 20.0
	if len < gap * 2.0:
		return
	var dir := (b - a) / len
	var s := fposmod(_t * d.path_flow, d.path_step) + gap * 0.6
	while s < len - gap:
		var k := clampf(minf(s, len - s) / 90.0, 0.0, 1.0)  # 양끝에서 옅게
		var at := a + dir * s - global_position
		InkPaint.stamp(self, InkPaint.DOT, at, 0.0, Vector2.ONE * d.path_dot * 1.4, Color(d.shadow, d.path_alpha * k))  # 먹 번짐
		InkPaint.stamp(self, InkPaint.DOT, at, 0.0, Vector2.ONE * d.path_dot, Color(d.color, d.path_alpha * k))  # 한지빛 속 (어두운 판에서도, 12-18 영상)
		s += d.path_step


## 위 층: 가장 가까운 것 위 화살 + 화면 밖 가장자리 화살.
func _draw_top() -> void:
	var list := targets(boss) if is_instance_valid(boss) else ([] as Array[Enemy])
	var p := _hero()
	var near := nearest(list, p.global_position) if p else null
	var vp := get_viewport()
	var screen := vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect() if vp else Rect2()
	var mid := screen.get_center()
	var view := BossFlagGuide.clear_of_hud(screen, d.edge_inset) if vp else Rect2()  # 체력 막대·안내 글·단추 밑에 안 깔리게
	for f in list:
		var at := f.global_position - global_position
		if f == near:
			var top := at + Vector2(0, -d.near_lift - 10.0 * sin(_t * TAU * 1.4))
			_arrow(top, PI * 0.5, d.near_arrow * (SMALL if _small() else 1.0))
		if view.has_area() and not view.has_point(f.global_position):
			var e := BossFlagGuide.edge_point(view, mid, f.global_position) - global_position
			_arrow(e, (f.global_position - mid).angle(), d.edge_arrow * (0.94 + 0.06 * _pulse()))


func _arrow(at: Vector2, ang: float, px: float) -> void:
	var sz := Vector2(px, px * 0.8)
	_top.draw_set_transform(Vector2.ZERO)
	if not _small():
		InkPaint.stamp(_top, InkPaint.DOT, at, 0.0, Vector2.ONE * px * 1.25, Color(d.shadow, 0.75))  # 먹 방울 바탕 (밝은·어두운 판 모두)
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, ang, sz * 1.2, d.shadow)
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, ang, sz, d.color)
