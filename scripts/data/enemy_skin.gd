class_name EnemySkin
extends Resource
## 다른 전장 졸병을 빌려 쓸 때 그 나라 그림 입히기 (StageTheme.enemy_skins). 수치·id·성질·움직임은 그대로 두고,
## donor(그 나라 적 자료)에서 그림·테·망령빛, 사격이면 날아가는 것·총구 연기·소리만 가져온다.

@export var for_id: StringName = &""
## 그림을 빌려 올 적 자료.
@export var donor: EnemyData
## 화면에 뜨는 이름 (비우면 그대로).
@export var display_name: String = ""

const LOOK: Array[StringName] = [&"color", &"sprite_sheet", &"sprite_tint", &"sprite_scale", &"sprite_offset", &"rim_color",
	&"rim_width", &"body_lift", &"body_contrast", &"army_tint", &"tint_mix", &"ghost_color"]
const SHOT: Array[StringName] = [&"shot_look", &"fire_vfx", &"smoke_vfx", &"windup_sfx", &"strike_sfx"]

## 파일에서 읽은 적 자료의 바꾼 사본은 하나만 (판마다 새로 만든 난이도·성질 사본은 담아 두지 않는다: 계속 쌓인다).
var _made := {}


## d에 맞는 옷이 있으면 갈아입힌 사본, 없으면 d 그대로.
static func dress(d: EnemyData, skins: Array[EnemySkin]) -> EnemyData:
	if d == null:
		return d
	for s in skins:
		if s and s.for_id == d.id and s.donor:
			return s._wear(d)
	return d


func _wear(d: EnemyData) -> EnemyData:
	if _made.has(d):
		return _made[d]
	var e := d.duplicate() as EnemyData
	for p in LOOK:
		e.set(p, donor.get(p))
	if display_name != "":
		e.display_name = display_name
	# 쏘는 공격은 어디에 있든 (attack·patterns·behaviour, 이어치기까지) 빌려 온 적의 날아가는 것·소리로 (EnemySetup._attack 순서)
	var shot := _donor_shot()
	if shot:
		e.attack = _reshoot(d.attack, shot)
		e.patterns = _reshoot_all(d.patterns, shot)
		if d.behaviour:
			var b := d.behaviour.duplicate() as EnemyBehaviourData
			b.attack = _reshoot(d.behaviour.attack, shot)
			b.patterns = _reshoot_all(d.behaviour.patterns, shot)
			e.behaviour = b
	if d.resource_path != "":
		_made[d] = e
	return e


func _donor_shot() -> EnemyAttackData:
	var all: Array = [donor.attack]
	all.append_array(donor.patterns)
	for a: EnemyAttackData in all:
		if a and a.kind == EnemyAttackData.Kind.SHOOT:
			return a
	return null


static func _reshoot(a: EnemyAttackData, shot: EnemyAttackData) -> EnemyAttackData:
	if a == null:
		return null
	var next := _reshoot(a.follow_up, shot)
	if a.kind != EnemyAttackData.Kind.SHOOT and next == a.follow_up:
		return a
	var out := a.duplicate() as EnemyAttackData
	out.follow_up = next
	if a.kind == EnemyAttackData.Kind.SHOOT:
		for p in SHOT:
			out.set(p, shot.get(p))
	return out


static func _reshoot_all(list: Array[EnemyAttackData], shot: EnemyAttackData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	for a in list:
		out.append(_reshoot(a, shot))
	return out
