class_name SummonCritter
extends Node2D
## 내 편 소환물 (사임당 풀벌레): 가까운 적에게 날아가 닿으면 hit_interval초마다 피해. bites번 물면 사라진다 (lifetime은 물 적이 없을 때의 안전 상한).
## 그림 속 생물처럼 먹선으로 그린다 (나비).

enum Kind { BUTTERFLY }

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
var perch := 0.0  ## 그림만: 혼자 앉으면 제 자리(각 _wobble)로 이만큼(px) 비켜 앉고, 여럿이면 둘레를 돈다 (CritterOrbit: _seat). _sit = 지금 비킨 만큼
var vary := false  ## 그림만: 벌레 패가 있으면 마리마다 크기·날갯짓이 조금씩 다르고 영웅 몸을 비킨다 (CritterLook)
var hop := 0.0  ## 0보다 크면 졸병을 한 입 문 뒤 이 거리(px) 안 옆 졸병으로 옮겨 앉아 바로 한 입 더 (입 수에 안 든다): 완성의 크고 적은 나비 (31)
var hops := 1  ## 한 입마다 옮겨 앉는 수
var _hopping := false
var _hopped := 0
var back := false  ## 떨쳐진 뒤 대장에게 되돌아온 나비: 갈라진 나비와 달리 한 입이 boss_scale을 받는다
var seat_max := 0  ## 0보다 크면 대장급 하나에 같은 주인의 풀벌레가 이만큼까지만 앉는다
var heavy_k := 1.0  ## 중장병 (갑옷)
var side_k := 1.0  ## 중장병이 둘레에 있는 동안 졸병을 맡는 나비 (roam)가 졸병을 무는 배율. troop_k와는 큰 쪽만
var _side := 1.0
var troop_k := 1.0  ## 졸병 (자리가 모자라 못 나온 나비의 몫, CritterSkill). 대장에게서 떨쳐지면 1
var elite_k := 1.0  ## 정예 / 대장급을 무는 한 입의 배율 (완성: 줄인 나비의 몫)
var boss_k := 1.0
var little := false  ## 많이 패의 작은 나비 (CritterSkill._littles): 늘어난 입을 문다. 둘레 적부터 (shy), 마릿수 상한·쌓임·무력화 몫에 안 든다
var shy := false  ## 켜면 우두머리급은 다른 적이 없을 때만 고른다 (작은 나비, 털려 흩어진 벌레)
var troops_first := false  ## 켜면 둘레에 졸병이 있는 동안 졸병만 고르고, 없을 때만 모으기 규칙대로 센 적에게 간다 (번지는 나비: 쓸어버리기)
var scattered := false  ## 우두머리가 털어 내 졸병에게 흩어진 벌레 (shaken)
var pile_bites := 0  ## 모인 힘으로 세는 입 (0이면 bites): 많이 패의 입은 작은 나비가 물지만 큰 나비 세기에는 그대로 든다
var mates: Array[SummonCritter] = []  ## 그림만: 이 벌레의 입을 나눠 무는 짝나비들과 지금까지의 차례 (CritterMate)
var turns := 0
var _sit := Vector2.ZERO
var _push := Vector2.ZERO  ## 그림만: 영웅 몸을 비킨 만큼 (CritterLook.step)
var _seat := Vector3.ZERO
var spread: bool = false  ## 켜면 같은 주인의 다른 풀벌레가 노리지 않는 적부터 고른다 (CritterSkill.spread_targets)
var one: bool = false  ## 켜면 같은 주인의 벌레가 모두 한 적만 문다 (CritterSkill.one_target)
var roam: bool = false  ## 켜면 센 적에 몰리지 않고 남는 옆 적을 문다 (화접도에서 갈라진 나비)
var spilled: bool = false  ## 화접도에서 갈라진 나비: 털려도 무력화 게이지를 안 깎고 (BossShake), 대장을 무는 한 입은 줄이지 않는다
var target: Enemy  ## 지금 노리는 적 (다른 풀벌레가 피해 가는 기준)
var boss_scale: float = 1.0  ## 우두머리·중간 우두머리를 물 때 피해 배율 (CritterSkill.boss_bite_scale)
var bite_scale: float = 1.0  ## 모든 물기 피해 배율 (CritterSkill.bite_scale, 남는 소수는 다음 물기로 넘김 — 우두머리급이면 boss_scale과 곱한다)
var swat_max: int = 0  ## 우두머리급의 한 방이 지울 수 있는 풀벌레 수 (CritterSkill.boss_swat_max, 0 = 맞아도 안 사라짐). CritterSwat이 읽는다
## 우두머리급이 공격할 때마다 몸 둘레에서 털어 낼 수 (CritterSkill.boss_shake_max)와 몸 반경 밖 여유(px).
var shake_max: int = 0
var shake_margin: float = 40.0
var shake_every: float = 0.0  ## 공격과 상관없이 우두머리급이 몸을 터는 간격(초, 0 = 끔, CritterSkill.boss_shake_every). CritterSwat.tick이 읽는다
var swat_vfx: SkillVfxData  ## 털리거나 맞아 사라질 때 먹물 튀김 (CritterSkill.swat_vfx, 없으면 그냥 사라짐)
var pop_dmg: int = 0  ## 마지막 한 입에 톡 터지는 피해·반경 (CritterSkill.pop_ratio, 0 = 안 터짐). 터질 때 먹물 튀김은 swat_vfx를 쓴다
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

## 규칙은 셋으로 나눠 둔다: 어디로 가나 CritterAim, 한 입 CritterBite, 대장급 CritterBossRules.
func soft_bite(t: Enemy) -> bool:
	return CritterBite.soft(self, t)


func bite_damage(t: Enemy) -> int:
	return CritterBite.damage(self, t)


func pick_target() -> Enemy:
	return CritterAim.pick(self)


func shaken(from: Enemy) -> void:
	CritterBossRules.shaken(self, from)


## 우두머리급에게 맞거나 털려 사라짐 (CritterSwat): 먹물 튀김 하나 남기고 바로 지운다
## (ctx.impact는 기술 속성 사건(불 붙이기 등)까지 내므로 쓰지 않는다).
func swatted() -> void:
	if is_queued_for_deletion():
		return
	if swat_vfx:
		Feedback.vfx_burst(swat_vfx, global_position)
	CritterMate.throw_off(self)
	queue_free()


## 이번 물기가 마지막인지 (횟수를 다 쓰거나, 안전 상한 전 마지막 간격)
func is_last_bite() -> bool:
	return (bites > 0 and hits + 1 >= bites and not _hopping) or _age + bite_gap(target) > lifetime


## 다음 물기까지 (초): 모으는 센 적은 같은 세기로 천천히 문다 (CritterPileData.focus_bite_k) — 모두 문 피해는 같고 오래 붙어 쌓인다.
func bite_gap(t: Enemy) -> float:
	return hit_interval / maxf(CritterPile.bite_k(t, owner_node), 0.05)


func _exit_tree() -> void:
	CritterAim.release(self)
	CritterAim.sweep()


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
	CritterLook.paint(self, node)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick_paint()
	_cd = maxf(_cd - delta, 0.0)
	var t := target if (little or _hopping) and is_instance_valid(target) and target.health.is_alive() else pick_target()  # 작은 나비는 문 적이 쓰러질 때만 다시 고른다 (수가 많아 값싸게)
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
		CritterBite.bite(self, t)
	if perch > 0.0:
		var near := to.length() <= touch_radius + 40.0
		_seat = CritterOrbit.seat(self) if near else Vector3.ZERO
		_sit = _sit.lerp(to + CritterOrbit.loose(self, _seat) if _seat.x > 0.0 else Vector2.from_angle(_wobble) * (perch if near else 0.0), minf(delta * 8.0, 1.0))
	CritterLook.step(self, delta)
	_trail_step(delta)
	if _age >= lifetime or (bites > 0 and hits >= bites):
		queue_free()
	queue_redraw()


## 먹 꼬리 점 (전역 좌표, 오래된 것부터). 그림만.
func _trail_step(delta: float) -> void:
	if trail_points <= 0:
		return
	_trail_t += delta
	if _trail_t >= trail_gap:
		_trail_t = 0.0
		_trail.append(global_position)
		if _trail.size() < 2 or _trail[_trail.size() - 2].distance_to(global_position) >= trail_fly_min:
			CritterBite.trail_slow_at(self, global_position)  # 날아갈 때만 (물고 머무는 동안은 끔: 같은 적이 계속 느려지던 것, 검토 12-06)
		while _trail.size() > trail_points:
			_trail.remove_at(0)


## 붓으로 그려지듯 등장: 부위 j가 그려진 정도 (몸통 → 날개·다리 차례). 순수 계산.
static func part_progress(age: float, j: int, step: float = 0.09, stroke: float = 0.14) -> float:
	return clampf((age - step * j) / maxf(stroke, 0.01), 0.0, 1.0)


func _draw() -> void:
	CritterLook.draw(self)
