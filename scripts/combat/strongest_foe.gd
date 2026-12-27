class_name StrongestFoe
extends RefCounted
## 가장 센 적 하나 (32 몰아치기 공통 규칙): 대장 > 중장 > 정예 > 중장병(슈퍼아머) > 졸병, 같으면 남은 체력이 많은 쪽. 순수 (시험).
## 졸병뿐이면 가장 빽빽한 자리의 졸병 (둘레 CROWD px 안에 적이 가장 많은 쪽, 같으면 체력). 목책 같은 세움 것과 숨은 적은 안 고른다.

const CROWD := 90.0
const PICK := 340.0  ## 이보다 먼 적은 고르지 않는다 (px). 더 멀리 닿는 기술은 SkillDef.range_end


static func of(foes: Array[Enemy]) -> Enemy:
	var live: Array[Enemy] = []
	var top := 0
	for en in foes:
		if en != null and en.health != null and not en.health.is_dead() and not (en.data and not en.data.auto_target) and not EnemyLeap.is_hidden(en):
			live.append(en)
			top = maxi(top, might(en))
	var best: Enemy = null
	var most := -1
	for en in live:
		if might(en) < top:
			continue
		var near := 0 if top > 0 else crowd(en, live)
		if best == null or near > most or (near == most and en.health.current > best.health.current):
			best = en
			most = near
	return best


## 고르거나 칠 수 있는 적만: center에서 end 안 (기술마다 SkillDef.reach_end(), 보통 340), 화면 안 (카메라가 없는 시험·시뮬은 거리만).
static func fair(foes: Array[Enemy], center: Vector2, end: float = PICK) -> Array[Enemy]:
	var view := _view(foes)  # 한 번만 잰다 (벌레마다 틱마다 부른다)
	return foes.filter(func(en: Enemy) -> bool:
		return en != null and en.global_position.distance_to(center) <= end and (not view.has_area() or touches(en, view)))


## 맞는 순간의 거름: 그림이 닿는 끝(end) 안이면 화면 밖이라도 맞는다 (사용자 12-27). 겨누고 고를 때는 fair.
static func within(foes: Array[Enemy], center: Vector2, end: float = PICK) -> Array[Enemy]:
	return foes.filter(func(en: Enemy) -> bool: return en != null and en.global_position.distance_to(center) <= end)


## 화면에 보이는 적인가 (카메라가 없으면 늘 참): 고를 때도 맞는 순간도 이 규칙 하나 (메인 12-27). 거리는 안 본다.
static func seen(en: Enemy) -> bool:
	return peeks(en)


static func peeks(en: Enemy) -> bool:
	var view := _view([en] as Array[Enemy])
	return not view.has_area() or touches(en, view)


## 몸(발에서 머리까지)이 view에 조금이라도 걸쳤나.
static func touches(en: Enemy, view: Rect2) -> bool:
	var tall := en.data.sprite_offset * EnemySprite.look(en) * 2.0 if en.data else Vector2.ZERO
	return view.intersects(Rect2(en.global_position, Vector2.ZERO).expand(en.global_position + tall).grow(en.body_radius * en.size_mult))


## 화면 안 적만 (곧게 뻗는 기술·칼바람이 칠 수 있는 적).
static func in_sight(foes: Array) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for en in foes:
		if en is Enemy and seen(en as Enemy):
			out.append(en as Enemy)
	return out


static func _view(foes: Array[Enemy]) -> Rect2:
	for en in foes:
		if en != null and en.is_inside_tree():
			var vp := en.get_viewport()
			return CameraView.rect(vp) if vp.get_camera_2d() != null else Rect2()
	return Rect2()


## 화면 안인가 (카메라가 없는 시험·시뮬은 늘 참). 곧게 뻗는 기술의 규칙: 화면 안의 적만.
static func in_view(en: Enemy) -> bool:
	return en != null and is_instance_valid(en) and peeks(en)



static func crowd(en: Enemy, foes: Array[Enemy]) -> int:
	var n := 0
	for o in foes:
		n += 1 if o != en and o.global_position.distance_to(en.global_position) <= CROWD else 0
	return n


## 고르는 차례: 계급이 먼저, 졸병 가운데서는 슈퍼아머 중장병·방패병이 앞선다.
static func might(en: Enemy) -> int:
	return rank(en) * 2 + (1 if rank(en) == 0 and en.data != null and en.data.super_armor else 0)


## 계급 (TierLookData.tier와 같은 셈).
static func rank(en: Enemy) -> int:
	if en.data == null:
		return 0
	return 3 if en.data.is_boss else (2 if en.data.boss_feel != null else (1 if en.data.is_elite else 0))
