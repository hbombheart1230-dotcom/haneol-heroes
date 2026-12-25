class_name SummonCritter
extends Node2D
## 내 편 소환물 (사임당 풀벌레): 가까운 적에게 날아가 닿으면 hit_interval초마다 피해. bites번 물면 사라진다 (lifetime은 물 적이 없을 때의 안전 상한).
## 그림 속 생물처럼 먹선으로 그린다 (나비·방아깨비).

enum Kind { BUTTERFLY, GRASSHOPPER }

var ctx: SkillContext
var kind: Kind = Kind.BUTTERFLY
var owner_node: Node2D
var lifetime: float = 8.0
var speed: float = 380.0
var damage: int = 8
var hit_interval: float = 0.5
var bites: int = 0  ## 무는 횟수 상한 (0 = 없음, 시간으로만)
## 멈칫하게 하는 물기 (CritterSkill.flinch): 0 = 모두, 1 = 첫·마지막만, 2 = 잡몹 모두·정예 이상 마지막만.
var flinch: int = 0
var on_second: Callable  # 두 번째 입에 한 번 (물린 적): 화접도가 옆 적으로 번진다 (CritterSkill.spill)
var seek_radius: float = 520.0
var touch_radius: float = 34.0
var color: Color = Color(0.85, 0.4, 0.55)
## 그려 넣은 벌레 그림 (B안 부품 그림, 위에서 본 모습·머리 = 위). 있으면 꽃잎 모양 대신 이 그림이 붓으로 그려지듯 나타나 날갯짓(가로 눌림)·뜀(세로 눌림)을 한다. 크기(px).
var art: Texture2D
var art_size: float = 64.0
var perch := 0.0  ## 그림만: 혼자 앉으면 제 자리(각 _wobble)로 이만큼(px) 비켜 앉고, 여럿이면 둘레를 돈다 (CritterOrbit: _seat, 붓 호 arc). _sit = 지금 비킨 만큼
var arc := 0.0
var little := false  ## 많이 패의 작은 나비 (CritterSkill._littles): 늘어난 입을 문다. 둘레 적부터 (shy), 마릿수 상한·쌓임·무력화 몫에 안 든다
var shy := false  ## 켜면 우두머리급은 다른 적이 없을 때만 고른다 (작은 나비, 털려 흩어진 벌레)
var scattered := false  ## 우두머리가 털어 내 졸병에게 흩어진 벌레 (shaken)
var pile_bites := 0  ## 모인 힘으로 세는 입 (0이면 bites): 많이 패의 입은 작은 나비가 물지만 큰 나비 세기에는 그대로 든다
var _sit := Vector2.ZERO
var _seat := Vector3.ZERO
var spread: bool = false  ## 켜면 같은 주인의 다른 풀벌레가 노리지 않는 적부터 고른다 (CritterSkill.spread_targets)
var one: bool = false  ## 켜면 같은 주인의 벌레가 모두 한 적만 문다 (CritterSkill.one_target)
var roam: bool = false  ## 켜면 센 적에 몰리지 않고 남는 옆 적을 문다 (화접도에서 갈라진 나비)
var spilled: bool = false  ## 화접도에서 갈라진 나비: 털려도 무력화 게이지를 안 깎고 (BossShake), 대장을 무는 한 입은 줄이지 않는다
var target: Enemy  ## 지금 노리는 적 (다른 풀벌레가 피해 가는 기준)
## 적 → 그 적을 맡은 풀벌레 (퍼짐 켠 풀벌레끼리 나눠 갖는 표, 한 번 만들어 계속 씀: 틱마다 무리를 훑지 않는다).
static var _claims: Dictionary = {}
## 우두머리·중간 우두머리를 물 때 피해 배율 (CritterSkill.boss_bite_scale).
var boss_scale: float = 1.0
var bite_scale: float = 1.0  ## 모든 물기 피해 배율 (CritterSkill.bite_scale, 남는 소수는 다음 물기로 넘김 — 우두머리급이면 boss_scale과 곱한다)
## 우두머리급의 한 방이 지울 수 있는 풀벌레 수 (CritterSkill.boss_swat_max, 0 = 맞아도 안 사라짐). CritterSwat이 읽는다.
var swat_max: int = 0
## 우두머리급이 공격할 때마다 몸 둘레에서 털어 낼 수 (CritterSkill.boss_shake_max)와 몸 반경 밖 여유(px).
var shake_max: int = 0
var shake_margin: float = 40.0
var shake_every: float = 0.0  ## 공격과 상관없이 우두머리급이 몸을 터는 간격(초, 0 = 끔, CritterSkill.boss_shake_every). CritterSwat.tick이 읽는다
var swat_vfx: SkillVfxData  ## 털리거나 맞아 사라질 때 먹물 튀김 (CritterSkill.swat_vfx, 없으면 그냥 사라짐)
## 마지막 한 입에 톡 터지는 피해·반경 (CritterSkill.pop_ratio, 0 = 안 터짐). 터질 때 먹물 튀김은 swat_vfx를 쓴다.
var pop_dmg: int = 0
var pop_radius: float = 60.0
var bite_radius: float = 0.0  ## 0보다 크면 물 때 문 적 둘레 이 반경 안 다른 적도 같은 한 입 (CritterSkill.bite_radius)
## 지나간 자리 느림 (꼬리 점을 찍을 때 그 자리 반경 안 적), 우두머리급은 물 때 멈칫 대신 느림 (CritterSkill).
var trail_slow_radius: float = 0.0
var trail_slow: float = 0.85
var trail_slow_time: float = 0.4
## 꼬리 점 사이가 이 거리(px)보다 짧으면 머무는 중으로 보고 느림을 걸지 않는다.
var trail_fly_min: float = 8.0
var boss_bite_slow: float = 1.0
var boss_bite_slow_time: float = 0.5
## 숏폼 '풀벌레 A' (사용자 2026-12-05): 날 때 뒤로 옅은 먹 꼬리 (점 trail_points개, trail_gap초마다), 물 때마다 먹 꽃 (bite_vfx).
var trail_points: int = 0
var trail_gap: float = 0.05
var trail_width: float = 14.0
var trail_color: Color = Color(0.12, 0.09, 0.14, 0.45)
var bite_vfx: SkillVfxData
## 0보다 크면 이 시간(초) 동안 그림이 위에서 아래로 붓질하듯 그려져 나온다 (풀벌레 A '그려지며 태어남').
var reveal_time: float = 0.0
## 칠하는 동안만 있는 그림 노드 (화가 차례, 재질이 노드마다라 다 그려지면 지운다 — 그 뒤로는 묶여 그려진다).
var _paint: Node2D
var _trail := PackedVector2Array()
var _trail_t: float = 0.0
## 배율을 곱하고 남은 소수 (다음 물기에 넘김): 5 × 0.5 = 2.5를 반올림하면 늘 3(×0.6)이라, 2·3을 번갈아 평균이 정확히 배율이 되게.
var _scale_carry: float = 0.0
var _carry_id: int = 0  ## 남은 소수가 쌓인 적 (instance id): 다른 적을 물면 0부터 — 한 적에게 준 피해의 평균이 정확히 배율 (Codex 2026-12-01)
var _trash_carry: float = 0.0  ## 잡몹·물결 정예에게 남은 소수 (대상과 상관없이 이어 감)
var hits: int = 0
var _age: float = 0.0
var _cd: float = 0.0
var _wobble: float = 0.0

func age() -> float:
	return _age

var boss_soft: bool = false  ## 켜면 우두머리급은 어떤 물기에도 멈칫하지 않는다 (마지막 큰 물기 포함, 4타가 연타마다 나와 우두머리를 묶지 않게)

## 이번 물기가 피해만 주는지 (적이 멈칫하지 않음, flinch).
func soft_bite(t: Enemy) -> bool:
	if boss_soft and CritterSwat.is_boss_tier(t):
		return true
	if flinch == 0 or is_last_bite():
		return false
	if flinch == 1:
		return hits > 0
	return t.reaction != null and t.reaction.tier != HitReaction.Tier.TRASH


## 이 적을 물 때 피해: 우두머리(is_boss)나 중간 우두머리(boss_feel이 있는 정예 — 스포너가 박자·연출을 붙이는 쪽)면 boss_scale배
## (남은 소수는 다음 물기로 넘겨 평균이 정확히 배율, 최소 1). 물결 안 정예(boss_feel 없음)·잡몹은 그대로 (사용자 2026-12-01).
## 모든 적에게 bite_scale배를 먼저 곱한다 (사용자 2026-12-02 시험판 11 "풀벌레 딜 확 내려" → ×0.5).
func bite_damage(t: Enemy) -> int:
	var boss := t != null and t.data != null and (t.data.is_boss or t.data.boss_feel != null)
	var scale := bite_scale * (boss_scale if boss and boss_scale < 1.0 else 1.0)
	if scale >= 1.0 or t == null or (spilled and t.data != null and t.data.is_boss and not BossBreak.broken(t)):  # 줄이면 갑옷에 0이 된다
		return damage
	if boss:  # 우두머리급: 그 적에게 준 피해의 평균이 정확히 배율 (Codex 2026-12-01) — 다른 적이면 0부터
		var id := t.get_instance_id()
		if id != _carry_id:
			_carry_id = id
			_scale_carry = 0.0
		_scale_carry += damage * scale
		var nb := floori(_scale_carry + 0.0001)
		_scale_carry -= nb
		return maxi(1, nb)
	_trash_carry += damage * scale  # 잡몹·물결 정예: 대상이 바뀌어도 이어 간다 (매번 바꿔 물면 내림만 되어 ×0.4가 되던 것, 독립 검토 8cd7cd3f)
	var nt := floori(_trash_carry + 0.0001)
	_trash_carry -= nt
	return maxi(1, nt)


## 이번 물기가 마지막인지 (횟수를 다 쓰거나, 안전 상한 전 마지막 간격)
func is_last_bite() -> bool:
	return (bites > 0 and hits + 1 >= bites) or _age + bite_gap(target) > lifetime


## 다음 물기까지 (초): 모으는 센 적은 같은 세기로 천천히 문다 (CritterPileData.focus_bite_k) — 모두 문 피해는 같고 오래 붙어 쌓인다.
func bite_gap(t: Enemy) -> float:
	return hit_interval / maxf(CritterPile.bite_k(t, owner_node), 0.05)


func _ready() -> void:
	_wobble = FightRng.f() * TAU
	if reveal_time > 0.0 and art and StrokeReveal.critter_rank() > 0.0:  # 화가 차례 (사임당 12-16): 먹 윤곽 → 색, 위에서 아래로
		_paint = Node2D.new()
		_paint.material = StrokeReveal.critter_material()
		_paint.draw.connect(_draw_paint.bind(_paint))  # 지우는 틀에도 한 번 더 그릴 수 있어 노드를 묶어 둔다
		add_child(_paint)


func _tick_paint() -> void:
	if not is_instance_valid(_paint):
		return
	if _age >= reveal_time:
		_paint.queue_free()
		_paint = null
		return
	(_paint.material as ShaderMaterial).set_shader_parameter("reveal", StrokeReveal.progress(_age, reveal_time))
	_paint.queue_redraw()


func _draw_paint(node: Node2D) -> void:
	if not is_instance_valid(node) or art == null:
		return
	var a := clampf((lifetime - _age) / 0.5, 0.0, 1.0)
	var flap := sin(_age * 22.0)
	var sq := Vector2(0.55 + 0.45 * absf(flap), 1.0) if kind == Kind.BUTTERFLY else Vector2(1.0, 0.85 + 0.15 * absf(flap))
	var h := art_size * art.get_height() / maxf(art.get_width(), 1.0)
	node.draw_set_transform(_sit, 0.0, sq)
	node.draw_texture_rect(art, Rect2(-art_size * 0.5, -h * 0.5, art_size, h), false, Color(1, 1, 1, a))
	node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 다음 목표 (가장 가까운 산 적). 없으면 null.
func pick_target() -> Enemy:
	if ctx == null:
		return null
	var best: Enemy = null
	var best_d := seek_radius
	var any: Enemy = null  # 남는 적이 없을 때: 그냥 가장 가까운 적
	var any_d := seek_radius
	var top_tier: Enemy = null  # shy: 다른 적이 하나도 없을 때만
	for en in ctx.enemies_in_radius(global_position, seek_radius):
		if en.health.is_alive():
			var d := en.global_position.distance_to(global_position)
			if shy and CritterSwat.is_boss_tier(en):
				top_tier = en
				continue
			if d < any_d:
				any_d = d
				any = en
			if d < best_d and not (spread and _taken_by_other(en)):
				best_d = d
				best = en
	var pick := best if best else (any if any else top_tier)
	var rule := CritterPile.rule(owner_node)
	if rule != null and rule.focus and not roam:  # 모으기: 대장 > 중장 > 정예가 보이면 그 적 하나에 몰림 (졸병뿐이면 예전 그대로 — 흩어진 떼에서 세지지 않게)
		var top := 0
		var focus_pick: Enemy = null
		for en in ctx.enemies_in_radius(global_position, seek_radius):
			var rk := CritterPile.rank(en)
			if en.health.is_alive() and rk >= 1 and (rk > top or (rk == top and en.global_position.distance_to(global_position) < focus_pick.global_position.distance_to(global_position))):
				top = rk
				focus_pick = en
		if focus_pick != null:
			pick = focus_pick
	if one:
		pick = CritterPile.one_target(owner_node, pick)
	if spread and pick != target:
		_release_claim()
		if pick and not _taken_by_other(pick):
			_claims[pick] = self
	target = pick
	return target


## 같은 주인의 다른 (살아 있는) 풀벌레가 이 적을 맡았는지.
func _taken_by_other(en: Enemy) -> bool:
	var c: Variant = _claims.get(en)
	if c == null or not is_instance_valid(c) or c == self:
		return false
	var o := c as SummonCritter
	return o.owner_node == owner_node and not o.is_queued_for_deletion() and o.target == en


func _release_claim() -> void:
	if is_instance_valid(target) and _claims.get(target) == self:
		_claims.erase(target)


## 우두머리급에게 맞거나 털려 사라짐 (CritterSwat): 먹물 튀김 하나 남기고 바로 지운다
## (ctx.impact는 기술 속성 사건(불 붙이기 등)까지 내므로 쓰지 않는다).
func swatted() -> void:
	if is_queued_for_deletion():
		return
	if swat_vfx:
		Feedback.vfx_burst(swat_vfx, global_position)
	queue_free()


## 우두머리급이 몸에서 떨쳐 냄 (BossShake, CritterSwat 털기). 모으기가 켜져 센 적에 몰렸던 벌레는 죽지 않고 흩어져 남은 입을 둘레 졸병에게 쓴다
## (31: 몰린 벌레가 한 입 만에 다 죽어, 벌레 패를 모을수록 약해지던 것). 대장 곁 졸병을 물다 또 털려도 입이 남은 동안은 다시 흩어진다. 옆에 졸병이 없으면 예전처럼 사라진다.
func shaken(from: Enemy) -> void:
	var piled := scattered or (is_instance_valid(target) and CritterSwat.is_boss_tier(target))  # 물던 적이 이 틱에 풀렸을 수 있다 (풀린 적을 형 있는 인자로 넘기지 않게)
	if piled and not little and not one and hits < bites and is_instance_valid(owner_node) and CritterPile.rule(owner_node) != null:
		var first := not scattered
		scattered = true
		shy = true
		roam = true
		var to := pick_target()
		if to and not CritterSwat.is_boss_tier(to):
			if swat_vfx and first:  # 먹 튐은 처음 떨쳐질 때만
				Feedback.vfx_burst(swat_vfx, global_position)
			global_position = from.global_position + from.global_position.direction_to(to.global_position) * (from.body_radius * from.size_mult + shake_margin + 10.0)
			_trail.clear()
			_cd = 0.0
			return
	swatted()


func _exit_tree() -> void:
	_release_claim()
	for k in _claims.keys().filter(func(x: Variant) -> bool: return not is_instance_valid(x)):  # 풀린 적 열쇠 (적이 먼저 지워짐)
		_claims.erase(k)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick_paint()
	_cd = maxf(_cd - delta, 0.0)
	var t := target if little and is_instance_valid(target) and target.health.is_alive() else pick_target()  # 작은 나비는 문 적이 쓰러질 때만 다시 고른다 (수가 많아 값싸게)
	if t and owner_node:
		CritterPile.open_on_stagger(owner_node, t)  # 쌓인 센 적이 휘청이면 매화 창
		CritterPile.note_stack(owner_node)  # 쌓임 수 소식 (문턱 표식)
	var goal := t.global_position if t else (owner_node.global_position + Vector2(0, -60) if owner_node else global_position)
	var to := goal - global_position
	var wob := Vector2.from_angle(_age * 9.0 + _wobble) * 40.0
	global_position += ((to.normalized() * speed) + wob) * delta if to.length() > 6.0 else wob * delta
	if t and ctx and t.global_position.distance_to(global_position) <= touch_radius + t.body_radius + 12.0:
		HeroCues.note_attach(t, ctx.skill)  # 붙어 있는 풀벌레 (물기 사이도, 대마도 녹슨 낭인)
	if t and _cd <= 0.0 and t.global_position.distance_to(global_position) <= touch_radius + t.body_radius:
		t.soft_hit = soft_bite(t)
		var bit := ctx.tick_hit(t, bite_damage(t), is_last_bite())
		t.soft_hit = false
		if bit:  # 사라지기 전 마지막 물기는 크게
			hits += 1
			if on_second.is_valid() and (hits == 2 or CritterSwat.is_boss_tier(t)):  # 대장급은 둘째 입 전에 털어 낸다 (BossShake 0.25초): 첫 입에
				on_second.call(t)
				on_second = Callable()
			if boss_bite_slow < 1.0 and boss_soft and CritterSwat.is_boss_tier(t):
				var by_was := BossBreak.by
				BossBreak.by = MetaRef.valid(ctx.player) as Player  # 무력화 몫은 벌레 주인의 배율로 (부른 사임당)
				t.slow(boss_bite_slow, boss_bite_slow_time)  # 우두머리급: 멈칫 대신 느림
				BossBreak.by = by_was
			_bite_area(t)
			if pop_dmg > 0 and bites > 0 and hits >= bites:
				_pop(t)
			ctx.impact(t.global_position)  # 문 자리에 매화 꽃잎
			if bite_vfx:
				Feedback.vfx_burst(bite_vfx, t.global_position, t.global_position - global_position, 0)  # 작은 먹 꽃
		_cd = bite_gap(t)
	if perch > 0.0:
		var near := to.length() <= touch_radius + 40.0
		_seat = CritterOrbit.seat(self) if near else Vector3.ZERO
		_sit = _sit.lerp(to + CritterOrbit.offset(_seat) if _seat.x > 0.0 else Vector2.from_angle(_wobble) * (perch if near else 0.0), minf(delta * 8.0, 1.0))
	_trail_step(delta)
	if _age >= lifetime or (bites > 0 and hits >= bites):
		queue_free()
	queue_redraw()


## 마지막 한 입에 톡 터짐: 문 적 둘레 pop_radius 안 살아 있는 적 모두(대장 포함)에게 pop_dmg, 먹물 한 번 튐. 반환: 맞힌 수 (시험).
func _pop(t: Enemy) -> int:
	var n := 0
	for en in ctx.enemies_in_radius(t.global_position, pop_radius):
		if en.health.is_alive() and ctx.hit(en, pop_dmg, false):
			n += 1
	if swat_vfx:
		Feedback.vfx_burst(swat_vfx, t.global_position, Vector2.ZERO, 0, pop_radius)
	return n


## 지나간 자리 느림: 이 자리 반경 안 살아 있는 적을 잠깐 느리게 (피해 없음). 반환: 느리게 한 수 (시험).
func _trail_slow_at(at: Vector2) -> int:
	if trail_slow_radius <= 0.0 or trail_slow >= 1.0 or ctx == null:
		return 0
	var n := 0
	for en in ctx.enemies_in_radius(at, trail_slow_radius):
		if en.health.is_alive() and not CritterSwat.is_boss_tier(en):  # 우두머리급은 물 때 느림만 (꼬리로 늘 느려지지 않게)
			en.slow(trail_slow, trail_slow_time)
			n += 1
	return n


## 범위로 물기: 문 적 둘레 bite_radius 안 다른 살아 있는 적(우두머리급 빼고)에게 같은 한 입 (가벼운 물기, 마지막 크게는 문 적만). 반환: 더 문 수 (시험).
func _bite_area(t: Enemy) -> int:
	if bite_radius <= 0.0 or ctx == null or not is_instance_valid(t):
		return 0
	var n := 0
	for en in ctx.enemies_in_radius(t.global_position, bite_radius):
		if en == t or not en.health.is_alive() or CritterSwat.is_boss_tier(en):
			continue  # 우두머리급은 범위 물기에서 뺀다: 옆 잡몹을 문 풀벌레가 털기를 피해 우두머리를 같이 물던 것 (검토, 사용자 '보스에 너무 강함')
		en.soft_hit = soft_bite(en)
		if ctx.tick_hit(en, bite_damage(en), false):
			n += 1
		en.soft_hit = false
	return n


## 먹 꼬리 점 (전역 좌표, 오래된 것부터). 그림만.
func _trail_step(delta: float) -> void:
	if trail_points <= 0:
		return
	_trail_t += delta
	if _trail_t >= trail_gap:
		_trail_t = 0.0
		_trail.append(global_position)
		if _trail.size() < 2 or _trail[_trail.size() - 2].distance_to(global_position) >= trail_fly_min:
			_trail_slow_at(global_position)  # 날아갈 때만 (물고 머무는 동안은 끔: 같은 적이 계속 느려지던 것, 검토 12-06)
		while _trail.size() > trail_points:
			_trail.remove_at(0)


## 붓으로 그려지듯 등장: 부위 j가 그려진 정도 (몸통 → 날개·다리 차례). 순수 계산.
static func part_progress(age: float, j: int, step: float = 0.09, stroke: float = 0.14) -> float:
	return clampf((age - step * j) / maxf(stroke, 0.01), 0.0, 1.0)


## 지금 날갯짓·뜀의 눌림 (그림 배율).
func pose() -> Vector2:
	var flap := absf(sin(_age * 22.0))
	return Vector2(0.55 + 0.45 * flap, 1.0) if kind == Kind.BUTTERFLY else Vector2(1.0, 0.85 + 0.15 * flap)


func _draw() -> void:
	var a := clampf((lifetime - _age) / 0.5, 0.0, 1.0)
	var flap := sin(_age * 22.0)
	var blot := Feedback.feel_data().splat_art
	if _trail.size() >= 2 and _seat.x <= 0.0:  # 먹 꼬리 (붓 그림 마디, 꼬리 쪽이 옅다). 둘레를 돌 때는 없음 (적 한가운데서 나비까지 줄이 그어진다)
		var pts := PackedVector2Array()
		for q in _trail:
			pts.append(to_local(q))
		pts.append(_sit)
		InkPaint.path(self, InkPaint.STREAK, pts, trail_width, Color(trail_color, trail_color.a * a))
	CritterOrbit.ribbon(self, _seat, arc, a)
	if blot and _age < 0.45:  # 화폭에서 붓이 찍히는 먹 자국
		var bk := _age / 0.45
		var bs := 90.0 * (0.6 + 0.6 * bk)
		draw_texture_rect(blot, Rect2(-Vector2.ONE * bs * 0.5, Vector2.ONE * bs), false, Color(0.08, 0.07, 0.06, 0.6 * (1.0 - bk)))
	if art:
		var pa := part_progress(_age, 0, 0.0, 0.3)
		var sq := pose()
		var h := art_size * art.get_height() / maxf(art.get_width(), 1.0)
		if reveal_time > 0.0 and _age < reveal_time:  # 위에서 아래로 그려지는 중: 그려진 만큼만 + 붓 끝 먹 획
			var k := clampf(_age / reveal_time, 0.0, 1.0)
			var src := Rect2(0.0, 0.0, art.get_width(), art.get_height() * k)
			draw_set_transform(_sit, 0.0, sq)
			if is_instance_valid(_paint):  # 칠함 노드가 그림을 (먹 윤곽 → 색): 여기는 붓 끝 획만
				k = StrokeReveal.progress(_age, reveal_time)
			else:
				draw_texture_rect_region(art, Rect2(-art_size * 0.5, -h * 0.5, art_size, h * k), src, Color(1, 1, 1, a))
			var stroke := Feedback.feel_data().stroke_art
			if stroke:
				draw_texture_rect(stroke, Rect2(-art_size * 0.6, -h * 0.5 + h * k - 6.0, art_size * 1.2, 12.0), false, Color(0.1, 0.08, 0.12, 0.7))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_set_transform(_sit, 0.0, sq * lerpf(0.4, 1.0, pa))
			draw_texture_rect(art, Rect2(-art_size * 0.5, -h * 0.5, art_size, h), false, Color(1, 1, 1, a * pa))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		CritterShape.draw(self, a, flap)
