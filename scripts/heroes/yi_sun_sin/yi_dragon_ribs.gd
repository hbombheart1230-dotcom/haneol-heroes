class_name YiDragonRibs
extends Object
## 해룡참 많이 (30, 사용자 12-25 "마릿수를 늘리던지" · "29 기준, 스킬 형태는 크게 바꾸지 마"): 29의 뒤따르는 용 자리에서, 한 장에 한 마리씩 더.
## 같은 용·같은 휘감기·같은 붓결이고, 큰 용 안쪽에 작고 옅게 살짝 벌려 따라붙어 마릿수가 보인다. 세기는 둘째부터 절반 (beat_ratio), 멈칫은 첫 칼만.
## 복사한 티가 안 나게 마리마다 시작 시각·휘어짐·굵기·기울기가 조금씩 다르다 (정해진 값, 판마다 같음).

## 마리마다: 안쪽 자리 (닿는 끝 대비), 뒤따르는 시각(초), 물결 배율, 부채 기울기(도), 굵기 (beat_look에 더 곱함).
const PLACE: Array[float] = [0.82, 0.64, 0.48, 0.36, 0.56]
const GRAND_PLACE: Array[float] = [0.9, 0.74, 0.58, 0.44, 0.66]
const LATE: Array[float] = [0.04, 0.09, 0.13, 0.17, 0.2]
const WAVE: Array[float] = [0.7, 1.25, 0.6, 1.1, 0.9]
const LEAN: Array[float] = [-5.0, 5.0, -8.0, 7.0, -3.0]
const THIN: Array[float] = [0.8, 0.68, 0.75, 0.7, 0.66]


## 더해진 용 s.beats - 1마리. 반환: 그 수 (시험).
static func play(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> int:
	var n := maxi(s.beats - 1, 0)
	for i in n:
		var k := mini(i, PLACE.size() - 1)
		s.rib_hit(ctx, center, dir, LATE[k] + 0.03)
		TickDelay.after(ctx.player, LATE[k], func() -> void:
			if is_instance_valid(ctx.player) and ctx.player.is_inside_tree():
				_one(s, ctx, center, dir, i, k))
	return n


## 완성 모습을 켜는가: 완성 모습을 허락한 기술이고 두 줄(넓게·많이)이 다 찼을 때만. 0장·성장 중은 29·31 그대로.
## 모습 값(vfx_level)에 담긴 두 줄 장 수를 읽는다 (성장 복사본에도 실려 있다, SkillRows.level_for 와 같은 셈).
static func grand_look(s: HaeryongSkill) -> bool:
	if s == null or not s.grand or not SkillRows.packed(s.vfx_level):
		return false
	var n := SkillRows.full()
	return SkillRows.wide_of(s.vfx_level) >= n and SkillRows.many_of(s.vfx_level) >= n


static func _one(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2, i: int, k: int) -> void:
	var look := s.beat_look_of(i + 1)
	var fx := InkDragonFx.spawn(ctx, YiFinisherFrame.get_default().clean_dragon, center, dir.rotated(deg_to_rad(LEAN[k])),
		(s.fan_reach() + s.ring_edge_px) * PLACE[k], s.fan_deg() * 0.94, s.vfx_level)
	if fx == null:
		return
	YiSwingStroke.brush_node(fx)
	fx.side = InkDragonFx.sweep_side(dir, deg_to_rad(s.fan_deg()) * 0.5)  # 큰 용과 같은 쪽으로
	fx.wave_k = WAVE[k]
	fx.size_k *= look * THIN[k]
	fx.modulate.a = lerpf(0.45, 1.0, look)
	if grand_look(s):  # 완성: 넓게 벌려 나란히 휘감고 꼬리가 천천히 마른다 (마주 휘감으면 완전한 원이 되어 안 씀)
		fx.reach = (s.fan_reach() + s.ring_edge_px) * GRAND_PLACE[k]
		fx.swell_to = 1.2
		fx.swell_in = 0.12
		fx.linger = 0.16
