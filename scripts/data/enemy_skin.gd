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
const SHOT: Array[StringName] = [&"shot_look", &"fire_vfx", &"smoke_vfx", &"strike_sfx"]

## 바꾼 사본은 (원래 자료, 이 옷)마다 하나: 같은 적을 매번 복사하지 않게.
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
	var key := d.get_instance_id()
	var got: Array = _made.get(key, [])
	if not got.is_empty() and got[0] == d:
		return got[1]
	var e := d.duplicate() as EnemyData
	for p in LOOK:
		e.set(p, donor.get(p))
	if display_name != "":
		e.display_name = display_name
	if d.attack and donor.attack and d.attack.kind == EnemyAttackData.Kind.SHOOT and donor.attack.kind == EnemyAttackData.Kind.SHOOT:
		var a := d.attack.duplicate() as EnemyAttackData
		for p in SHOT:
			a.set(p, donor.attack.get(p))
		e.attack = a
	_made[key] = [d, e]
	return e
