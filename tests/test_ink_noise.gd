extends GdUnitTestSuite
## 수묵 잡음 그림을 모두가 같이 쓴다 (끊김 12-13): 지휘관 공격 효과 층이 첫 공격 때 제 잡음을 새로 만들며
## S20 한산 3물결에 169ms 멈췄다. 효과 층·물결 투사체·SkillVfx가 InkNoise 하나를 쓰는지 본다.


func _noise(m: Material) -> Texture2D:
	return (m as ShaderMaterial).get_shader_parameter("noise_tex") as Texture2D


func test_texture_is_one_shared_seamless_noise() -> void:
	var t := InkNoise.texture()
	assert_object(t).is_not_null()
	assert_bool(t.seamless).is_true()
	assert_object(InkNoise.texture()).is_same(t)


func test_every_decal_layer_uses_the_shared_noise() -> void:
	var a := VfxDecals.new()
	var b := VfxDecals.new(CombatFeelData.new())
	assert_object(_noise(a.material)).is_same(InkNoise.texture())
	assert_object(_noise(b.material)).is_same(InkNoise.texture())
	a.free()
	b.free()


func test_projectile_flow_and_skill_vfx_use_the_shared_noise() -> void:
	assert_object(_noise(Projectile.flow_material())).is_same(InkNoise.texture())
	var s := SkillVfx.new()
	assert_object(_noise(s.material)).is_same(InkNoise.texture())
	s.free()
