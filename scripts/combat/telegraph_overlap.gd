class_name TelegraphOverlap
extends RefCounted
## 겹친 근접 졸병 띠 예고 정리 (사용자 2026-12-04 'A'): 서로 겹친 띠 가운데 가장 먼저 칠 하나만 채움 + 굵은 테,
## 나머지는 가는 붉은 붓 테만. 치기 직전(번쩍임 구간)엔 원래대로 짙어진다. 판정·예고 시간은 그대로, 그리기만.
## 값: TelegraphStyleData.overlap_*.

static var _frame := -1
static var _quiet := {}


## e의 띠를 지금 가늘게 그릴지. 프레임마다 한 번 모든 졸병 띠를 보고 정한다.
static func quiet(e: Enemy) -> bool:
	if not TelegraphStyleData.default().overlap_thin or not e.is_inside_tree() or TellFirst.is_first(e):  # 영웅에게 먼저 닿을 띠는 늘 또렷하게
		return false
	var f := Engine.get_process_frames()
	if f != _frame:
		_frame = f
		_quiet = pick(_bands(e.get_tree()), TelegraphStyleData.default().overlap_share)
	return _quiet.has(e.get_instance_id())


## 시험·촬영: 이번 프레임에 정해 둔 것 버리기.
static func forget() -> void:
	_frame = -1
	_quiet = {}


## 근접 졸병 (우두머리·중간·정예·갑옷 중장 아님)의 띠 예고인지. 중장의 큰 돌진은 늘 또렷하게.
static func eligible(e: Enemy) -> bool:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or e.is_queued_for_deletion() or not is_grunt(e):
		return false
	var k := a.data.kind
	return k == EnemyAttackData.Kind.CHARGE or k == EnemyAttackData.Kind.PULL or k == EnemyAttackData.Kind.THRUST


## 졸병 (우두머리·중간·정예·갑옷 중장 아님).
static func is_grunt(e: Enemy) -> bool:
	return e.data != null and not (e.data.is_boss or e.data.is_elite or e.data.boss_feel != null or e.data.super_armor)


static func _bands(tree: SceneTree) -> Array:
	var out: Array = []
	var ts := TellShowData.get_default()
	for n in EnemySteer.peers(tree):
		var e := n as Enemy
		if e == null or not eligible(e) or not ts.floor_visible(e.attack, e.attack.tell_level):
			continue
		var a := e.attack
		var dir := a.aim_dir
		out.append({"id": e.get_instance_id(), "a": a.aim_origin - dir * a.data.back_px(),
			"b": a.aim_origin + dir * a.data.length, "half": a.data.width * 0.5, "left": a.windup_left()})
	return out


## 순수 계산: 먼저 칠 차례로 보며, 이미 고른 대표와 겹치면 가늘게. {id: true}
static func pick(bands: Array, share: float) -> Dictionary:
	bands.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return x["left"] < y["left"] or (x["left"] == y["left"] and x["id"] < y["id"]))
	var leads: Array = []
	var out := {}
	for band: Dictionary in bands:
		var under := false
		for lead: Dictionary in leads:
			if overlaps(band, lead, share):
				under = true
				break
		if under:
			out[band["id"]] = true
		else:
			leads.append(band)
	return out


## 두 띠의 가운데 줄이 (반폭 합 × share)보다 가까우면 겹친 것.
static func overlaps(x: Dictionary, y: Dictionary, share: float) -> bool:
	var pts := Geometry2D.get_closest_points_between_segments(x["a"], x["b"], y["a"], y["b"])
	return pts[0].distance_to(pts[1]) < (float(x["half"]) + float(y["half"])) * share
