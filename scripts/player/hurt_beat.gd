class_name HurtBeat
extends RefCounted
## 맞는 순간 한 박자 (HurtFeelData): 멈춤 + 맞은 반대쪽으로 살짝 밀림 + 움찔 차례 (그림 HeroCcReact가 count를 보고 기운다).
## PlayerHurt.take가 피해 뒤에 부른다 (막기로 막은 것·가벼운 맞음·죽는 타는 안 부름). 연속 피격은 gap 안이면 건너뛴다.

## 움찔을 건 횟수 (그림이 늘어난 것을 보고 움찔 — 판정과 무관).
var count := 0
## 마지막 반응의 밀리는 쪽 (단위 벡터, 맞은 반대쪽).
var dir := Vector2.ZERO
## 몸이 움직여 보이는 쪽 (그림만, HeroCcReact): 적장의 쓸기·찌르기는 칼·줄이 가는 쪽, 그 밖은 dir과 같다. 실제 밀림은 늘 dir.
var look_dir := Vector2.ZERO
## 마지막 반응의 움찔 곱 (HeroData.hurt_poise.flinch_mult, 없으면 1) — HeroCcReact가 기울기·물러남·시간에 곱한다.
var flinch_k := 1.0
## 마지막 반응의 꼴 (HeroBlow.Style): 적장의 쓸기·찌르기·내려찍기·충격파는 그 쪽으로 (12-23). 그 밖은 예전 움찔.
var style := 0
## 위에서 떨어진 표시(포탄·돌)에 맞는 중 (BossMark가 맞히기 앞뒤로 켜고 끈다).
var from_above := false
## 영웅을 효과 위로 그릴 남은 초 (HurtFeelData.over_fx_time, PlayerSpriteLook이 줄인다).
var over_left := 0.0
var _last_ms := -1000000


## 맞힌 것(src: 적·화살 등)에서 영웅으로 가는 쪽. 없거나 겹쳐 있으면 보는 쪽 반대 (뒤로 젖힘).
static func away_dir(p: Player, src: Object) -> Vector2:
	var n := src as Node2D
	if n != null and is_instance_valid(n):
		var off := p.global_position - n.global_position
		if off.length_squared() > 1.0:
			return off.normalized()
	var f := p.facing if p.facing.length_squared() > 0.01 else Vector2.RIGHT
	return -f.normalized()


## 한 박자를 건다. now_ms = 실제 시각 (GameTime.now_ms). 걸었으면 true (gap 안이면 false).
func fire(p: Player, src: Object, now_ms: int, d: HurtFeelData = null) -> bool:
	if d == null:
		d = HurtFeelData.get_default()
	if now_ms - _last_ms < int(d.gap * 1000.0):
		return false
	_last_ms = now_ms
	dir = away_dir(p, src)
	look_dir = dir
	style = HeroBlow.small_style(src, p.hit_log.last, from_above)
	if style == HeroBlow.Style.SWEEP or style == HeroBlow.Style.THRUST:
		var e := src as Enemy
		look_dir = HeroBlow.dir_for(e.attack.data, p.global_position - e.global_position, e.attack.aim_dir, HeroKnockData.get_default())
	var poise: HurtPoiseData = p.hero.hurt_poise if p.hero else null  # 안 밀림 (광개토 G안 12-13)
	flinch_k = poise.flinch_mult if poise else 1.0
	count += 1
	var by := src as Node2D if is_instance_valid(src) else null
	over_left = d.over_fx_time if style != HeroBlow.Style.PLAIN and by != null and by.global_position.y <= p.global_position.y else 0.0
	var tree := p.get_tree() if p.is_inside_tree() else null
	if d.stop > 0.0 and tree and SkillCaster.hit_stop_on_for(tree, p):  # 멈춤 끈 쪽(시뮬·도우미)은 안 멈춤
		GameTime.stop_world(tree, d.stop, d.stop_scale, 0.0, false, 0.0, &"hero_hurt")
	var push := d.push_px * (poise.push_mult if poise else 1.0)
	if push > 0.0 and not p.cc_guard.pulling() and not p.cc_guard.rooted():  # 끌리거나 밀리거나 묶인 중이면 그대로
		p.apply_recoil(dir * push, d.push_time)
		p._recoil_hurt = true  # 뒤따라 걸리는 제어·내닫기가 버린다 (PlayerMove.step·compute_velocity)
	return true
