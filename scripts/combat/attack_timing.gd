class_name AttackTiming
extends RefCounted
## 무기와 피해 시점 맞추기 (타격감 2차 W2, 순수 함수).
## 적: 예고 동안 0 → 맞닿는 프레임 직전까지, 피해 순간 맞닿는 프레임, 회복 동안 나머지 프레임.
## 영웅: 근접 피해를 맞닿는 프레임까지 늦춘다 (지연 = strike / fps, 범위 안으로).


## 적 공격 동작의 지금 프레임. windup_ratio·recover_ratio는 0~1, recovering이면 회복 중.
static func enemy_frame(recovering: bool, windup_ratio: float, recover_ratio: float, strike: int, frames: int) -> int:
	if frames <= 1:
		return 0
	var s := clampi(strike, 0, frames - 1)
	if recovering:
		var rest := frames - s
		return clampi(s + int(recover_ratio * rest), s, frames - 1)
	if s == 0:
		return 0
	return clampi(int(windup_ratio * s), 0, s - 1)


## 영웅 근접 피해 지연(초). override ≥ 0이면 그 값, 아니면 맞닿는 프레임 / fps를 [lo, hi]로.
static func melee_delay(override: float, strike: int, fps: float, lo: float, hi: float) -> float:
	if override >= 0.0:
		return override
	if fps <= 0.0 or strike < 0:
		return lo
	return clampf(strike / fps, lo, hi)


## 시트 칸 px → 월드 오프셋 (스프라이트 위치·배율 적용). 기록이 없으면 fallback.
static func tip_offset(tip_px: Vector2, sprite_pos: Vector2, sprite_scale: Vector2, fallback: Vector2) -> Vector2:
	if tip_px == Vector2.INF:
		return fallback
	return sprite_pos + tip_px * sprite_scale


## 이 영웅의 근접 피해 지연 (데이터 또는 시트의 맞닿는 프레임, 연계 동작마다). AutoAttack.melee_delay (파일 나눔).
static func melee_delay_for(a: AutoAttack) -> float:
	var d := a.stats()
	if d.melee_delay >= 0.0:
		return d.melee_delay
	var bite := a.player.hero.blade_bite if a.player and a.player.hero else null
	if bite and bite.enabled and a.player.contact:  # 칼이 몹 몸에 닿는 바로 그 장면 (HeroContact, 범위로 자르지 않는다)
		var t := a.player.contact.contact_time(StringName(a.chain_anim()))
		if t >= 0.0:
			return clampf(t / maxf(bite.swing_speed, 0.05), bite.contact_min, bite.contact_max)
	var sheet := a.player.hero.sprite_sheet if a.player and a.player.hero else null
	var feel := Feedback.feel_data()
	var anim := a.chain_anim()
	if sheet == null or not sheet.has_anim(anim):
		return feel.melee_delay_min
	var i := sheet.anim_names.find(anim)
	return AttackTiming.melee_delay(-1.0, sheet.strike_frame(anim), sheet.fps[i], feel.melee_delay_min, feel.melee_delay_max)


## 손을 떠나기까지(초): 데이터, 음수면 시트 던지는 동작의 맞닿는 프레임 (근접과 같은 방식). AutoAttack.release_delay.
static func release_delay_for(a: AutoAttack) -> float:
	var d := a.stats()
	if d.release_delay >= 0.0:
		return d.release_delay
	var sheet := a.player.hero.sprite_sheet if a.player and a.player.hero else null
	var feel := Feedback.feel_data()
	var anim := a._release_anim if a._release_anim != "" else String(d.ranged_anim)
	if sheet == null or not sheet.has_anim(anim):
		return feel.release_delay_min
	var i := sheet.anim_names.find(anim)
	return AttackTiming.melee_delay(-1.0, sheet.strike_frame(anim), sheet.fps[i], feel.release_delay_min, feel.release_delay_max)


## 탄이 나가는 자리 (영웅 기준 오프셋): 시트에 무기 끝이 기록돼 있으면 던지는 동작의 맞닿는 프레임에서
## (T2, 방향마다 다름), 없으면 release_offset (앞으로 x, 위로 y). AutoAttack.release_point.
static func release_point_for(a: AutoAttack, dir: Vector2, d: BasicAttackData) -> Vector2:
	var fallback := dir * d.release_offset.x + Vector2(0, -d.release_offset.y)
	var h := a.player.hero if a.player else null
	if h == null or h.sprite_sheet == null or d.ranged_anim == &"":
		return fallback
	var anim := a._release_anim if a._release_anim != "" else String(d.ranged_anim)
	var sheet := h.sprite_sheet
	var px := sheet.tip(anim, sheet.dir_index(dir), sheet.strike_frame(anim))
	return AttackTiming.tip_offset(px, h.sprite_offset, Vector2.ONE * h.sprite_scale, fallback)
