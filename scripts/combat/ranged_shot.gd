class_name RangedShot
extends RefCounted
## 원거리 평타의 탄 (AutoAttack에서 나눔): 손을 떠나는 순간 다시 겨누기, 연타 번호대로 여러 발·큰 글자, 탄 만들기.
## 상태(손에 든 탄·글자 순서)는 AutoAttack에 그대로.


## 원거리 연타 번호대로 탄 여러 개(퍼짐)·큰 글자 (세종: 하나 → 둘 → 큰 하나).
static func spawn_step(a: AutoAttack, from: Vector2, dir: Vector2, d: BasicAttackData) -> void:
	var n := maxi(roundi(ComboSteps.at(d.ranged_step_count, a._release_step, 1.0)), 1)
	var k := ComboSteps.at(d.ranged_step_scale, a._release_step, 1.0)
	var dd := d
	if not is_equal_approx(k, 1.0):
		dd = d.duplicate()
		dd.glyph_px = roundi(d.glyph_px * k)
		dd.proj_size = d.proj_size * k
		dd.ranged_damage = roundi(d.ranged_damage * k)
	for i in n:
		var off := (i - (n - 1) * 0.5) * deg_to_rad(d.ranged_step_spread)
		spawn(a, from, dir.rotated(off), dd)


## 손을 떠나는 순간: 가장 가까운 적으로 다시 겨눈다. 그사이 적이 다 사라졌으면 자동 평타는 던지지 않는다 (손 탭은 앞으로).
static func release(a: AutoAttack, enemy_list: Array) -> void:
	var d := a._release_data
	a._release_data = null
	if d == null or a._release_src != a.data:  # 영웅·데이터가 바뀌었으면 손에 든 탄은 버린다
		return
	var from := a.player.global_position
	var ref := RangedAim.ref_dir(a.player)
	var view := AimView.rect(a.player, d.aim_on_screen_margin)  # 화면 안만 (세종 12-16, -1 = 끔)
	var kept := AimKeep.mode(d) == AimKeep.Mode.FULL  # 붙잡은 적 그대로, 던지는 사이 죽었으면 새로
	var nearest: Node2D = a.keep.choose(a, enemy_list, d.manual_aim_far if a.shot_manual else 0.0) if kept \
		else RangedAim.pick(enemy_list, from, d.ranged_range, ref, d.aim_back_penalty, true, view)  # 막 죽은 적 빼고 (Codex 88d3160)
	a.keep.commit(a.player, d, nearest)
	a.keep.fired()
	if not kept and nearest == null and a.shot_manual and d.manual_aim_far > d.ranged_range:
		nearest = RangedAim.pick(enemy_list, from, d.manual_aim_far, ref, 0.0, true, view)  # 손 탭은 먼 적까지 (던질 때 겨눈 manual_aim_far와 같게 — 시험판 6: 던지고 탄 0발)
	if nearest == null:
		if a.shot_manual:  # 손 탭은 겨눌 적이 없어도 나간다: 걷는 쪽, 서 있으면 보는 쪽 (사용자 12-23 — 던지는 동작만 하고 글자가 안 나갔다)
			var ahead := ref.normalized() if ref.length_squared() > 0.0001 else a._release_dir
			a.shot_manual = false  # 겨눈 적이 없는 한 발: 연타 글씨는 안 띄운다
			a.aimless = true  # 반동도 없음: 걷는 쪽으로 쏘니 반동이 걸음을 거꾸로 밀었다 (12-23 재기)
			spawn_step(a, from, ahead, d)
			a.aimless = false
		return
	var to := nearest.global_position - from
	var dir := to.normalized() if to.length_squared() > 1.0 else a._release_dir
	var hand := from + a.release_point(dir, d)
	var aim := nearest.global_position - hand  # 손에서 적으로 (바로 앞 적 위로 날아가지 않게), 나가는 자리는 그대로 손
	var to_aim := aim.normalized() if aim.length_squared() > 1.0 else dir
	RangedAim.on_throw(a.player, to_aim, d)  # 다시 겨눈 쪽으로 몸도
	spawn_step(a, hand - a.release_point(to_aim, d), to_aim, d)
	RangedAim.backstep(a.player, to, d)  # 가까운 적이면 한 걸음 물러서며 (throw_backstep, 0 = 끔) — 쏜 반동(RangedFeel) 뒤에: 반동은 덮어쓰기라


static func spawn(a: AutoAttack, from: Vector2, dir: Vector2, d: BasicAttackData) -> void:
	if a.projectile_scene == null:
		return
	var p := a.projectile_scene.instantiate() as Projectile
	p.direction = dir
	p.basic = true
	p.by = a.player
	p.damage = d.ranged_damage
	p.speed = d.ranged_speed
	p.lifetime = d.ranged_lifetime
	p.to_edge = d.ranged_to_edge
	p.knockback = d.ranged_knockback
	p.splash_radius = d.ranged_splash_radius
	p.splash_damage = maxi(roundi(d.ranged_damage * d.ranged_splash_mult), 1) if d.ranged_splash_radius > 0.0 else 0
	p.splash_vfx = d.ranged_splash_vfx
	p.splash_fork = d
	p.art = d.proj_art
	p.art_size = d.proj_size
	p.glyph_px = d.glyph_px
	p.trail_color = d.proj_trail_color
	p.trail_len = d.proj_trail_len
	if d.ranged_glyphs != "":
		p.glyph = d.ranged_glyphs[a._glyph_i % d.ranged_glyphs.length()]
		a._glyph_i += 1
	p.global_position = from + a.release_point(dir, d)  # 손·무기 끝에서
	var parent := a.projectile_parent if a.projectile_parent else a.player.get_parent()
	TickDelay.hold(p, parent)
	parent.add_child(p)
	a.projectile_fired.emit(p)
	if a.aimless and AimKeep.mode(d) == AimKeep.Mode.FULL:
		fade_out(p)


## 보이는 적 없이 앞으로 던진 글자: 화면 끝까지 가지 않고 날다가 먹으로 흐려진다 (땅에 부딪히는 그림·먹 튐 없음, 사용자 12-23 "땅 치는 거").
## 쏜 뒤에 부른다 (RangedFeel이 빠르기·수명을 고친 다음).
static func fade_out(p: Projectile) -> void:
	var k := AimKeepData.get_default()
	p.to_edge = false
	p.harm_time = p.lifetime * k.air_fade_from
	p.fade_ink = k.air_ink
	p.set_meta(RangedFeel.QUIET, true)
