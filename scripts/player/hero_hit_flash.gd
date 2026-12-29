class_name HeroHitFlash
extends RefCounted
## 영웅 맞음 번쩍 (HeroHitFlashData, 12-17): 맞은 순간 한지 흰색 → 먹 실루엣 → 풀림을 영웅 셰이더(ink_live)에 쓴다.
## 실제 시간으로 흐른다 (맞는 순간 멈춤 동안에도 번쩍이 줄지 않게). 셰이더가 없는 (구운 2D) 영웅은 이전 번쩍 그대로.

static var fake_ms := -1  # 시험용 시계 (찍기 도구가 프레임마다 올린다, -1 = 실제 시각)

static var _white_until := -1000000  # 필살: 멈춘 동안 내내 희다

var _start_ms := -1000000
var _bound: Player
var _last := Vector2(-1.0, -1.0)


static func now() -> int:
	return fake_ms if fake_ms >= 0 else GameTime.now_ms()


## 이 그림(스프라이트)에 셰이더 번쩍을 쓰나: 수묵 셰이더 재질이 붙은 3D 영웅.
static func drives(sprite: CanvasItem) -> bool:
	if sprite == null:
		return false
	var mat := sprite.material as ShaderMaterial
	return mat != null and mat.shader != null and mat.shader.resource_path.ends_with("ink_live.gdshader")


## 맞은 뒤 t초(게임 시간)가 번쩍 구간 안인가 (이 동안 무적 깜빡임을 쉰다).
static func in_window(t: float) -> bool:
	return t < HeroHitFlashData.get_default().total()


## 무적 깜빡임의 옅은 쪽 진하기 (순수): 무대가 정했으면 그것.
static func blink_alpha(d: HitReactionData, st: StageTheme) -> float:
	return st.hurt_blink_alpha if st and st.hurt_blink_alpha > 0.0 else d.blink_alpha


## (흰 몫, 먹 몫). t = 맞은 뒤 실제 초.
static func amounts(t: float, d: HeroHitFlashData = null) -> Vector2:
	if d == null:
		d = HeroHitFlashData.get_default()
	if t < 0.0 or t >= d.total():
		return Vector2.ZERO
	if t < d.white_time:
		return Vector2(1.0, 0.0)
	if t < d.white_time + d.ink_time:
		return Vector2(0.0, d.ink_amount)
	var u := (t - d.white_time - d.ink_time) / maxf(d.fade_time, 0.001)
	return Vector2(0.0, d.ink_amount * (1.0 - u))


## seconds(실제 초) 동안 흰 실루엣 그대로 (PilsalResult: 세상이 멈춘 동안).
static func hold_white(seconds: float) -> void:
	_white_until = now() + int(seconds * 1000.0)


## 한 틱: 맞은 신호를 한 번 이어 두고, 지금 몫을 재질에 쓴다 (같은 값은 다시 쓰지 않는다).
func tick(p: Player, sprite: CanvasItem) -> void:
	if p == null or sprite == null:
		return
	if _bound != p:
		_bound = p
		p.hurt.connect(func(_a: int) -> void: _start_ms = now())
		p.hurt_undone.connect(func() -> void: _start_ms = -1000000)
	var mat := sprite.material as ShaderMaterial
	if mat == null:
		return
	var a := amounts((now() - _start_ms) / 1000.0) if drives(sprite) else Vector2.ZERO
	if now() < _white_until and drives(sprite):
		a = Vector2(1.0, 0.0)
	if a != _last:
		_last = a
		mat.set_shader_parameter("hit_white", a.x)
		mat.set_shader_parameter("hit_ink", a.y)
