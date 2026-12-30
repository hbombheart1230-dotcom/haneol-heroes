class_name CritterSkill
extends SkillDef
## 사임당 · 풀벌레 부르기(가칭): 초충도 속 나비·방아깨비를 불러 알아서 적을 공격. 한 마리가 bites번 물면 사라진다.
## 사용자 2026-11-26 "사임당 풀벌레 너프해야되는데 초가 아니라 타격 횟수로": 끝을 시간이 아니라 무는 횟수로.

const GROUP := &"hero_critters"
const LITTLES := 1      ## 많이 한 장 = 작은 나비 하나 더 (벌레 수와 상관없이). 31: 둘씩 겹쳐 서른이 되던 것을 줄임 (29처럼 크고 적은 나비)
const LITTLE_SIZE := 0.9  ## 많이의 작은 나비 (완성에서는 29처럼 모두 큰 나비)
const LITTLE_REACH := 1.9 ## 작은 나비가 옆 적까지 무는 넓이 (bite_radius 배율, REACH 안에서)
const ART_MAX := 90.0     ## 완성 전 벌레 패의 그림은 이 크기(px)를 넘지 않는다 (몸보다 커지지 않게)
const FULL_SIZE := 121.0  ## 완성의 풀벌레 그림 크기 (px, 29의 완성에서 잰 값)
const AGAIN := 0.45       ## 대장뿐일 때 떨쳐진 뒤 갈라진 나비들이 다시 날아드는 사이 (초)
const REACH := 80.0       ## 완성의 한 입이 옆 적까지 무는 넓이의 끝 (px, 메인 12-26: 나비가 없는 곳의 졸병이 튀지 않게)

@export var count: int = 2
## 한 마리가 무는 횟수 (다 물면 사라진다, 마지막 물기는 크게). 0이면 횟수 상한 없음 (시간으로만).
@export var bites: int = 6
## 안전용 긴 상한(초): 물 적이 없어 떠도는 풀벌레가 영원히 남지 않게. 끝은 보통 bites가 정한다.
@export var lifetime: float = 8.0
## 물 때 적이 멈칫하는 물기 (멈춤·움찔·예고 끊김). 사용자 2026-11-26 "짧게 멈추는거도 걸리고".
## 0 = 모든 물기, 1 = 마리마다 첫 물기와 마지막 큰 물기만 (사이는 피해만), 2 = 잡몹은 모든 물기·정예 이상은 마지막 큰 물기만.
## 사용자 결정 2026-11-26 "나로하자" → 2 (다 갖춘 판에서 우두머리가 풀벌레 때문에 서 있던 37% → 5%, 잡몹을 무는 맛은 그대로).
@export_range(0, 2) var flinch: int = 0
@export var damage: int = 8
@export var hit_interval: float = 0.5
@export var speed: float = 380.0
## 그려 넣은 나비·방아깨비 그림 (B안, 비면 꽃잎 모양으로 그림)과 크기(px).
@export var butterfly_art: Texture2D
@export var grasshopper_art: Texture2D
@export var critter_size: float = 64.0
@export_group("큰 변형 · 화접도")
## 소환 수에 더해지는 나비 수 (큰 변형).
@export var extra_butterflies: int = 0
## 큰 변형 화접도 (메인 12-24, "셋 더"는 넓게 3장과 똑같아 보여 바꿈): 벌레가 두 번째 입 (대장급은 첫 입)을 무는 순간 그 적에게서 나비 이만큼이 갈라져
## 옆 적에게 날아가 spill_bites번 문다. 갈라진 나비는 또 갈라지지 않는다.
@export var spill: int = 0
@export var spill_bites: int = 3
@export var full_spill_bites: int = 5  ## 완성 (finished)에서만: 갈라진 나비가 열다섯에서 둘로 준 몫 (31)
## 완성에서 한 화면에 보이는 풀벌레 (31, 메인 12-26 '29처럼 크고 적은 나비, 일고여덟'): 부를 때마다 큰 벌레와 작은 나비를 더해 이만큼으로 맞추고,
## 갈라지는 나비는 부름마다 첫 번 (spill)만 이 위로 나온다 (그 순간이 가장 많다: 열).
@export var shown_max: int = 8
@export var seat_max: int = 5  ## 완성에서 대장·중장 하나에 함께 앉는 수
## 줄인 나비의 몫 (완성만). 떼: 졸병을 한 입 물고 이 거리(px) 안 옆 졸병으로 옮겨 앉아 한 입 더 (SummonCritter.hop).
@export var full_hop: float = 170.0
@export var full_hops: int = 2  ## 한 입마다 옮겨 앉아 더 무는 수
## 옮겨 앉을 데가 없는 적에게는 한 입이 이만큼 크다 (고치기 전 완성과 같게): 정예 / 대장·중장 (boss_bite_scale 위에. 털기·12% 상한은 그대로).
@export var full_again: int = 1  ## 대장뿐일 때 떨쳐진 뒤 다시 날아드는 횟수 (함께 앉는 수는 늘 seat_max까지)
@export var full_slam_k: float = 1.35  ## 매화로 터지는 큰 나비가 대장·중장에게 (모인 벌레가 준 몫, 체력 상한은 그대로)
@export var full_heavy_k: float = 1.4  ## 중장병 (갑옷 졸병)
@export var full_side_k: float = 4.0  ## 큰 벌레가 중장병에 묶인 동안, 졸병을 맡는 작은 나비·갈라진 나비의 한 입이 졸병에게 (29만큼, 32)
@export var full_elite_k: float = 2.85
@export var full_boss_k: float = 1.0  ## 대장에게는 물기를 안 키운다 (사용자: 떼에는 세도 되고 대장에는 반값·털기 그대로, 세기는 큰 나비 터뜨리기로만)
## 0보다 크면 큰 변형으로 더해진 나비는 이만큼만 문다 (무는 횟수 패 보너스를 받지 않음). 사용자 2026-11-30:
## 화접도까지 다 모은 판 한도 약 90 — 나비가 많이 날아오는 맛은 두고 오래 물어뜯는 몫만 던다. 0이면 bites와 같게.
@export var extra_bites: int = 0
## 켜면 풀벌레가 서로 다른 적을 고른다 (남는 적이 없으면 가장 가까운 적). 사용자 2026-11-30 (시험판 6 "풀벌레 너무 셈"):
## 우두머리 하나에 다 몰리지 않게, 떼를 물어뜯는 맛은 그대로.
@export var spread_targets: bool = false
## 0보다 크면 부른 벌레가 모두 한 적만 문다 (패 v4 변형 한 놈 물기, 쓰러지면 다음 적). spread_targets보다 앞선다.
@export var one_target: int = 0
## 변형 (32, CritterForms): 번지는 나비 · 한 놈 물기의 나비 한 입 = 벌레 한 입의 이만큼 배 (0 = 끔). 켜지면 완성의 갈라지는 나비(spill)는 안 나온다.
@export var flutter_ratio: float = 0.0
@export var prey_ratio: float = 0.0
## 한 놈 물기의 나비 한 입이 대장급에게 주는 몫 (boss_bite_scale 위에. 한 입은 반올림해 1 아래로 안 내려간다)과, 물결 하나가 대장급에 닿으면 매화를 위해 한 번 남기는 힘 (입 수, CritterPile.keep).
@export var prey_to_boss: float = 0.3
@export var prey_hold: float = 3.0
@export var flutter_troop_k: float = 2.6  ## 번지는 나비: 앉는 벌레가 셋뿐인 몫만큼 졸병을 무는 한 입이 크다 (대장에게서 떨쳐진 벌레는 빼고)
@export var flutter_hold: float = 2.0  ## 번지는 나비: 대장급이 곁에 있으면 한 부름에 이만큼의 입이 매화에 남는다 (물지는 않는다)
@export var prey_hold_elite: float = 1.4  ## 정예·중장병을 문 한 입이 매화에 남기는 힘
## 늘 있는 능력 모아 터뜨리기 값 (CritterPile, 비면 없음).
@export var pile: CritterPileData
## 패가 없을 때의 마릿수·입 수 (데이터의 처음 값): 이보다 는 만큼이 벌레 패 장 수 (worm_cards).
@export var count_base: int = 2
@export var bites_base: int = 4
## 한 입 더 패(critter_long)를 고른 장 수 (패가 올린다, 12-25: 한 장이 두 입을 주지만 장 수 셈에서는 한 장).
@export var long_cards: int = 0
@export var long_bites: int = 2
## 그림만: 벌레 패가 있으면 한 적에 앉은 벌레들이 이만큼(px) 흩어져 앉아 보인다 (한 점에 겹쳐 덩어리로 보이던 것). 0장은 그대로.
@export var perch_px: float = 36.0
## 우두머리·중간 우두머리를 물 때 피해 배율 (1 = 그대로). 사용자 2026-12-01 "풀벌레 아직도 우두머리한테 강력" → 나 안 0.5:
## 붙는 마리는 그대로라 마릿수·턱 패가 우두머리에게도 같은 비율로 듬 (한 적 상한 안은 패를 무의미하게 해서 버림). 물결 정예·잡몹은 그대로.
@export var boss_bite_scale: float = 1.0
## 모든 물기 피해 배율 (1 = 그대로). 사용자 2026-12-02 시험판 11 "풀벌레 딜 확 내려" → 0.5.
## 기본 피해(damage)가 정수라 ×0.5를 데이터 값으로는 못 맞춰 (5 → 2.5) 남는 소수를 다음 물기로 넘기는 배율로 둔다.
## 패(마릿수·턱·간격)와 '먹 먹은 풀벌레'(×1.4)는 모두 이 위에 곱해지니 같은 비율로 내려간다.
@export var bite_scale: float = 1.0
## 우두머리·중간 우두머리의 한 방(휘두름·충격파·돌진·장판)이 그 범위의 풀벌레를 이만큼까지 지운다 (0 = 끔).
## 사용자 2026-12-01 시험판 9 "대장이 나비를 죽여 줘 — 한 방에 두세 개씩" (CritterSwat).
@export var boss_swat_max: int = 0
## 우두머리급이 공격할 때마다 (사격 포함) 몸 둘레(몸 반경 + boss_shake_margin px)의 풀벌레를 이만큼 털어 낸다 (0 = 끔, 한 방 몫과 따로).
## 사용자 2026-12-01 '가': 몸에 붙어 무는 풀벌레는 영웅을 겨눈 범위에 잘 안 들어서.
@export var boss_shake_max: int = 0
@export var boss_shake_margin: float = 40.0
## 공격과 상관없이 몸 털기 간격(초, 0 = 끔): 우두머리급 몸 둘레에 풀벌레가 있으면 이 간격마다 boss_shake_max마리를 털어 낸다.
## 사용자 2026-12-01 "우두머리가 풀벌레를 못 털어 낸다": 공격 끝에만 털면 3~4초에 한 번이라 (풀벌레는 초당 1마리 넘게 나옴) 늘 덮여 보였다
## (탐침: 털린 몫 2~27%). 기절·멈춤 중엔 안 턴다.
@export var boss_shake_every: float = 0.0
## 맞거나 털려 사라질 때 먹물 튀김 (사용자 2026-12-01 '나', 없으면 그냥 사라짐).
@export var swat_vfx: SkillVfxData
## 마지막 한 입에 톡 터지는 몫 (패 '오래 사는 벌레', 장마다 pop_ratio 더함): 피해 = damage × pop_ratio, 둘레 pop_radius px의 적 모두(대장 포함). 0 = 안 터짐.
@export var pop_ratio: float = 0.0
@export var pop_radius: float = 60.0
@export_group("한꺼번에 남는 수")
## 0보다 크면 이 영웅의 풀벌레가 한꺼번에 이만큼까지만 남는다 (새로 부르면 가장 오래된 것부터 사라진다).
## 사용자 2026-11-30: '한 마리 더' 패를 고를 때마다 이 상한도 같이 늘린다 (패 효과가 상한에 막히지 않게, data/upgrades).
## 사용자 9e19cfb "사임당 나비 너무 세. 사기야": 수명(8초)보다 자주 불러 겹겹이 쌓였다 (성장하면 한 번에 7마리 × 쌓임).
@export var max_alive: int = 0
## 수명 상한: 다음 부르기(4타 마무리 간격 = cooldown × combo_finisher_cd_ratio)보다 이만큼(초) 먼저 사라진다.
## 사용자 결정 2026-11-26 (패 점검 #229): 긴 숨·빠른 붓 패로 수명이 간격을 넘어 다시 겹겹이 쌓이던 것을 막는다.
## 빠른 붓으로 간격이 줄면 상한도 같이 준다. 상한에 닿아 헛된 패는 후보에서 빠진다 (UpgradeEffect.useful).
## 무는 횟수로 끝나게 바꾸며 (2026-11-26) 기본은 끔: 켜면 안전 상한도 다음 마무리 간격 − lifetime_margin까지.
@export var cap_lifetime: bool = false
@export_group("범위로 물기 (사용자 2026-12-06 안 가, 영역 축)")
## 0보다 크면 물 때마다 문 적 둘레 이 반경(px, 성장 단계 크기 배율을 받음) 안 다른 적도 같은 한 입 (피해 숫자 그대로).
@export var bite_radius: float = 0.0
## 켜면 우두머리·중간 우두머리는 어떤 물기에도 멈칫하지 않는다 (사용자 2026-12-06 "보스에 너무 강해서 — 몰아 패고 경직시키고").
@export var boss_soft: bool = false
## 단계로 크는 판정 (사용자 2026-12-06 ①): 무는 거리(px, 몸까지), 지나간 자리 느림 (반경·배율·시간, 반경 0이면 끔),
## 우두머리급은 멈칫 대신 물 때마다 느림 (배율·시간, 1이면 끔). 피해 숫자 그대로.
@export var touch_radius: float = 34.0
@export var trail_slow_radius: float = 0.0
@export var trail_slow: float = 0.85
@export var trail_slow_time: float = 0.4
## 꼬리 점 사이가 이 거리(px)보다 짧으면 머무는 중 (느림 안 걸음).
@export var trail_fly_min: float = 8.0
@export var boss_bite_slow: float = 1.0
@export var boss_bite_slow_time: float = 0.5
@export_group("숏폼 연출 (사용자 2026-12-05 풀벌레 A+C, 그림만)")
## A: 위에서 아래로 그려지며 나옴(초), 날 때 먹 꼬리 (점 수·굵기·색), 물 때마다 먹 꽃.
@export var reveal_time: float = 0.0
@export var trail_points: int = 0
@export var trail_width: float = 14.0
@export var trail_color: Color = Color(0.12, 0.09, 0.14, 0.45)
@export var bite_vfx: SkillVfxData
## C: 부르는 순간 나비 그림 swarm_extra마리가 원을 그리며 퍼졌다가 swarm_time초에 꽃잎으로 흩어짐 (판정 없음).
## 4타가 자주 나와도 한꺼번에 swarm_max_alive무리까지만.
@export var swarm_extra: int = 0
@export var swarm_time: float = 0.5
@export var swarm_radius: float = 140.0
@export var swarm_petal_vfx: SkillVfxData
@export var swarm_max_alive: int = 1
@export var lifetime_margin: float = 0.3
@export var lifetime_floor: float = 1.0


## 다음 부르기까지 (4타 마무리 간격, 단추로만 쓰면 쿨타임) 빼기 여유.
func lifetime_cap(kit: SkillKit) -> float:
	var gap := cooldown
	if kit and kit.tap_combo and not kit.combo_finisher_free:
		gap *= kit.combo_finisher_cd_ratio
	return maxf(gap - lifetime_margin, lifetime_floor)


func effective(prop: StringName, v: Variant, kit: SkillKit) -> Variant:
	if prop == &"lifetime" and cap_lifetime:
		return minf(float(v), lifetime_cap(kit))
	return v


func capped_props() -> Array[StringName]:
	return [&"lifetime"] if cap_lifetime else []


## 고른 벌레 패 장 수 (한 마리 더 · 한 입 더는 하나씩, 한 놈 물기는 둘로 친다). 모으기가 켜지는 문턱 (CritterPile.rule).
func worm_cards() -> int:
	return maxi(count - count_base, 0) + maxi(bites - bites_base - long_cards * long_bites, 0) + long_cards + (2 if prey_ratio > 0.0 else 0)


## 완성 (화접도)이고 벌레 패도 있나: 크고 적은 나비 셈 (31)은 여기서만. 0장과 많이는 그대로.
func finished() -> bool:
	return (spill > 0 or CritterForms.on(self)) and worm_cards() > 0


## 둘레에 대장·중장뿐인가 (졸병·정예가 없다).
func _only_bosses(ctx: SkillContext) -> bool:
	var near := ctx.enemies_in_radius(ctx.player.global_position, 520.0).filter(func(e: Enemy) -> bool: return e.health.is_alive())
	return not near.is_empty() and near.all(func(e: Enemy) -> bool: return CritterSwat.is_boss_tier(e))


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var kit: SkillKit = ctx.player.hero.kit if ctx.player and ctx.player.hero else null
	var life := float(effective(&"lifetime", lifetime, kit))
	var n := count + extra_butterflies
	var before := n + long_cards * LITTLES  # 변형이 없었으면 보였을 나비
	if max_alive > 0:
		n = mini(n, max_alive)
		before = n + long_cards * LITTLES
		if finished():
			n = mini(n, seat_max - 1 if _only_bosses(ctx) else shown_max)  # 대장뿐이면 한 자리는 갈라질 나비 몫
			_trim(ctx, 0 if flutter_ratio > 0.0 else shown_max - n - long_cards * LITTLES)
		else:
			_trim(ctx, max_alive - n)
	var share := 1.0
	if flutter_ratio > 0.0:  # 번지는 나비: 앉는 벌레는 셋뿐이고 입은 그만큼 나눠 갖는다 (꿰는 줄이 보이게)
		share = maxf(float(n) / CritterForms.THREADS, 1.0)
		n = mini(n, CritterForms.THREADS)
	var once := [true]  # 이번 부름의 첫 갈라짐은 자리가 차 있어도 나온다
	var on_two := CritterForms.start(self, ctx)
	var crew: Array[SummonCritter] = []
	for i in n:
		var kind := SummonCritter.Kind.GRASSHOPPER if i % 2 == 1 and i < count else SummonCritter.Kind.BUTTERFLY
		var c := make_critter(ctx, kind, grasshopper_art if kind == SummonCritter.Kind.GRASSHOPPER else butterfly_art, life,
			extra_bites if extra_bites > 0 and i >= count else roundi((bites - long_cards * long_bites) * share))
		if i < count:
			c.pile_bites = roundi(bites * share)
		if flutter_ratio > 0.0:
			c.troop_k = flutter_troop_k
			c.troops_first = true
		c.add_to_group(GROUP)
		if CritterForms.on(self):
			c.on_second = on_two
			crew.append(c)
		elif spill > 0:
			c.on_second = _spill.bind(ctx, life, once)
		ctx.add_to_world(c, ctx.player.global_position + Vector2.from_angle(TAU * i / n) * 40.0)
	if CritterForms.on(self):  # 변형의 작은 나비는 물결과 줄로 오고 (CritterForms), 앉은 나비가 줄어 보이지 않게 짝나비가 붙는다
		n += CritterMate.call_in(self, ctx, crew, before)
	else:
		n += _littles(ctx, mini(count, n), life)
	if ctx.fx:
		ctx.fx.add_ring(ctx.player.global_position, 70.0, 0.4, fx_color)
	CritterSwarm.spawn(ctx.player.get_parent(), ctx.player.global_position, butterfly_art, swarm_count(n), swarm_time,
		swarm_radius, critter_size * 0.85, swarm_petal_vfx, swarm_max_alive)
	return SkillRun.instant(0)


## 부르는 순간의 그림 나비 수 (무는 벌레 real마리와 함께): 0장이나 고른 장 수만큼 보이던 것보다 적어 보이지 않게만 채운다 (12-28, 첫 장을 고르면 여섯이 셋, 번지는 나비를 고르면 여덟이 셋으로 줄었다).
## 진짜 벌레가 늘면 그만큼 빠지니 겹쳐 보이지 않는다. 한 놈 물기는 부르자마자 제 나비 물결이 온다.
func swarm_count(real: int) -> int:
	return 0 if prey_ratio > 0.0 or swarm_extra <= 0 else maxi(maxi(count_base + swarm_extra, count + long_cards * LITTLES) - real, 0)


## 많이 패: 늘어난 입 (벌레마다 장 × long_bites)을 큰 벌레 대신 작은 나비들이 고르게 나눠 문다. 입의 합은 그대로고, 보이는 나비 = 무는 나비.
## 큰 벌레 하나가 길게 물면 다음 부름에 밀려나거나 털려 셋째 장부터 헛패였다 (31). 반환: 나온 작은 나비 수.
func _littles(ctx: SkillContext, worms: int, life: float) -> int:
	var many := long_cards * LITTLES
	if many <= 0:
		return 0
	_trim(ctx, 0, true)  # 한 번 부른 몫까지만 (겹쳐 쌓이지 않게)
	var sum := many * long_bites * worms / LITTLES
	if finished():
		many = 0 if _only_bosses(ctx) else clampi(shown_max - worms, 0, many)
	for i in many:  # 자리가 모자라 (어려움·지옥: 큰 벌레 여섯) 나비가 덜 나오면 졸병을 무는 한 입이 그만큼 크다: 다음 부름에 밀려나 남는 입은 헛것이라 (32)
		var c := make_critter(ctx, SummonCritter.Kind.BUTTERFLY, butterfly_art, life, maxi(roundi(float(sum) / many), 1))
		c.little = true
		c.troop_k = maxf(float(long_cards * LITTLES) / many, 1.0)
		c.bite_radius = maxf(c.bite_radius, minf(bite_radius * LITTLE_REACH, REACH))
		c.roam = true
		c.shy = true
		c.art_size *= 1.0 if finished() else LITTLE_SIZE
		c.trail_points = 0
		c.reveal_time = 0.0
		c.add_to_group(GROUP)
		ctx.add_to_world(c, ctx.player.global_position + Vector2.from_angle(TAU * (i + 0.5) / many) * 60.0)
	return many


## 화접도: 물린 적 from에게서 나비 spill마리가 옆 적으로 (남는 수 상한 안에서). 옆이 비면 같은 적을 문다. 반환: 갈라진 수 (시험).
func _spill(from: Enemy, ctx: SkillContext, life: float, once: Array = [false]) -> int:
	if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return 0
	var room := spill
	if max_alive > 0:
		if finished() and _only_bosses(ctx):  # 대장뿐: 떨쳐진 자리에 다섯까지 다시 날아든다 (함께 앉는 수는 늘 다섯까지)
			if once[0]:
				once[0] = false
				var ref: WeakRef = weakref(from)
				for k in full_again:
					TickDelay.after(ctx.player.get_parent(), AGAIN * (k + 1), func() -> void:
						var to := ref.get_ref() as Enemy
						if to and to.health.is_alive() and is_instance_valid(ctx.player) and ctx.player.is_inside_tree():
							_split(to, ctx, life, seat_max - k - _alive_of(ctx.player), true))
			return 0
		room = mini(spill, shown_max - _alive_of(ctx.player) if finished() else max_alive - ctx.player.get_tree().get_nodes_in_group(GROUP).filter(func(n: Node) -> bool: return _counts(n, ctx.player)).size())
	if once[0] and finished():
		once[0] = false
		room = mini(spill, shown_max + 2 - _alive_of(ctx.player))  # 어느 순간에도 열까지
	return _split(from, ctx, life, room, false)


## 이 영웅의 풀벌레 모두 (작은 나비까지).
func _alive_of(player: Node) -> int:
	return player.get_tree().get_nodes_in_group(GROUP).filter(func(n: Node) -> bool: return _counts(n, player) or _counts(n, player, true)).size()


## from에게서 나비 room마리를 날린다. back = 모두 from에게 되돌아 앉는다 (둘레 바깥에서 날아든다). 반환: 날린 수.
func _split(from: Enemy, ctx: SkillContext, life: float, room: int, back: bool) -> int:
	var hops: Array = []
	for i in room:
		var c := make_critter(ctx, SummonCritter.Kind.BUTTERFLY, butterfly_art, life, full_spill_bites if finished() else spill_bites)
		c.spilled = true
		c.back = back
		c.roam = not back and (i > 0 or not CritterSwat.is_boss_tier(from))  # 번지는 것이 보이게 옆 적으로 흩어진다. 대장급에게서 갈라진 첫 나비만 그 대장을 다시 문다
		c.add_to_group(GROUP)
		ctx.add_to_world(c, from.global_position + Vector2.from_angle(PI * (0.25 + 0.5 * i)) * -36.0)
		var to := c.pick_target()
		if back:
			c.pile_bites = bites  # 모인 힘은 큰 벌레만큼 (매화를 내면 큰 나비로)
			c.global_position = from.global_position + Vector2.from_angle(TAU * (i + 0.5) / room) * (from.body_radius * from.size_mult + boss_shake_margin + 60.0)
			continue
		if to:
			if to != from and CritterSwat.is_boss_tier(from):  # 대장 몸의 털기 범위 밖에서 날아오른다 (안에서 태어나면 가다가 털린다)
				c.global_position = from.global_position + from.global_position.direction_to(to.global_position) * (from.body_radius * from.size_mult + boss_shake_margin + 10.0)
			hops.append([from.global_position, to])
	PetalHop.show_hops(ctx, hops)  # 물린 적에게서 옆 적으로 꽃잎 줄기: 번지는 것이 보이게
	if room > 0 and swarm_petal_vfx:
		Feedback.vfx_burst(swarm_petal_vfx, from.global_position)  # 갈라지는 자리에 꽃잎 (물 때 그림 그대로)
	return maxi(room, 0)


## 풀벌레 하나 (설정만, 무대에 붙이지 않음). 매화 벌레 갈래 간판 '꽃벌'도 부른다 (PlumBlossomSkill.bees).
func make_critter(ctx: SkillContext, kind: SummonCritter.Kind, p_art: Texture2D, life: float, p_bites: int) -> SummonCritter:
	var c := SummonCritter.new()
	c.ctx = ctx
	c.owner_node = ctx.player
	c.kind = kind
	c.lifetime = life
	c.bites = p_bites
	c.flinch = flinch
	c.spread = spread_targets and one_target <= 0
	c.one = one_target > 0
	c.boss_scale = boss_bite_scale
	c.bite_scale = bite_scale
	c.swat_max = boss_swat_max
	c.shake_max = boss_shake_max
	c.shake_margin = boss_shake_margin
	c.shake_every = boss_shake_every
	c.swat_vfx = swat_vfx
	c.pop_dmg = roundi(damage * pop_ratio)
	c.pop_radius = pop_radius
	c.damage = damage
	c.hit_interval = hit_interval
	c.speed = speed
	c.color = fx_color
	c.art = p_art
	c.art_size = minf(critter_size, ART_MAX) if worm_cards() > 0 else critter_size
	c.vary = worm_cards() > 0
	c.perch = perch_px if worm_cards() > 0 else 0.0
	c.bite_radius = bite_radius
	if finished():
		c.bite_radius = REACH
		c.art_size = maxf(critter_size, FULL_SIZE)
		c.hop = full_hop
		c.hops = full_hops
		c.seat_max = seat_max
		c.elite_k = full_elite_k
		c.heavy_k = full_heavy_k
		c.side_k = full_side_k
		c.boss_k = full_boss_k
	c.touch_radius = touch_radius
	c.trail_slow_radius = trail_slow_radius
	c.trail_slow = trail_slow
	c.trail_slow_time = trail_slow_time
	c.trail_fly_min = trail_fly_min
	c.boss_bite_slow = boss_bite_slow
	c.boss_bite_slow_time = boss_bite_slow_time
	c.boss_soft = boss_soft
	c.reveal_time = reveal_time
	c.trail_points = trail_points
	c.trail_width = trail_width
	c.trail_color = trail_color
	c.bite_vfx = bite_vfx
	return c


## 마릿수 상한에 드는 이 영웅의 풀벌레인지 (작은 나비는 저희끼리 따로 센다).
static func _counts(n: Node, player: Node, little: bool = false) -> bool:
	var c := n as SummonCritter
	return c != null and c.owner_node == player and c.little == little and not c.is_queued_for_deletion()


## 남아 있는 이 영웅의 풀벌레를 keep마리만 남기고 오래된 것부터 지운다.
func _trim(ctx: SkillContext, keep: int, little: bool = false) -> void:
	if ctx.player == null or not ctx.player.is_inside_tree():
		return
	var mine: Array = ctx.player.get_tree().get_nodes_in_group(GROUP).filter(func(n: Node) -> bool:
		return _counts(n, ctx.player, little))
	mine.sort_custom(func(a: SummonCritter, b: SummonCritter) -> bool: return a.age() > b.age())
	for i in maxi(mine.size() - maxi(keep, 0), 0):
		(mine[i] as SummonCritter).queue_free()
