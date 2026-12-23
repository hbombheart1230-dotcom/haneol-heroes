class_name BossHitSpot
extends RefCounted
## 맞은 데만 번쩍 (메인 12-23, 사용자 "적장들 맞을 때 맞은 데 깜빡이는 게 없었나?"): 틀 대장이 맞으면 맞은 자리 둘레만 한지빛으로
## 밝아졌다 마른다 (셰이더 enemy_tone.gdshaderinc의 hit_spot·hit_glow). 몸 전체를 덮지 않으니 매 타 켠다 (쉼 없음).
## 단계(BossHitTierRow.spot_*): 평소(갑옷) 작고 짧고 어둡게, 휘청 크게 밝게, 기꺾 가장 크게, 무적 없음.
## 몸 전체가 이미 밝으면 (예고 번쩍·받아치기 번쩍·몸 전체 맞음 번쩍) 약하게. 시각은 GameTime.now_ms (멈춤과 무관, BossFlash와 같게).

## 진행 중 {t0: 시작 ms, ms: 마르는 길이, glow: 세기, hold: 머무는 ms}.
const META := &"boss_hit_spot"
## 켠 수 (시험·영상 기록).
const COUNT := &"boss_hit_spots"


## 순수: 맞은 자리 (화면 좌표) — 몸 가운데 center에서 때린 쪽(dir의 반대)으로 몸 반지름 r × inset, 세로는 눕힘 ×0.5.
static func spot_at(center: Vector2, dir: Vector2, r: float, inset: float) -> Vector2:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	return center - Vector2(d.x, d.y * 0.5) * r * inset


## 순수: 남은 세기 (0~1 × glow) — hold_ms 동안은 그대로 (획이 지나갈 때까지), 그 뒤 total_ms의 처음 1/4은 그대로였다가 마른다.
static func glow_at(elapsed_ms: float, total_ms: float, glow: float, hold_ms: float = 0.0) -> float:
	if elapsed_ms < 0.0:
		return 0.0
	if elapsed_ms < hold_ms:
		return glow
	var t := elapsed_ms - hold_ms
	if total_ms <= 0.0 or t >= total_ms:
		return 0.0
	return glow * clampf((total_ms - t) / (total_ms * 0.75), 0.0, 1.0)


## 맞는 순간 (BossHitTier.hit): 단계 줄 r의 값으로 켠다.
static func hit(e: Enemy, r: BossHitTierRow, dir: Vector2, d: BossHitTierData) -> void:
	var m := _mat(e)
	if m == null or r == null or r.spot_glow <= 0.0 or r.spot_radius <= 0.0:
		return
	var s := e.sprite
	var gs := maxf(absf(s.global_scale.x), 0.001)
	var local := s.to_local(spot_at(s.global_position, dir, e.body_radius * EnemySprite.look(e), d.spot_inset))
	var glow := r.spot_glow * (d.spot_bright_mult if bright(e) else 1.0)
	m.set_shader_parameter(&"hit_spot", Vector3(local.x, local.y, r.spot_radius / gs))
	m.set_shader_parameter(&"hit_glow", glow)
	e.set_meta(META, {"t0": GameTime.now_ms(), "ms": r.spot_time * 1000.0, "glow": glow, "hold": r.spot_hold * 1000.0})
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)


## 매 물리 틱 (BossFrame.tick): 마르게 하고, 다 마르면 끈다.
static func tick(e: Enemy) -> void:
	if not e.has_meta(META):
		return
	var st: Dictionary = e.get_meta(META)
	var g := glow_at(float(GameTime.now_ms() - int(st["t0"])), float(st["ms"]), float(st["glow"]), float(st.get("hold", 0.0)))
	var m := _mat(e)
	if m:
		m.set_shader_parameter(&"hit_glow", g)
	if g <= 0.0:
		e.remove_meta(META)


## 몸 전체가 이미 밝은가: 예고 번쩍·받아치기 번쩍·몸 전체 맞음 번쩍 (스프라이트 modulate가 밝게 올라가 있거나 번쩍 양이 실려 있음).
static func bright(e: Enemy) -> bool:
	var c: Color = e.sprite.modulate
	return c.a > 1.5 or maxf(c.r, maxf(c.g, c.b)) > 1.2


static func _mat(e: Enemy) -> ShaderMaterial:
	return e.sprite.material as ShaderMaterial if e != null and e.sprite != null else null
