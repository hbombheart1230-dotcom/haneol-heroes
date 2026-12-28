class_name BossInk
extends RefCounted
## 우두머리·중간 우두머리 먹 테두리·발밑 고리 (BossInkData). 재질 값 넣기(구운 그림·3D 같은 값)와 고리 그리기.

const DATA_PATH := "res://data/feel/boss_ink.tres"
## 먹 그림자 바깥 번짐의 세로 납작함 (Ink.weight_shadow의 unit_blob squash 0.4와 같게).
const SQUASH := 0.4

static var _data: BossInkData
## 지금 전장의 대비색 (StageTheme.boss_contrast_color, Arena.apply_theme이 넣는다). 알파 0이면 대비 없음.
static var stage_color: Color = Color(0, 0, 0, 0)


static func data() -> BossInkData:
	if _data == null:
		_data = load(DATA_PATH) as BossInkData if ResourceLoader.exists(DATA_PATH) else BossInkData.new()
	return _data


## 2 우두머리 (is_boss), 1 중간 우두머리 (boss_feel이 있는 보스 아닌 적), 0 나머지.
static func tier(d: EnemyData) -> int:
	if d == null:
		return 0
	if d.is_boss:
		return 2
	return 1 if d.boss_feel != null else 0


## 재질에 먹 테두리 값 (없는 적은 0 → 셰이더가 건너뛴다)과 대비색. 테두리·밝기 값을 다 넣은 뒤에 부른다
## (구운 그림 EnemyLook·3D EnemySprite3D 모두 같은 순서 → 같은 결과).
static func apply(m: ShaderMaterial, d: EnemyData) -> void:
	var o := data().outline(tier(d))
	var on := o.x > 0.0 and o.y > 0.0  # 폭·진하기 둘 다 있을 때만 (한쪽만 0이면 끔: 망령 테두리 자리 그대로)
	m.set_shader_parameter("ink_outline_px", o.x if on else 0.0)
	m.set_shader_parameter("ink_outline_alpha", o.y if on else 0.0)
	m.set_shader_parameter("ink_outline_color", data().outline_color)
	m.set_shader_parameter("see_mult", see(d))
	apply_contrast(m, d, stage_color)


## 몸 비침 배율: 적 자료가 정했으면(떠다니는 귀신형, EnemyData.see_through ≥ 0) 그 값, 아니면 BossInkData.see (기본 0 = 불투명).
static func see(d: EnemyData) -> float:
	if d != null and d.see_through >= 0.0:
		return d.see_through
	return data().see


## 우두머리·중간 우두머리 대비색: 테두리빛을 전장 대비색 쪽으로, 번짐·채도·밝기 조금 위로. 일반 적·대비색 없음이면 그대로 (채도 1).
static func apply_contrast(m: ShaderMaterial, d: EnemyData, col: Color) -> void:
	var c := data().contrast(tier(d))
	if c.is_empty() or col.a <= 0.0:
		m.set_shader_parameter("body_sat", 1.0)
		return
	var rim: Variant = m.get_shader_parameter("rim_color")
	var base: Color = rim if rim is Color else Color(0, 0, 0, 0)
	var k: float = c["mix"] * col.a
	var rgb := Color(base.r, base.g, base.b).lerp(Color(col.r, col.g, col.b), k)
	m.set_shader_parameter("rim_color", Color(rgb, maxf(base.a, data().contrast_rim_alpha)))
	m.set_shader_parameter("rim_width", float(_num(m, "rim_width", 2.0)) + float(c["width_add"]))
	m.set_shader_parameter("halo_alpha", maxf(_num(m, "halo_alpha", 0.0), c["halo"]))
	m.set_shader_parameter("body_lift", _num(m, "body_lift", 0.0) + float(c["lift"]))
	m.set_shader_parameter("body_sat", c["sat"])
	m.set_shader_parameter("ghost_rim_mix", _num(m, "ghost_rim_mix", 1.0) * (1.0 - k))  # 망령 색이 대비색을 덮지 않게


## 정예·중장·대장은 먹 테두리만 (사용자 12-22 "그 대장 주위 흰색 오라 같은거 빼자 부자연스러워"): 바깥 번짐과 밝은 테를 지운다.
## 재질 값을 다 넣은 맨 뒤에 부른다 (구운 그림·3D 모두). 정예 성질(affix) 테두리 색은 성질을 알리는 표시라 남긴다.
## 맞은 순간 테(flash_rim)·답 표시(AnswerMark)·거인 기운(GiantAura)은 다른 길이라 그대로.
static func ink_only(m: ShaderMaterial, d: EnemyData, affix: EliteAffixData = null) -> void:
	if TierLookData.tier(d) == 0:
		return
	m.set_shader_parameter("halo_alpha", 0.0)
	if affix == null:
		var rim: Variant = m.get_shader_parameter("rim_color")
		m.set_shader_parameter("rim_color", Color(rim if rim is Color else data().outline_color, 0.0))


## 거인 테두리 보정 (12-20, BossInkData.giant_rim_ref_look): 초거대·변신한 거인의 테두리 폭·번짐 × ref / 그림 배율 (1 이하).
## 처음 부를 때의 값을 재질에 적어 두고 그것을 기준으로 다시 곱한다 (변신으로 커지는 동안 여러 번 불러도 같은 값).
static func fit_giant(e: Enemy) -> void:
	var m := (e.sprite.material if e and e.sprite else null) as ShaderMaterial
	var ref := data().giant_rim_ref_look
	if m == null or ref <= 0.0 or e.data == null:
		return
	if not (e.data.look_size >= data().giant_look_size or GiantForm.on(e)):
		return
	if not m.has_meta(&"rim_base"):
		m.set_meta(&"rim_base", Vector2(_num(m, "rim_width", 2.0), _num(m, "halo_alpha", 0.0)))
	var base: Vector2 = m.get_meta(&"rim_base")
	var k := rim_fit(ref, e.data.sprite_scale * EnemySprite.look(e))
	m.set_shader_parameter("rim_width", base.x * k)
	m.set_shader_parameter("halo_alpha", base.y * k)


## 순수 로직: 거인 테두리 배율 (그림 배율이 ref 이하면 1).
static func rim_fit(ref: float, look: float) -> float:
	return clampf(ref / look, 0.0, 1.0) if look > 0.0 and ref > 0.0 else 1.0


static func _num(m: ShaderMaterial, key: String, fallback: float) -> float:
	var v: Variant = m.get_shader_parameter(key)
	return float(v) if v != null else fallback


## 지금 고리 진하기: 등급 값, 그 적이 예고 중이면 ring_windup_mult배 (예고를 가리지 않게). 쓰러진 몸은 0.
static func ring_alpha(e: Enemy) -> float:
	if e == null or e.has_meta(EnemyDeathPose.META):
		return 0.0
	var a := data().ring(tier(e.data)).y
	if e.attack and e.attack.state == EnemyAttack.State.WINDUP:
		a *= data().ring_windup_mult
	return a


## 발밑 붓 그늘 (EnemyArt.draw, 예고 채움보다 먼저 = 아래): 등급을 선 고리 대신 넓게 번진 먹 그늘 한 겹으로 (12-24 '근거 없는 고리',
## 거인에서는 가는 검은 타원 선으로 보였다). shadow_r는 먹 그림자 반지름. 예고 중엔 옅게 (ring_alpha).
static func draw_ring(e: Enemy, center: Vector2, shadow_r: float) -> void:
	var a := ring_alpha(e)
	if a <= 0.0:
		return
	var r := data().ring(tier(e.data))
	var duel := BossDuelData.of_data(e.data)  # 맞서는 장수: 작은 몸에 넓고 진한 그늘, 존재감 동안 더 넓게
	if duel:
		r.x *= duel.ring_scale * lerpf(1.0, sqrt(duel.presence_ring_width_mult), BossDuelPresence.k_of(e))
		a = minf(a * duel.ring_alpha_mult, 1.0)
	e.draw_set_transform(center, 0.0, Vector2(1.0, SQUASH))  # 그림자(Ink.weight_shadow)와 같은 납작한 바닥 원
	var shade := Color(data().outline_color, a * data().shade_alpha)
	if e.data.is_boss:
		Ink.pool(e, shadow_r * r.x * data().shade_scale, Color(shade, minf(shade.a * 1.25, 1.0)))  # 계단지지 않게 (34)
	else:
		InkPaint.wash(e, Vector2.ZERO, shadow_r * r.x * data().shade_scale, shade)
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
