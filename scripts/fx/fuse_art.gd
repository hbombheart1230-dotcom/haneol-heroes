class_name FuseArt
extends Node2D
## 광폭 화약통 그림 (FuseBlastData 그림·돌기 칸). 광폭 전 통은 3D 모델 등 뼈에 붙은 판 (Live3DHeroData.attachments, 12-22)
## — 소다는 12-23에 등 판을 뗐다 ("짊어지는 게 아니고 도는 건데"): 광폭 전에는 통이 없고, 광폭부터 그림만 돈다 (picture_only).
## 광폭이 켜지면 그 판을 숨기고 통이 어깨 높이로 몸 둘레를 돈다 (12-22 사용자 '나' — 이기어검술 같은 귀신 대장, KegOrbit):
## 도화선이 탈수록 빨라지고 (0.5 → 2바퀴/초), 마지막 tell초 머리 위로 솟아 거기서 터짐 그림 (FuseBlast.blast_at). 판정은 FuseBlast 그대로.
## 통 뒤 먹 꼬리 (붓 잔상), 몸 앞 반 바퀴는 밝게 · 뒤 반 바퀴는 몸 뒤 칸에 그려 몸에 가려진다 (몸 밖으로 비어져 나온 부분만 보임).
## 다시 채우는 동안(불 없음)은 통이 없고, 다시 불 붙으면 나타난다. 도화선·불티는 FuseSpark.
## 그리기: 앞뒤 칸 꼬리 묶음 + 통 1 + 도화선·불티 ≈ 5 → 8. 시뮬에서는 붙이지 않는다 (판정과 무관).

const META := &"fuse_art"

var data: FuseBlastData
var enemy: Enemy
var bones: Live3DBonePoints
var _keg: Sprite3D
var _sought: bool = false  # 등 판을 찾아 봤나 (없는 대장은 프레임마다 다시 찾지 않게)
var _was_lit: bool = false
var _lit_at: float = -1.0
var _clock: float = 0.0
## 마지막으로 그린 통 자리 (전역) — 터짐 그림 자리 (FuseBlast.blast_at). 그린 적 없으면 null.
var keg_at: Variant = null
## 몸 뒤 칸: 적의 첫 자식 (몸 그림보다 먼저 그려져 몸에 가려진다 — GiantAura·BossFrenzyAura와 같은 길).
var _back: Node2D


## EnemySprite3D._wire가 부른다: 도화선 자료가 있는 우두머리, 그림 있는 판(실시간 3D 리그)에서만 한 번.
static func attach(e: Enemy, rig: Node) -> FuseArt:
	var d := FuseBlast.data_of(e)
	if d == null or rig == null or GameTime.clock.is_valid():
		return null
	var old := MetaRef.live(e, META) as FuseArt
	if is_instance_valid(old):
		old.bones.rebind(rig)
		old._keg = null
		old._sought = false
		old._make_back()
		return old
	var art := FuseArt.new()
	art.name = "FuseArt"
	art.data = d
	art.enemy = e
	var names := PackedStringArray(d.orbit_bones)
	names.append(d.top_bone)
	art.bones = Live3DBonePoints.new(rig, names)
	e.add_child(art)
	art._make_back()
	e.set_meta(META, art)
	return art


## 몸 뒤 칸을 만든다 (없거나 풀렸을 때).
func _make_back() -> void:
	if is_instance_valid(_back):
		return
	var back := Node2D.new()
	back.name = "FuseArtBack"
	enemy.add_child(back)
	enemy.move_child(back, 0)
	var me := self
	back.draw.connect(func() -> void:
		if is_instance_valid(me):
			me._paint(back, false))
	_back = back


func _exit_tree() -> void:
	if is_instance_valid(_back):
		_back.queue_free()


func _process(delta: float) -> void:
	_clock += delta
	var blast := FuseBlast.of(enemy)
	var lit := blast != null and bool(blast.state().lit)
	if lit and not _was_lit:
		_lit_at = _clock
	if not is_instance_valid(_keg) and not _sought:
		_keg = find_keg(bones.rig, data.keg_art)
		_sought = bones.ready()
	if _keg:
		_keg.visible = blast == null  # 광폭 동안 등 판은 숨고 도는 통이 대신한다
	if lit or _was_lit:
		queue_redraw()
		if is_instance_valid(_back):
			_back.queue_redraw()
	_was_lit = lit
	if not lit:
		keg_at = null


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


## 도는 통 자리 (3D 화면 px)와 앞뒤 (−1 뒤 ~ 1 앞, 솟는 동안 앞으로) — 불 붙은 뒤 tau초 (주기 span초), 남은 left초.
func orbit_px(tau: float, span: float, left: float) -> Vector3:
	var d := data
	var centre := Vector2.ZERO
	var n := 0
	for i in d.orbit_bones.size():
		if bones.ids[i] >= 0:
			centre += bones.px(i)
			n += 1
	centre = centre / maxf(n, 1) + d.orbit_lift
	var r := KegOrbit.rise(left, d.tell)
	var ring := KegOrbit.ring(d.orbit_phase + KegOrbit.turns(tau, span, d.orbit_w0, d.orbit_w1), d.orbit_rx * (1.0 - r), d.orbit_ry * (1.0 - r))
	var at := centre + Vector2(ring.x, ring.y)
	var top := bones.ids.size() - 1
	if r > 0.0 and bones.ids[top] >= 0:
		at = at.lerp(bones.px(top) + Vector2(0, -d.rise_px), r)
	return Vector3(at.x, at.y, lerpf(ring.z, 1.0, r))


func _draw() -> void:
	_paint(self, true)


## 몸 뒤 칸 (_back, 몸 그림보다 먼저 = 몸에 가려짐)과 몸 앞 칸 (이 노드). 통·꼬리 마디·도화선은 앞뒤(z)에 따라 한 칸에만 —
## 뒤 반 바퀴는 몸에 가려져 몸 밖으로 비어져 나온 부분만 보인다 (12-22 사용자 '뒤로 갈 땐 안 보이는 게 좋을 듯', 3D처럼).
func _paint(ci: CanvasItem, front_layer: bool) -> void:
	if not is_instance_valid(enemy) or enemy.sprite == null or not enemy.sprite.visible \
			or enemy.has_meta(EnemyDeathPose.META) or not bones.ready():
		return
	var blast := FuseBlast.of(enemy)
	if blast == null or blast.paused():
		return
	var st := blast.state()
	if not bool(st.lit):
		return
	var d := data
	var flip := -1.0 if enemy.sprite.flip_h else 1.0
	var s := Live3DBonePoints.px_scale(self, enemy)
	var clk := KegOrbit.burn_clock(d, st)
	var left := float(st.left)
	var r := KegOrbit.rise(left, d.tell)
	var appear := clampf((_clock - _lit_at) / maxf(d.appear_time, 0.01), 0.0, 1.0) if _lit_at >= 0.0 else 1.0
	var o := orbit_px(clk.x, clk.y, left)
	var c := bones.to_node(self, enemy, Vector2(o.x, o.y))
	var side := d.orbit_keg_px * s * (1.0 + d.depth_k * o.z) * (1.0 + d.rise_grow * r) * lerpf(0.4, 1.0, appear)
	# 먹 꼬리: 지난 자리들을 붓 획으로 (빨라질수록 길다), 끝으로 갈수록 가늘고 옅게. 마디마다 제 앞뒤 칸에.
	var b := InkBatch.new()
	var prev := c
	var prev_z := o.z
	for i in range(1, d.tail_n + 1):
		var tau := clk.x - float(i) * d.tail_dt
		if tau < 0.0:
			break
		var q := orbit_px(tau, clk.y, left + float(i) * d.tail_dt)
		var p := bones.to_node(self, enemy, Vector2(q.x, q.y))
		var k := 1.0 - float(i) / float(d.tail_n + 1)
		if ((prev_z + q.z) * 0.5 >= 0.0) == front_layer:
			b.stroke(prev, p, side * d.tail_w * k, Color(d.tail_color, d.tail_color.a * k * appear))
		prev = p
		prev_z = q.z
	b.flush(ci)
	if front_layer:
		keg_at = to_global(c)
	if (o.z >= 0.0) != front_layer:
		return
	# 통 (앞 반 바퀴는 몸 앞을 지나며 밝게) + 도화선·불티 — 통과 같은 칸.
	var tint := Color.WHITE.lerp(d.front_tint, clampf(o.z * 2.0, 0.0, 1.0))
	tint.a *= appear
	ci.draw_set_transform(c, 0.0, Vector2(flip, 1.0))
	ci.draw_texture_rect(d.keg_art, Rect2(-side * 0.5, -side * 0.5, side, side), false, tint)
	ci.draw_set_transform(Vector2.ZERO)
	var hole := c + Vector2(d.fuse_base.x * flip, d.fuse_base.y) * side
	FuseSpark.draw(ci, d, hole, st, side / maxf(d.keg_px, 0.01), flip, _clock, _lit_at)  # 도화선은 통 크기에 맞춰


## 순수 로직: 폭발까지 left초 남았을 때 지지직 세기 (crackle_time초 전 0 → 터질 때 1).
static func crackle(left: float, crackle_time: float) -> float:
	if crackle_time <= 0.0 or left < 0.0:
		return 0.0
	return clampf(1.0 - left / crackle_time, 0.0, 1.0)


## 그림만 쓰는 흔들림 (시뮬 결정성과 무관, 씨앗 없이 칸 번호로 — EmberCracks.path_angle과 같은 식).
static func _hash(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)
