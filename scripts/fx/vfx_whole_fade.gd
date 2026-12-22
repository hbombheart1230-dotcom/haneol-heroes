class_name VfxWholeFade
extends Node2D
## 알파로 통째 사라지는 그림 층 (12-22 묵포공 벌): SkillVfxData.whole_fade인 그림만, 같은 수묵 셰이더에 whole_fade를 켜서
## 잡음 갉음·먹 가장자리 없이 수명 따라 옅어진다 (작은 생물 그림이 사라질 때 흙 튐 조각으로 쪼개지지 않게).
## 그런 그림이 없으면 빈 층 (그리기 0). 그림 하나 그리기는 VfxDecals.draw_item.

var _decals: VfxDecals


static func attach(decals: VfxDecals, base: ShaderMaterial) -> VfxWholeFade:
	var n := VfxWholeFade.new()
	n._decals = decals
	var m := base.duplicate() as ShaderMaterial
	m.set_shader_parameter("whole_fade", true)
	n.material = m
	decals.add_child(n)
	return n


func _draw() -> void:
	var feet := BossClearView.feet(_decals)
	for it in _decals._items:
		if (it["data"] as SkillVfxData).whole_fade:
			_decals.draw_item(self, it, feet)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
