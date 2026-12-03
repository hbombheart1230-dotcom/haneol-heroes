class_name SynergyMarkLayer
extends Node2D
## 짝패 표식 보이기 (SynergyMark의 show_drips·glow_button, 기본 꺼짐 — 2026-12-02 시안 build/plan/synergy_visible.gif):
## 표식이 남은 적 몸에서 방울이 떨어지고 발밑에 웅덩이 (젖음 흰 거품·감전 불티·별빛·먹 — 색은 표식마다 drip_color),
## 그리고 '센 기술' 단추가 빛나도록 표식 있는 적이 있는지 알려 준다 (SkillButtonDrawer). 전장(FxLayer 옆)에 하나.

## 방울 그림 (붓 먹 튐 한 장, 2026-12-02 그리는 양 규칙: 원 하나는 도형 수십 개).
const DROP := preload("res://assets/vfx/brush_splat.png")
const NAME := &"SynergyMarkLayer"

static var instance: SynergyMarkLayer
var _tracked: Array = []  # [weakref(Enemy), SynergyMark]
var _t := 0.0


## FxLayer 옆에 하나 만들어 돌려준다 (없으면 null).
static func ensure(fx: Node) -> SynergyMarkLayer:
	if is_instance_valid(instance) and instance.is_inside_tree():
		return instance
	if fx == null or not is_instance_valid(fx) or fx.get_parent() == null:
		return null
	var l := fx.get_parent().get_node_or_null(NodePath(String(NAME))) as SynergyMarkLayer
	if l == null:
		l = SynergyMarkLayer.new()
		l.name = NAME
		l.z_index = 5
		fx.get_parent().add_child(l)
	instance = l
	return l


func track(en: Enemy, eff: SynergyMark) -> void:
	for p in _tracked:
		if p[0].get_ref() == en and p[1] == eff:
			return
	_tracked.append([weakref(en), eff])


## 이 기술(SkillDef.id)이 세게 들어갈 표식 있는 적이 지금 있는지 (단추 빛남을 켠 짝만).
static func any_marked(skill_id: StringName) -> bool:
	if not is_instance_valid(instance) or skill_id == &"":
		return false
	for p in instance._tracked:
		var en := p[0].get_ref() as Enemy
		var eff: SynergyMark = p[1]
		if eff.glow_button and eff.bonus_skill == skill_id and en and eff.marked(en) and en.health.is_alive():
			return true
	return false


func _process(delta: float) -> void:
	_t += delta
	_tracked = _tracked.filter(func(p: Array) -> bool:
		var en := p[0].get_ref() as Enemy
		return en != null and is_instance_valid(en) and en.health.is_alive() and (p[1] as SynergyMark).marked(en))
	queue_redraw()


func _draw() -> void:
	for i in _tracked.size():
		var en := _tracked[i][0].get_ref() as Enemy
		var eff: SynergyMark = _tracked[i][1]
		if en == null or not eff.show_drips:
			continue
		var p := to_local(en.global_position)
		var r := en.body_radius * en.size_mult
		for d in eff.drip_count:  # 몸에서 떨어지는 방울 (위상이 엇갈려 끊임없이)
			var ph := fmod(_t * eff.drip_speed + float(d) / eff.drip_count + i * 0.17, 1.0)
			var dp := p + Vector2((float(d) / maxf(eff.drip_count - 1, 1) - 0.5) * r * 1.2, -r * 1.4 + ph * r * 1.8)
			var ds := eff.drip_size * 3.2  # 그림 가장자리 여백만큼 크게 (예전 지름 2×drip_size와 보이는 크기를 맞춤, 검토 20e2a0cb)  # 먹 튐 그림 한 장 (동그라미 대신, 그리는 양도 적다: 원 하나 = 도형 수십 개)
			draw_texture_rect(DROP, Rect2(dp - Vector2(ds, ds) * 0.5, Vector2(ds, ds)), false, Color(eff.drip_color, eff.drip_color.a * (1.0 - ph)))
		var pr := r * 1.1  # 발밑 웅덩이: 먹 번짐 그림을 눌러서
		draw_texture_rect(InkPaint.WASH, Rect2(p + Vector2(-pr, r * 0.9 - pr * 0.35), Vector2(pr * 2.0, pr * 0.7)), false,
			Color(eff.drip_color, eff.drip_color.a * 0.3))
