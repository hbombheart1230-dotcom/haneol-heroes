class_name TellOwnBody
extends RefCounted
## 예고 띠가 치는 적 자신의 몸짓을 덮지 않게 (사용자 12-28 "예비동작이 잘 안 보인다", 12-29 뿌리: 예고 테·채움이 몸보다 위 층).
## 층(z)·모양·판정·예고 시간은 그대로, 그 적의 몸 타원 안에서만 옅게 (shaders/tell_own_body.gdshader). 영웅 둘레는 늘 그대로.
## 졸병만. 달리는 돌진 띠와 피할 자리가 몸 밑뿐인 표시는 건드리지 않는다. 값: TelegraphStyleData.own_* (own_alpha 1.0 = 끔).

const SHADER := preload("res://shaders/tell_own_body.gdshader")
static var front_cut := false  ## 견줌 촬영용 둘째 안: 옅게 하는 대신 몸 앞 가장자리부터 그린다


## 이 적의 예고를 몸 자리에서 옅게 하나.
static func applies(e: Enemy) -> bool:
	return TelegraphStyleData.default().own_alpha < 1.0 and e.attack != null and TelegraphOverlap.is_grunt(e) \
			and not ChargeRun.running(e) and not e.attack.is_shoot() and TellShowData.get_default().floor_visible(e.attack, e.attack.tell_level)


## 예고 테 층(rim)과 그 밑 채움(fill)에 재질 하나를 나눠 쓴다. 안 쓸 때는 떼어 예전 그대로.
static func update(e: Enemy, rim: CanvasItem, fill: CanvasItem) -> void:
	if not applies(e):
		if rim.material:
			rim.material = null
			fill.material = null
		return
	var m := rim.material as ShaderMaterial
	if m == null:
		m = ShaderMaterial.new()
		m.shader = SHADER
		rim.material = m
		fill.material = m
	var s := TelegraphStyleData.default()
	var box := body(e)
	m.set_shader_parameter(&"body", box.position)
	m.set_shader_parameter(&"body_r", box.size)
	m.set_shader_parameter(&"own_alpha", 1.0 if front_cut else s.own_alpha)
	m.set_shader_parameter(&"soft", s.own_soft)
	m.set_shader_parameter(&"hero_keep", s.own_hero_keep)
	var p := MetaRef.valid(e.target) as Node2D
	m.set_shader_parameter(&"hero", p.global_position if p else Vector2(1e6, 1e6))
	var bands := e.attack.data.kind in [EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.CHARGE]
	m.set_shader_parameter(&"cut_dir", e.attack.aim_dir if front_cut and bands else Vector2.ZERO)
	m.set_shader_parameter(&"cut_from", e.global_position + e.attack.aim_dir * e.body_radius * e.size_mult)


## 몸 타원 [가운데(전장 좌표), 반지름]: 치켜든 무기까지. 그림 자리(sprite_offset)에 견준 몫.
static func body(e: Enemy) -> Rect2:
	var s := TelegraphStyleData.default()
	var tall := absf(e.data.sprite_offset.y) * EnemySprite.look(e)
	return Rect2(e.global_position + Vector2(0.0, -tall * s.own_center), s.own_radius * tall)
