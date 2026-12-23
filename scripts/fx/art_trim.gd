class_name ArtTrim
extends RefCounted
## 지금 그림을 손질해 그린다 (12-23, ArtTrimData): 그 공격의 그림만 판정을 아는 제 층(VfxDecals)에 그려, 판정 밖은 옅게·끝은 고운 가루로.
## 층은 둘을 번갈아 쓴다 (앞 타의 그림이 다음 타의 판정으로 바뀌지 않게). 새 셰이더 없음 — ink_decal에 판정 칸만 넣는다. 판정·시간 그대로.

const LAYERS := 2
const META := &"art_trim_%d"

static var _now: VfxDecals
static var _turn := 0


static func on() -> bool:
	return _now != null


static func layer_or(dec: VfxDecals) -> VfxDecals:
	return _now if _now else dec


static func trims(fx: EnemyFxSet, d: EnemyAttackData) -> ArtTrimData:
	var s := fx.element_set() if fx else null
	if s == null or s.trim == null or d == null or (area(d, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)["r"] as float) <= 1.0:
		return null
	return s.trim if s.trim.moves.is_empty() or s.trim.moves.has(BossElementFx.move_id(d)) else null


## 이 공격의 그림 그리기를 감싼다: 손질하는 기술이면 그동안 EnemyAttackFx.play가 제 층에 그린다.
static func wrap(fx: EnemyFxSet, d: EnemyAttackData, origin: Vector2, atk: EnemyAttack, draw: Callable) -> void:
	var t := trims(fx, d)
	if t:
		_now = _layer(t, area(d, origin, atk.target_point, atk.aim_dir))
	draw.call()
	_now = null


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
	_turn = (_turn + 1) % LAYERS
	var key := StringName(META % _turn)
	var dec := MetaRef.live(f, key) as VfxDecals
	if dec == null:
		dec = VfxDecals.new(f.feel)
		dec.name = "ArtTrim%d" % _turn
		dec.paint_rank = BossBrush.rank()
		dec.z_as_relative = false
		dec.z_index = f.feel.skill_art_z  # 몸 아래
		f.fx.add_child(dec)
		f.set_meta(key, dec)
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


## 이 층이 그림을 그리는 재질 모두 (같은 수묵 셰이더).
static func materials(dec: VfxDecals) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for n: Node in [dec] + dec.find_children("*", "CanvasItem", true, false):
		var m := (n as CanvasItem).material as ShaderMaterial
		if m and m.shader == VfxDecals.SHADER and not out.has(m):
			out.append(m)
	return out
