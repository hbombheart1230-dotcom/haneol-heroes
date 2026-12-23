class_name BossHitTier
extends RefCounted
## 대장을 칠 때 네 단계 손맛 (BossHitTierData, 12-23): 무적 = 튕김, 평소(갑옷) = 덜 박힘, 휘청 = 박힘, 기꺾 = 가장 깊게.
## EnemyDamage.on_damaged가 맞는 순간에만 부른다 — 영웅의 휘두름·4타·기술 세기는 그대로, 잡몹·정예·중장도 그대로 (NONE).
## 있는 소리·먹 방울·떨림·숫자만 쓴다 (새 그림 없음). 와키 군기 '막힘' 글(BossArmorFx)은 그대로 따로.

enum Tier { NONE, BOUNCE, ARMOR, STAGGER, GROGGY }

const DATA := preload("res://data/feel/boss_hit_tiers.tres")

## 덧소리·재질 소리·비끼는 쪽 번갈이 (난수 안 씀: 시뮬 씨앗 그대로).
static var _turn := 0


## 이 적을 지금 치면 어느 단계인가 (틀이 걸린 대장만, 그 밖은 NONE).
static func of(e: Enemy) -> Tier:
	if e == null or not is_instance_valid(e) or e.data == null or not e.data.is_boss or BossFrame.of(e) == null:
		return Tier.NONE
	if e.phase_invuln > 0.0 or BossFrenzyRoar.roaring(e):
		return Tier.BOUNCE
	if BossBreak.broken(e):
		return Tier.GROGGY if e.has_meta(BossFrame.GROGGY) else Tier.STAGGER
	return Tier.ARMOR


static func row(t: Tier, d: BossHitTierData = DATA) -> BossHitTierRow:
	match t:
		Tier.BOUNCE:
			return d.bounce
		Tier.ARMOR:
			return d.armor
		Tier.STAGGER:
			return d.stagger
		Tier.GROGGY:
			return d.groggy
	return null


## 맞은 대장의 멈칫(떨림) 길이 배율 (대장이 아니면 1).
static func shake_mult(e: Enemy, amount: int = 0) -> float:
	var r := row(for_hit(e, amount))
	return r.shake_mult if r else 1.0


## 이 타의 단계: 무적 단계라도 피해가 들어갔으면 (외침 끝자락 등 무적이 먼저 풀린 틈) 튕김이 아니라 갑옷 — 맞은 것으로 센 타가
## 숫자·맞는 소리 없이 지나가지 않게. 피해 0인 무적 타는 맞은 셈(Feedback.hit_serial·연타 수)에 안 든다.
static func for_hit(e: Enemy, amount: int) -> Tier:
	var t := of(e)
	return Tier.ARMOR if t == Tier.BOUNCE and amount > 0 else t


## 이 타의 움찔 배율을 정한다 (HitReaction.on_hit 앞): 타마다 기준 값에서 새로 셈 (곱이 쌓이지 않음, 검토 12-23).
static func flinch(e: Enemy, amount: int) -> void:
	if e.reaction == null:
		return
	var r := row(for_hit(e, amount))
	e.reaction.flinch_mult = r.flinch_mult if r else 1.0


## 순수: 먹 방울 수 (0배면 없음, 그 밖에는 적어도 하나).
static func drops(base: int, mult: float) -> int:
	return 0 if mult <= 0.0 or base <= 0 else maxi(roundi(base * mult), 1)


## 순수: 먹이 튀는 쪽 — 비끼는 각도가 있으면 맞은 방향에서 좌우 번갈아 옆으로, 없으면 맞은 쪽 뒤로.
static func drop_dir(dir: Vector2, glance_deg: float, turn: int) -> Vector2:
	return dir if glance_deg == 0.0 else dir.rotated(deg_to_rad(glance_deg) * (1.0 if turn % 2 == 0 else -1.0))


## 순수: 먹이 나오는 자리 — 몸 가운데 pos에서 맞은 방향 dir(영웅 반대쪽)으로 몸 반지름 r × k (세로는 눕힘 ×0.5).
static func drops_from(pos: Vector2, dir: Vector2, r: float, k: float) -> Vector2:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	return pos + Vector2(d.x, d.y * 0.5) * r * k


## 맞는 순간의 숫자·먹 튐·소리 (Feedback.enemy_hit 대신, t != NONE일 때). 인자는 enemy_hit과 같다.
static func hit(e: Enemy, t: Tier, amount: int, dir: Vector2, style: int, bonus: int, number_at: Vector2, heavy: bool) -> void:
	var r := row(t)
	var fb := Feedback.instance
	if amount > 0:
		Feedback.hit_serial += 1
	if fb == null or r == null:
		return
	_turn += 1
	var pos := e.global_position
	BossHitSpot.hit(e, r, dir, DATA)  # 맞은 데만 번쩍 (매 타)
	if fb.fx:
		if r.number_scale > 0.0 and (amount > 0 or t != Tier.BOUNCE):
			fb.fx.add_number(pos if number_at == Vector2.INF else number_at, amount,
				style if style >= 0 else int(amount >= fb.feel.big_hit_damage), r.number_scale, r.number_alpha)
		ImpactFx.hit_label(fb, pos, bonus)
	if fb.kill_fx:
		var n := drops(fb.feel.drops_for(amount), r.drops_mult)
		if n > 0:
			fb.kill_fx.drops(drops_from(pos, dir, e.body_radius * EnemySprite.look(e), r.drops_origin), drop_dir(dir, r.drops_glance_deg, _turn), n, Ink.INK, r.drops_size, r.drops_speed, r.drops_spread)
	_sound(fb, r, amount, heavy)
	if heavy and amount > 0 and r.heavy_trauma > 0.0:
		fb.add_trauma(r.heavy_trauma, dir)


static func _sound(fb: Feedback, r: BossHitTierRow, amount: int, heavy: bool) -> void:
	if r.body or (heavy and r.heavy_body and amount > 0):
		FeedbackAudio.play_hit(fb, amount)
	elif r.layer_pitch > 0.0:
		var layers := fb.hit_layers()
		if not layers.is_empty():
			_quiet(FeedbackAudio.play(fb, layers[_turn % layers.size()], 0.04, r.layer_pitch, 0.0), r.layer_db)
	if not r.extra.is_empty():
		_quiet(FeedbackAudio.play(fb, r.extra[_turn % r.extra.size()], r.extra_gap, r.extra_pitch, 0.0), r.extra_db)


static func _quiet(p: AudioStreamPlayer, db: float) -> void:
	if p and db != 0.0:
		p.volume_db += db


## 이 타에 몸 전체 번쩍(BossFlash)을 켜나: 틀 대장은 큰 타(강타·큰 피해)에만, 그 밖의 적은 늘 (예전 그대로).
static func body_flash(e: Enemy, amount: int, heavy: bool, d: BossHitTierData = DATA) -> bool:
	var t := for_hit(e, amount)
	if t == Tier.BOUNCE:
		return false  # 무적 튕김: 둔한 소리 하나만 (몸 번쩍 없음)
	if not d.body_flash_big_only or t == Tier.NONE:
		return true
	var feel := Feedback.feel_data()
	return heavy or (feel != null and amount >= feel.big_hit_damage)
