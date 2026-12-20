class_name EmberCracks
extends Node2D
## 뼈를 따라가는 잉걸 금 (EmberCrackData, Live3DHeroData.ember_cracks): 실시간 3D 적 위에 2D 붓 금을 그린다.
## 뼈의 3D 자리 → 3D 화면 px (Live3DRig.screen_px) → 몸 그림 안 자리 → 이 노드 자리 (BladeTrailFx와 같은 길).
## 그리기: 금 전부 한 묶음 = 그리기 호출 1. 쓰러지면(EnemyDeathPose) 그리지 않는다. 시뮬(GameTime.clock)에서는 붙이지 않는다.

const META := &"ember_cracks"

var data: EmberCrackData
var enemy: Enemy
var rig: Node
var _skel: Skeleton3D
var _ids: PackedInt32Array = PackedInt32Array()
var _breath: int = -1
var _t: float = 0.0


## EnemySprite3D._wire가 부른다: 자료가 있고 그림이 있는 판에서만 한 번 붙인다.
static func attach(e: Enemy, l: Live3DHeroData, r: Node) -> EmberCracks:
	if e == null or l == null or l.ember_cracks == null or r == null or GameTime.clock.is_valid():
		return null
	var old := e.get_meta(META, null) as EmberCracks
	if is_instance_valid(old):
		old.rig = r
		old._skel = null
		return old
	var c := EmberCracks.new()
	c.data = l.ember_cracks
	c.enemy = e
	c.rig = r
	c.name = "EmberCracks"
	e.add_child(c)
	e.set_meta(META, c)
	return c


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(enemy) or enemy.sprite == null or not enemy.sprite.visible or enemy.has_meta(EnemyDeathPose.META):
		return
	if not _find_bones():
		return
	var vis := GiantForm.progress(enemy) if data.reveal_on_giant else 1.0
	if vis <= 0.0:
		return
	var s := absf(enemy.sprite.global_transform.get_scale().x) / maxf(absf(global_transform.get_scale().x), 0.0001)
	var b := InkBatch.new()
	for i in _ids.size():
		if _ids[i] < 0:
			continue
		var at := _to_local(_bone_px(_ids[i]) + data.offsets[i])
		var k := vis * lerpf(data.min_k, 1.0, 0.5 + 0.5 * sin(TAU * data.breathe_hz * _t * (1.0 + 0.37 * float(i % 4)) + float(i) * 1.9))
		var p0 := at
		for j in data.segments:
			var ang := path_angle(i, j)
			var reach := clampf(vis * float(data.segments) - float(j), 0.0, 1.0)  # 변신하며 금이 마디마디 그어진다
			if reach <= 0.0:
				break
			var p1 := p0 + Vector2.from_angle(ang) * data.seg_len * (1.0 + data.seg_var * float((i + j) % 3) * 0.5) * s * reach
			b.stroke(p0, p1, data.glow_width * s, Color(data.glow_color, data.glow_color.a * k))
			b.stroke(p0, p1, data.core_width * s, Color(data.core_color, data.core_color.a * k))
			p0 = p1
	if _breath >= 0:
		_draw_breath(b, _to_local(_bone_px(_breath) + data.breath_offset), s, vis)
	b.flush(self)


## 입김: 머리 앞에서 옅은 붓 김 세 가닥이 피어올라 옆으로 흩어지며 사라진다 (breath_every초마다).
func _draw_breath(b: InkBatch, at: Vector2, s: float, vis: float) -> void:
	var ph := fposmod(_t, data.breath_every) / data.breath_every
	if ph > 0.6:
		return  # 쉬는 틈 (늘 뿜지 않게)
	var u := ph / 0.6
	var a := data.breath_color.a * vis * sin(PI * u)
	for w in 3:
		var side := float(w - 1)
		var p0 := at + Vector2(side * 9.0, -data.breath_rise * 0.5 * u) * s
		var p1 := p0 + Vector2(side * 14.0 + 10.0 * sin(TAU * u + side), -data.breath_rise * (0.35 + 0.3 * u)) * s
		b.stroke(p0, p1, data.breath_width * s * (1.0 - 0.5 * u), Color(data.breath_color, a))


## 순수 로직: 금 i의 마디 j 방향 (금마다 같은 꺾임 — 씨앗 없이 번호로, 시뮬 결정성과 무관한 그림만).
## 옆으로 가는 갈지자 금: 아래로 늘어진 획은 흐르는 피처럼 읽혀(12-20 astra·메인) 마디가 수평에서 MAX_TILT 넘게 기울지 않는다.
const MAX_TILT := 0.95
static func path_angle(i: int, j: int) -> float:
	var r := fposmod(sin(float(i * 7 + j * 3) + 0.5) * 43758.5453, 1.0)
	var base := -0.3 + 0.6 * r + (PI if i % 2 == 1 else 0.0)  # 금마다 왼쪽·오른쪽
	var kink := 0.6 * (1.0 if (i + j) % 2 == 0 else -1.0)  # 위·아래로 번갈아 꺾임
	return base + (kink if j % 2 == 1 else 0.0)


func _find_bones() -> bool:
	if is_instance_valid(_skel):
		return not _ids.is_empty()
	var pivot := MetaRef.valid(rig.get("pivot") if is_instance_valid(rig) else null) as Node
	if pivot == null:
		return false
	var found: Array = pivot.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return false
	_skel = found[0]
	_ids = PackedInt32Array()
	for i in mini(data.bones.size(), data.offsets.size()):
		_ids.append(_skel.find_bone(data.bones[i]))
	_breath = _skel.find_bone(data.breath_bone) if data.breath_bone != "" else -1
	return not _ids.is_empty()  # 없는 뼈(-1)는 그릴 때 건너뛴다


func _bone_px(id: int) -> Vector2:
	var p := (_skel.global_transform * _skel.get_bone_global_pose(id)).origin
	return rig.call("screen_px", p)


## 3D 화면 px → 몸 그림 안 자리 → 이 노드 자리.
func _to_local(px: Vector2) -> Vector2:
	var sp := enemy.sprite
	var vp := MetaRef.valid(rig.get("viewport")) as SubViewport
	var vs := Vector2(vp.size) if vp else Vector2.ZERO
	var local := px - vs * 0.5 + sp.offset
	if sp.flip_h:
		local.x = -local.x
	return to_local(sp.global_transform * local)
