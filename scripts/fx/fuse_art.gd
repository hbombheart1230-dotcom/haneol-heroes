class_name FuseArt
extends Node2D
## 등 화약통 도화선 그림 (FuseBlastData 그림 칸, 12-21 소다 '도화선'): 등 통 뚜껑에서 솟은 새끼줄 도화선이 남은 시간만큼 남고,
## 그 끝에 불티 (빛 번짐 + 심 + 튀는 불똥 + 먹 연기). 불 붙는 순간 번쩍 + 먹 연기 한 뭉치, 붉은 예고 동안 불티가 커지고 빨리 떤다.
## 통을 다시 채우는 동안(불 없음)은 그리지 않는다 (통 그림의 짧은 심지만). 뼈 자리 → 이 노드 자리는 EmberCracks와 같은 길.
## 그리기: 연기·빛 번짐(같은 판) + 줄 한 묶음 + 심 + 불똥 ≈ 4~5. 시뮬(GameTime.clock)에서는 붙이지 않는다.

const META := &"fuse_art"

var blast: FuseBlast
var enemy: Enemy
var bones: Live3DBonePoints
var _was_lit: bool = false
var _lit_at: float = -1.0
var _clock: float = 0.0


## FuseBlast.start가 부른다: 그림 있는 판(실시간 3D 리그)에서만.
static func attach(e: Enemy, b: FuseBlast) -> FuseArt:
	if e == null or b == null or GameTime.clock.is_valid():
		return null
	var rig := MetaRef.live(e, EnemySprite3D.META)
	if rig == null:
		return null
	var a := FuseArt.new()
	a.name = "FuseArt"
	a.blast = b
	a.enemy = e
	a.bones = Live3DBonePoints.new(rig, PackedStringArray([b.data.art_bone]))
	e.add_child(a)
	e.set_meta(META, a)
	return a


func _process(delta: float) -> void:
	if not is_instance_valid(blast):
		queue_free()
		return
	_clock += delta
	var lit := bool(blast.state().lit)
	if lit and not _was_lit:
		_lit_at = _clock
	_was_lit = lit
	queue_redraw()


## 순수 로직: 길 pts의 처음부터 frac(0~1) 몫 길이까지 자른 점들 (끝점은 잘린 자리).
static func cut(pts: PackedVector2Array, frac: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2:
		return pts
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var want := total * clampf(frac, 0.0, 1.0)
	out.append(pts[0])
	var run := 0.0
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if run + seg >= want:
			out.append(pts[i].lerp(pts[i + 1], (want - run) / maxf(seg, 0.0001)))
			return out
		run += seg
		out.append(pts[i + 1])
	return out


func _draw() -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(blast) or enemy.sprite == null or not enemy.sprite.visible \
			or enemy.has_meta(EnemyDeathPose.META) or not bones.ready() or bones.ids[0] < 0:
		return
	var d := blast.data
	var st := blast.state()
	if not bool(st.lit):
		return
	var s := Live3DBonePoints.px_scale(self, enemy)
	var base_px := bones.px(0) + d.fuse_base
	var pts := PackedVector2Array()
	for p in cut(d.fuse_path, float(st.frac)):
		pts.append(bones.to_node(self, enemy, base_px + p))
	var tip := pts[pts.size() - 1]
	var telling := float(st.left) <= d.tell
	var grow := d.tell_grow if telling else 1.0
	var hz := 22.0 if telling else 11.0
	var flick := 0.8 + 0.2 * sin(_clock * hz * TAU * 0.5) + 0.1 * sin(_clock * 37.0)
	var flare := clampf(1.0 - (_clock - _lit_at) / maxf(d.flare_time, 0.01), 0.0, 1.0) if _lit_at >= 0.0 else 0.0
	# 먹 연기: 불티 위로 두 뭉치가 번갈아 피어오른다 (불 붙는 순간은 큰 한 뭉치).
	for i in 2:
		var ph := fposmod(_clock * 0.9 + i * 0.5, 1.0)
		var at := tip + Vector2(sin(ph * 3.0 + i) * 4.0, -ph * 26.0) * s
		InkPaint.wash(self, at, (4.0 + ph * 9.0) * s, Color(d.smoke_color, d.smoke_color.a * (1.0 - ph)))
	if flare > 0.0:
		InkPaint.wash(self, tip + Vector2(0, -8) * s, d.glow_px * d.flare_k * s * (1.4 - flare * 0.4), Color(d.smoke_color, d.smoke_color.a * flare * 1.6))
	# 새끼줄: 먹 테 + 삼빛 속 (붓 획, 한 묶음).
	var b := InkBatch.new()
	for i in pts.size() - 1:
		b.stroke(pts[i], pts[i + 1], (d.rope_width + 2.0) * s, d.ink_color)
	for i in pts.size() - 1:
		b.stroke(pts[i], pts[i + 1], d.rope_width * s, d.rope_color)
	b.flush(self)
	# 불티: 빛 번짐 → 심 → 튀는 불똥.
	var g := d.glow_px * s * grow * flick * (1.0 + flare * (d.flare_k - 1.0))
	InkPaint.wash(self, tip, g, d.glow_color)
	InkPaint.stamp(self, InkPaint.DOT, tip, _clock * 3.0, Vector2.ONE * d.core_px * s * grow * flick, d.core_color)
	for i in 3:
		var ang := -PI * 0.5 + sin(_clock * 5.3 + i * 2.1) * 1.3
		var ln := d.spark_px * s * grow * (0.6 + 0.4 * fposmod(_clock * 4.0 + i * 0.33, 1.0))
		InkPaint.tail(self, tip, Vector2.from_angle(ang), ln, 2.4 * s, d.core_color)
