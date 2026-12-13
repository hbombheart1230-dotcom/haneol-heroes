extends GdUnitTestSuite
## 수묵 잡음 그림을 모두가 같이 쓴다 (끊김 12-13): 지휘관 공격 효과 층이 첫 공격 때 제 잡음을 새로 만들며
## S20 한산 3물결에 169ms 멈췄다. 효과 층·물결 투사체·SkillVfx가 InkNoise 하나를 쓰는지 본다.


func _noise(m: Material) -> Texture2D:
	return (m as ShaderMaterial).get_shader_parameter("noise_tex") as Texture2D


func test_texture_is_one_shared_seamless_noise() -> void:
	var t := InkNoise.texture()
	assert_object(t).is_not_null()
	assert_bool(t.seamless).is_true()
	# 예전 쓰는 곳마다 만들던 것과 같은 설정 (엔진 기본 크기·FastNoiseLite 기본값·씨앗 0): 모양이 그대로
	var ref := NoiseTexture2D.new()
	assert_int(t.width).is_equal(ref.width)
	assert_int(t.height).is_equal(ref.height)
	assert_object(t.noise).is_instanceof(FastNoiseLite)
	var n := t.noise as FastNoiseLite
	var base := FastNoiseLite.new()
	assert_int(n.seed).is_equal(base.seed)
	assert_int(n.noise_type).is_equal(base.noise_type)
	assert_float(n.frequency).is_equal(base.frequency)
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
