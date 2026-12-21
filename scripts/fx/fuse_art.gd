class_name FuseArt
extends Node2D
## 화약통 도화선 그림 (FuseBlastData 그림 칸, 12-21 소다 '도화선'): 통 자체는 3D 모델 뼈에 붙은 판 (Live3DHeroData.attachments,
## 12-22 '둥둥 떠다녀' → 몸과 같이 움직임). 여기는 광폭 도화선만: 그 판의 뚜껑 자리를 화면에 비춰, 타는 동안 새끼줄이 남은 시간만큼
## 남고 그 끝에 불티 (빛 번짐 + 심 + 튀는 불똥 + 먹 연기). 불 붙는 순간 번쩍 + 먹 연기 한 뭉치, 마지막 1초 지지직.
## 3D 자리 → 이 노드 자리는 Live3DBonePoints.to_node 길. 그리기: 연기·빛 번짐 + 줄 한 묶음 + 심 + 불똥 ≈ 5. 시뮬에서는 붙이지 않는다.

const META := &"fuse_art"

var data: FuseBlastData
var enemy: Enemy
var bones: Live3DBonePoints
var _keg: Sprite3D
var _was_lit: bool = false
var _lit_at: float = -1.0
var _clock: float = 0.0


## EnemySprite3D._wire가 부른다: 도화선 자료가 있는 우두머리, 그림 있는 판(실시간 3D 리그)에서만 한 번.
static func attach(e: Enemy, rig: Node) -> FuseArt:
	var d := FuseBlast.data_of(e)
	if d == null or rig == null or GameTime.clock.is_valid():
		return null
	var old := MetaRef.live(e, META) as FuseArt
	if is_instance_valid(old):
		old.bones.rebind(rig)
		old._keg = null
		return old
	var a := FuseArt.new()
	a.name = "FuseArt"
	a.data = d
	a.enemy = e
	a.bones = Live3DBonePoints.new(rig)
	e.add_child(a)
	e.set_meta(META, a)
	return a


func _process(delta: float) -> void:
	_clock += delta
	var blast := FuseBlast.of(enemy)
	var lit := blast != null and bool(blast.state().lit)
	if lit and not _was_lit:
		_lit_at = _clock
	if lit or _was_lit:  # 꺼진 동안은 그릴 것 없음 (통은 3D 판)
		queue_redraw()
	_was_lit = lit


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


## 뼈에 붙은 통 판 (그림이 keg_art인 Sprite3D). 없으면 null.
static func find_keg(rig: Node, tex: Texture2D) -> Sprite3D:
	var pivot := MetaRef.valid(rig.get("pivot") if is_instance_valid(rig) else null) as Node
	if pivot == null or tex == null:
		return null
	for n in pivot.find_children(Live3DAttach.NODE_PREFIX + "*", "BoneAttachment3D", true, false):
		for c in n.get_children():
			if c is Sprite3D and (c as Sprite3D).texture == tex:
				return c
	return null


func _draw() -> void:
	if not is_instance_valid(enemy) or enemy.sprite == null or not enemy.sprite.visible \
			or enemy.has_meta(EnemyDeathPose.META):
		return
	var blast := FuseBlast.of(enemy)
	if blast == null or blast.paused():
		return
	var st := blast.state()
	if not bool(st.lit):
		return
	if not is_instance_valid(_keg):
		_keg = find_keg(bones.rig, data.keg_art)
		if _keg == null:
			return
	var d := data
	var flip := -1.0 if enemy.sprite.flip_h else 1.0
	# 통 판 가운데·뚜껑 (세계 위쪽, 판은 세로축만 카메라를 본다) → 3D 화면 px → 이 노드.
	var half := float(_keg.texture.get_height()) * _keg.pixel_size * _keg.global_transform.basis.get_scale().y * 0.5
	var mid := _keg.global_position
	var mid_px: Vector2 = bones.rig.call("screen_px", mid)
	var lid_px: Vector2 = bones.rig.call("screen_px", mid + Vector3.UP * half * -d.fuse_base.y * 2.0)
	var keg_h := mid_px.distance_to(bones.rig.call("screen_px", mid + Vector3.UP * half)) * 2.0
	var s := Live3DBonePoints.px_scale(self, enemy) * keg_h / maxf(d.keg_px, 1.0)
	var hole := bones.to_node(self, enemy, lid_px)
	var pts := PackedVector2Array()
	for p in cut(d.fuse_path, float(st.frac)):
		pts.append(hole + Vector2(p.x * flip, p.y) * s)
	var tip := pts[pts.size() - 1]
	var heat := crackle(float(st.left), d.crackle_time)  # 마지막 crackle_time초: 0 → 1 (지지직이 빨라지고 불티가 커짐)
	var grow := lerpf(1.0, d.tell_grow, heat)
	var hz := lerpf(d.flick_hz, d.flick_hz_end, heat)
	var flick := 0.8 + 0.2 * sin(_clock * hz * TAU * 0.5) + 0.1 * sin(_clock * 37.0)
	var tick := floorf(_clock * hz)  # 지지직 한 번 = 한 칸 (불똥 자리·튐이 칸마다 바뀜)
	tip += Vector2(_hash(tick, 1.0) - 0.5, _hash(tick, 2.0) - 0.5) * d.jitter_px * heat * s
	var flare := clampf(1.0 - (_clock - _lit_at) / maxf(d.flare_time, 0.01), 0.0, 1.0) if _lit_at >= 0.0 else 0.0
	# 먹 연기: 불티 위로 두 뭉치가 번갈아 피어오른다 (불 붙는 순간은 큰 한 뭉치).
	for i in 2:
		var ph := fposmod(_clock * 0.9 + i * 0.5, 1.0)
		var at := tip + Vector2(sin(ph * 3.0 + i) * 10.0, -ph * 65.0) * s
		InkPaint.wash(self, at, (10.0 + ph * 22.0) * s, Color(d.smoke_color, d.smoke_color.a * (1.0 - ph)))
	if flare > 0.0:
		InkPaint.wash(self, tip + Vector2(0, -20) * s, d.glow_px * d.flare_k * s * (1.4 - flare * 0.4), Color(d.smoke_color, d.smoke_color.a * flare * 1.6))
	# 새끼줄: 먹 테 + 삼빛 속 (붓 획, 한 묶음).
	var b := InkBatch.new()
	for i in pts.size() - 1:
		b.stroke(pts[i], pts[i + 1], (d.rope_width + 5.0) * s, d.ink_color)
	for i in pts.size() - 1:
		b.stroke(pts[i], pts[i + 1], d.rope_width * s, d.rope_color)
	b.flush(self)
	# 불티: 빛 번짐 → 먹 테 → 주황 → 흰 심 → 먹 테 두른 불똥 (어두운 갑옷·연기·붉은 원 위에서도 살게).
	var g := d.glow_px * s * grow * flick * (1.0 + flare * (d.flare_k - 1.0))
	InkPaint.wash(self, tip, g, d.glow_color)
	var core := d.core_px * s * grow * flick
	InkPaint.stamp(self, InkPaint.DOT, tip, 0.0, Vector2.ONE * core * d.rim_k, d.ink_color)
	InkPaint.stamp(self, InkPaint.DOT, tip, _clock * 3.0, Vector2.ONE * core, d.core_color)
	InkPaint.stamp(self, InkPaint.DOT, tip, -_clock * 5.0, Vector2.ONE * core * 0.55, d.hot_color)
	var n := roundi(lerpf(float(d.spark_n), float(d.spark_n_end), heat))
	for pass_i in 2:  # 먼저 먹 테, 그 위에 밝은 불똥
		for i in n:
			var ang := TAU * (float(i) + _hash(tick, 3.0 + i)) / float(n) - PI * 0.5
			var ln := d.spark_px * s * grow * (0.5 + 0.5 * _hash(tick, 7.0 + i)) * (1.0 + 0.3 * heat)
			if pass_i == 0:
				InkPaint.tail(self, tip, Vector2.from_angle(ang), ln * 1.1, 16.0 * s, d.ink_color)
			else:
				InkPaint.tail(self, tip, Vector2.from_angle(ang), ln, 9.0 * s, d.hot_color if i % 2 == 0 else d.core_color)


## 순수 로직: 폭발까지 left초 남았을 때 지지직 세기 (crackle_time초 전 0 → 터질 때 1).
static func crackle(left: float, crackle_time: float) -> float:
	if crackle_time <= 0.0 or left < 0.0:
		return 0.0
	return clampf(1.0 - left / crackle_time, 0.0, 1.0)


## 그림만 쓰는 흔들림 (시뮬 결정성과 무관, 씨앗 없이 칸 번호로 — EmberCracks.path_angle과 같은 식).
static func _hash(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)
