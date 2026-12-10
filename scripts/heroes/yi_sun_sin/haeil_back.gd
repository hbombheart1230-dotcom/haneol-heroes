class_name HaeilBack
extends RefCounted
## 해일검기 가득 '앞뒤 쓸기' (사용자 "앞의 적만 맞고 뒤는 안 맞음", 12-08 '추천대로' = 앞뒤 BOTH): 다 모아 놓으면 앞 큰 해일에 더해
## - 되밀림(BACKWASH): back_delay초 뒤 앞 back_from_px 자리에서 같은 물결이 영웅 쪽으로 되밀려와 영웅 뒤까지 쓸고 지나간다.
## - 앞뒤(BOTH): 놓는 순간 영웅 뒤로도 같은 물결 한 줄기.
## 물결 하나하나는 앞 물결과 같은 크기·긁기·피해 (× back_hit_ratio). 1·2칸은 그대로 앞으로만. 그림·판정은 HaeilSkill 그대로.

enum Mode { NONE, BACKWASH, BOTH }


static func after_front(s: HaeilSkill, ctx: SkillContext, dir: Vector2, c: float) -> void:
	if s.full_back == Mode.NONE or ctx.player == null or s.charge_scaling == null or not s.charge_scaling.is_full(c):
		return
	if s.full_back == Mode.BOTH:
		_spawn(s, ctx, -dir, c, ctx.player.global_position)
		return
	var p := ctx.player
	TickDelay.after(p, s.back_delay, func() -> void:
		if is_instance_valid(p) and p.is_inside_tree() and not p.is_dead():
			_spawn(s, ctx, -dir, c, p.global_position + dir * s.back_from_px))


static func _spawn(s: HaeilSkill, ctx: SkillContext, dir: Vector2, c: float, at: Vector2) -> void:
	var p := s.wave_for(ctx, dir, c)
	if p == null:
		return
	p.global_position = at
	if s.full_back != Mode.BOTH:  # 되밀림은 앞에서 되돌아오는 물이라 칼선이 없다: 칼선에서 솟기 끔 (검토 12-08, 나온 자리도 옮겨져 줄이 어긋남)
		p.emerge_px = 0.0
		p.emerge_delay = 0.0
	if not is_equal_approx(s.back_hit_ratio, 1.0):
		p.damage = maxi(roundi(p.damage * s.back_hit_ratio), 1)
	s.rake_for(ctx, p, c)
