class_name ArtTrim
extends RefCounted
## 지금 그림을 손질해 그린다 (12-23, ArtTrimData): 그 공격의 그림만 판정을 아는 제 층(VfxDecals)에 그려, 판정 밖은 옅게·끝은 고운 가루로.
## 층은 빈 것을 골라 쓰고 모자라면 하나 더 만든다 (아직 떠 있는 앞 타의 그림이 다음 타의 판정으로 바뀌지 않게, 통합 검토 12-23). 새 셰이더 없음 — ink_decal에 판정 칸만 넣는다. 판정·시간 그대로.

## 층 상한: 넷이 다 차 있으면 가장 먼저 쓴 층을 다시 쓴다 (그림 한 장이 1초 안에 사라져 보통은 하나로 충분하다).
const LAYERS := 4
const META := &"art_trim_%d"
const USED := &"art_trim_used"

static var _now: VfxDecals
static var _used := 0
static var _pushing := false
## 한 번 치는 동안(휘두름·맞닿음·뒤 자국)은 같은 층: [공격 id, 틀, 층].
static var _same: Array = [0, -1, null]
const TWEEN := &"art_trim_push"


static func on() -> bool:
	return _now != null


## 움직이는 기술을 그리는 중인가: 그림이 그어지지 않고 온전히 나온다 (EnemyAttackFx.boosted).
static func pushing() -> bool:
	return _pushing


static func layer_or(dec: VfxDecals) -> VfxDecals:
	return _now if _now else dec


static func trims(fx: EnemyFxSet, d: EnemyAttackData) -> ArtTrimData:
	var s := fx.element_set() if fx else null
	if s == null or s.trim == null or d == null or (area(d, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)["r"] as float) <= 1.0:
		return null
	return s.trim if listed(s, d) else null


## 이 원소 벌이 손질하는 기술인가.
static func listed(s: BossElementSet, d: EnemyAttackData) -> bool:
	return s.trim != null and ((s.trim.all_cones and d.kind == EnemyAttackData.Kind.CONE) or s.trim.moves.has(BossElementFx.move_id(d)))


## 손질하며 원소 획도 안 긋는 기술인가.
static func strokeless(s: BossElementSet, d: EnemyAttackData) -> bool:
	return listed(s, d) and not s.trim.strokes


## 층째 움직이는 기술인가 (밀어내기·도끼 내려찍기).
static func moving(fx: EnemyFxSet, d: EnemyAttackData) -> bool:
	var t := trims(fx, d)
	return t != null and t.motions.has(BossElementFx.move_id(d))


## 층 전체를 공격 자리(at)를 가운데로 움직인다 (ArtMotionData). null이면 제자리.
static func _move(dec: VfxDecals, at: Vector2, m: ArtMotionData) -> void:
	if dec == null:
		return
	var old: Tween = dec.get_meta(TWEEN) if dec.has_meta(TWEEN) else null
	if old:
		old.kill()
		dec.remove_meta(TWEEN)
	dec.transform = Transform2D.IDENTITY
	var early := m.scatter_from if m and m.scatter_from > 0.0 else dec.feel.decal_dissolve_from
	for x in materials(dec):
		x.set_shader_parameter("dissolve_from", early)
		if m and m.soft_px > 0.0:
			x.set_shader_parameter("area_soft", m.soft_px)
			x.set_shader_parameter("area_out", m.outside)
	if m == null:
		return
	var step := func(t: float) -> void: dec.transform = about(at, m.scale_at(t)).translated(Vector2(0, -m.lift_at(t)))
	step.call(0.0)
	var life := m.open_time + m.fly
	var tw := dec.create_tween()
	tw.tween_method(step, 0.0, life, life)
	dec.set_meta(TWEEN, tw)


## at을 가운데로 k배 (순수, 시험용).
static func about(at: Vector2, k: float) -> Transform2D:
	return Transform2D(Vector2(k, 0), Vector2(0, k), at * (1.0 - k))


## 이 공격의 그림 그리기를 감싼다: 손질하는 기술이면 그동안 EnemyAttackFx.play가 제 층에 그린다.
static func wrap(fx: EnemyFxSet, d: EnemyAttackData, origin: Vector2, atk: EnemyAttack, draw: Callable) -> void:
	var t := trims(fx, d)
	if t:
		var a := area(d, origin, atk.target_point, atk.aim_dir)
		var m := t.motions.get(BossElementFx.move_id(d)) as ArtMotionData
		_pushing = m != null
		if _same[0] == atk.get_instance_id() and _same[1] == Engine.get_process_frames() and is_instance_valid(_same[2]):
			_now = _same[2]
		else:
			_now = _layer(t, a)
			_move(_now, a["at"], m)
			_same = [atk.get_instance_id(), Engine.get_process_frames(), _now]
	draw.call()
	_now = null
	_pushing = false


## 판정 (순수, 시험용): {at 가운데, r 반지름, aim, half 반각(라디안, PI = 원)}. 띠는 r = 0 (손질 안 함).
static func area(d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2) -> Dictionary:
	match int(d.kind):
		EnemyAttackData.Kind.CONE:
			return {"at": origin, "r": d.radius, "aim": aim, "half": deg_to_rad(d.angle_degrees) * 0.5}
		EnemyAttackData.Kind.SLAM:
			return {"at": target, "r": d.radius, "aim": aim, "half": PI}
		EnemyAttackData.Kind.SHOCKWAVE:
			return {"at": origin, "r": d.radius, "aim": aim, "half": PI}
	return {"at": origin, "r": 0.0, "aim": aim, "half": PI}


static func _layer(t: ArtTrimData, a: Dictionary) -> VfxDecals:
	var f := Feedback.instance
	if f == null or f.fx == null:
		return null
	var dec: VfxDecals = null
	var oldest: VfxDecals = null
	var i := 0
	while i < LAYERS and dec == null:
		var d := MetaRef.live(f, StringName(META % i)) as VfxDecals
		if d == null:
			break
		if idle(d):
			dec = d
		elif oldest == null or int(d.get_meta(USED, 0)) < int(oldest.get_meta(USED, 0)):
			oldest = d
		i += 1
	if dec == null and i >= LAYERS:
		dec = oldest
	if dec == null:
		dec = VfxDecals.new(f.feel)
		dec.name = "ArtTrim%d" % i
		dec.paint_rank = BossBrush.rank()
		dec.z_as_relative = false
		dec.z_index = f.feel.skill_art_z  # 몸 아래
		f.fx.add_child(dec)
		f.set_meta(StringName(META % i), dec)
	_used += 1
	dec.set_meta(USED, _used)
	for m in materials(dec):
		m.set_shader_parameter("area_on", true)
		m.set_shader_parameter("area", Vector4((a["at"] as Vector2).x, (a["at"] as Vector2).y, a["r"], a["half"]))
		m.set_shader_parameter("area_dir", (a["aim"] as Vector2).normalized())
		m.set_shader_parameter("area_out", t.outside)
		m.set_shader_parameter("area_soft", t.soft_px)
		m.set_shader_parameter("noise_uv", t.grain)
		m.set_shader_parameter("ink", Color(t.powder, 1.0))
		m.set_shader_parameter("edge_ink", t.powder.a)
		m.set_shader_parameter("ramp_cool", 0.0)  # 식으며 까매지지 않게
	return dec


## 이 층에 떠 있는 그림이 없나.
static func idle(dec: VfxDecals) -> bool:
	return dec.count() + dec.strip_count() + dec.ring_count() + dec.pieces.set_count() == 0


## 이 층이 그림을 그리는 재질 모두 (같은 수묵 셰이더).
static func materials(dec: VfxDecals) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for n: Node in [dec] + dec.find_children("*", "CanvasItem", true, false):
		var m := (n as CanvasItem).material as ShaderMaterial
		if m and m.shader == VfxDecals.SHADER and not out.has(m):
			out.append(m)
	return out
