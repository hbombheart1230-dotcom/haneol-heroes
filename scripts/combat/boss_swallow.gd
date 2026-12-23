class_name BossSwallow
extends RefCounted
## 디버프 SWALLOW 삼킴 (오이당 12-23): 입으로 빨려 들어가 뱃속에 있는 동안 손을 못 쓰지만 다치지도 않는다. 화면을 두드릴수록 빨리 뱉고,
## 넓은 쪽으로 뱉어 날아간 뒤에도 잠깐 안 다친다. 대장은 뱉은 뒤 제 회복만큼 빈틈.

const BODY := &"boss_swallow_body"  # 우두머리 meta: [삼킨 때, 마지막 두드린 때] (몸 그림이 부풀고 들썩임)

var d: BossDebuffData
var until := 0.0
var least_at := 0.0
var in_at := 0.0
var _seen := 0
var _opens := true  # 이어지는 수가 없어 뱉은 뒤 빈틈을 보인다 (건 공격으로 정함 — 뱉을 땐 공격이 이미 다음 것으로 바뀌어 있다)


func start(e: Enemy, data: BossDebuffData, p: Player, secs: float) -> void:
	d = data
	var now := EnemyAttack.now_sec()
	in_at = now + d.gulp
	until = now + secs
	least_at = now + minf(d.least, secs)
	PlayerDash.cut(p)  # 내닫거나 날아가던 중이면 여기서 끝: 뱉은 뒤에 이어 달리거나 이어 날지 않게 (검토 12-23)
	p.halt()
	p.cc_guard.free_root()
	_seen = p.hinder.struggles
	_opens = e.attack == null or e.attack.data.follow_up == null
	e.set_meta(BODY, [in_at, -INF])
	p.hinder.lock((e.global_position - p.global_position) / maxf(d.gulp, 0.02), d.lock_keep)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossSwallowView
	if v:
		v.gulp(p, d.gulp)


## 뱃속에 완전히 들어갔나.
func inside() -> bool:
	return EnemyAttack.now_sec() >= in_at


func tick(e: Enemy, p: Player) -> bool:
	var now := EnemyAttack.now_sec()
	p.hinder.lock(Vector2.ZERO if inside() else (e.global_position - p.global_position) / maxf(in_at - now, 0.02), d.lock_keep)
	if p.hinder.struggles != _seen:  # 두드림: 들썩이며 빨리 뱉음
		until = maxf(until - d.tap_cut * (p.hinder.struggles - _seen), least_at)
		_seen = p.hinder.struggles
		BossDebuff.hold_boss(e, until - now)
		e.set_meta(BODY, [in_at, now])
		var v := MetaRef.live(e, BossDebuff.VIEW) as BossSwallowView
		if v:
			v.kick()
	return now >= until


## 뱉는다 (쓰러지거나 비틀거려도 언제나 이 길 — 영웅이 갇힌 채 남지 않게).
func clear(e: Enemy, p: Player) -> void:
	var to := Vector2.DOWN
	e.remove_meta(BODY)
	if e.attack and _opens:
		e.attack.hold(d.open_after)
	if p:
		p.hinder.unlock()
		p.grant_invulnerability(d.spit_time + d.spit_safe)
		if not p.is_dead():
			to = spit_dir(e, p, d.spit_px)
			p.hinder.throw(to, d.spit_px, d.spit_time, d.spit_slide.x, d.spit_slide.y, Vector2(d.spit_tilt, d.spit_time), d.spit_lift)
			if d.spit_patch and e.difficulty_mode >= d.spit_patch_from and e.get_parent():
				GroundPatch.lay(e.get_parent(), d.spit_patch, p.global_position + to * (d.spit_px + d.spit_patch.radius * 0.8), p, e)  # 떨어진 데가 장판 끝에 걸치게
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossSwallowView
	if v:
		v.spit(to)


## 뱉을 쪽: 화면 아래(대장 앞)에서 가까우면서 가장 넓은 데.
static func spit_dir(e: Enemy, p: Player, px: float) -> Vector2:
	var s := PilsalPushPlan.space_of(e, p)
	s.boss_r = 0.0  # 대장 몸에서 나온다
	s.boss = Vector2.INF
	return PilsalPushPlan.best_dir(p.global_position, Vector2.DOWN, px, s)["dir"]


## 몸 그림 (EnemySprite.pose): [기울기, 배율] — 삼키면 불룩해지고, 두드릴 때마다 들썩인다.
static func body(e: Enemy) -> Vector2:
	var m: Array = e.get_meta(BODY)
	var now := EnemyAttack.now_sec()
	var swell := 0.13 * smoothstep(0.0, 0.16, now - float(m[0]))
	var kick := now - float(m[1])
	var shake := exp(-kick * 9.0) if kick >= 0.0 and kick < 1.0 else 0.0
	var tilt := 0.09 * shake * sin(kick * 38.0) if shake > 0.0 else 0.0  # 아직 안 두드렸으면 kick이 무한대 (sin이 NaN이 되어 몸이 사라졌다)
	return Vector2(tilt + 0.02 * sin(now * 19.0), 1.0 + swell + 0.09 * shake)
