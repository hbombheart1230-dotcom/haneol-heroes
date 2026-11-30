class_name BossInk
extends RefCounted
## 우두머리·중간 우두머리 먹 테두리·발밑 고리 (BossInkData). 재질 값 넣기(구운 그림·3D 같은 값)와 고리 그리기.

const DATA_PATH := "res://data/feel/boss_ink.tres"
## 먹 그림자 바깥 번짐의 세로 납작함 (Ink.weight_shadow의 unit_blob squash 0.4와 같게).
const SQUASH := 0.4

static var _data: BossInkData


static func data() -> BossInkData:
	if _data == null:
		_data = load(DATA_PATH) as BossInkData if ResourceLoader.exists(DATA_PATH) else BossInkData.new()
	return _data


## 2 우두머리 (is_boss), 1 중간 우두머리 (boss_feel이 있는 보스 아닌 적), 0 나머지.
static func tier(d: EnemyData) -> int:
	if d == null:
		return 0
	if d.is_boss:
		return 2
	return 1 if d.boss_feel != null else 0


## 재질에 먹 테두리 값 (없는 적은 0 → 셰이더가 건너뛴다).
static func apply(m: ShaderMaterial, d: EnemyData) -> void:
	var o := data().outline(tier(d))
	m.set_shader_parameter("ink_outline_px", o.x)
	m.set_shader_parameter("ink_outline_alpha", o.y)
	m.set_shader_parameter("ink_outline_color", data().outline_color)


## 지금 고리 진하기: 등급 값, 그 적이 예고 중이면 ring_windup_mult배 (예고를 가리지 않게). 쓰러진 몸은 0.
static func ring_alpha(e: Enemy) -> float:
	if e == null or e.has_meta(EnemyDeathPose.META):
		return 0.0
	var a := data().ring(tier(e.data)).y
	if e.attack and e.attack.state == EnemyAttack.State.WINDUP:
		a *= data().ring_windup_mult
	return a


## 발밑 먹 고리 (EnemyArt.draw, 예고 채움보다 먼저 = 아래). shadow_r는 먹 그림자 반지름. 예고 중엔 옅게.
static func draw_ring(e: Enemy, center: Vector2, shadow_r: float) -> void:
	var a := ring_alpha(e)
	if a <= 0.0:
		return
	var r := data().ring(tier(e.data))
	var c := data().outline_color
	e.draw_set_transform(center, 0.0, Vector2(1.0, SQUASH))  # 그림자(Ink.weight_shadow)와 같은 납작한 바닥 원
	e.draw_arc(Vector2.ZERO, shadow_r * r.x, 0.0, TAU, 48, Color(c, a), r.z, true)
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
