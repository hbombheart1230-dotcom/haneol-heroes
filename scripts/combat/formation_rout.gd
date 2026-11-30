class_name FormationRout
extends RefCounted
## 다 모은 한 방 하나가 맞힌 대형 구성원을 센다 (0.4.5 C3). ChargeRelease가 다 모아 놓을 때 시전(SkillContext)에 붙이고,
## SkillContext.hit·on_projectile_hit이 맞힐 때마다 note. 한 대형에서 min_hits명을 넘으면 그 대형이 무너진다:
## 줄 전체가 넘어지고(예고·일제 사격 끊김) "멀리 꿰뚫음" 글 + 한 박자. 대형마다 한 번, 글·박자는 시전마다 한 번.

const DATA := preload("res://data/combat/formation_rout.tres")

var data: FormationRoutData
## 대형 instance_id → {맞은 적 instance_id: true}
var _hits := {}
var _routed := {}
var _beat_done := false


func _init(d: FormationRoutData = DATA) -> void:
	data = d


## 다 모아 놓은 시전에 붙인다 (값이 꺼져 있으면 붙이지 않는다).
static func arm(ctx: SkillContext, d: FormationRoutData = DATA) -> void:
	if ctx and d and d.min_hits > 0:
		ctx.rout = FormationRout.new(d)


func note(ctx: SkillContext, en: Enemy) -> void:
	if en == null or not is_instance_valid(en):
		return
	var f := en.formation
	if f == null or f.is_over() or not counts(f, data):
		return
	var k := f.get_instance_id()
	if _routed.has(k):
		return
	if not _hits.has(k):
		_hits[k] = {}
	var seen: Dictionary = _hits[k]
	seen[en.get_instance_id()] = true
	if seen.size() >= data.min_hits:
		_routed[k] = true
		_rout(ctx, f)


## 무너짐이 걸리는 대형인지: ranged_only면 구성원 공격이 사격(SHOOT)인 대형만 (일제 사격 줄).
static func counts(f: FormationBrain, d: FormationRoutData) -> bool:
	if not d.ranged_only:
		return true
	var m := f.data.member if f.data else null
	return m != null and m.attack != null and m.attack.kind == EnemyAttackData.Kind.SHOOT


## 한 사람 넘어뜨리기 + 일제 사격 끊기. 끊김 갑옷 예고(guard_next 뒤)나 막 일어난 사람은 넘어지지 않아도
## 그 예고는 버린다 (일제 사격 일부만 나가지 않게, 통합 검토 C3 ②).
static func topple(e: Enemy) -> void:
	EnemyHits.knock_down(e, true)
	if e.attack and e.attack.state == EnemyAttack.State.WINDUP:
		e.attack.cancel()
		e._stop_charge()


## 무너진 대형 수 (시험).
func routed_count() -> int:
	return _routed.size()


func _rout(ctx: SkillContext, f: FormationBrain) -> void:
	var at := Vector2.ZERO
	var al := f.alive()
	for e: Enemy in al:
		at += e.global_position
		if data.topple_all:
			topple(e)
	at = at / al.size() if not al.is_empty() else f.anchor
	f.routed.emit()
	if ctx and ctx.fx:
		_slash(ctx.fx, al)
		if data.label != "":
			ctx.fx.add_label(at + Vector2(0, -data.label_rise), data.label, data.label_color, data.label_size, data.label_dur_mult)
	if _beat_done or ctx == null or not ctx.hit_stop_enabled:
		return
	_beat_done = true
	if data.beat_stop > 0.0:
		ctx.hit_stop(data.beat_stop)
	var fb := Feedback.instance
	if fb and data.sfx != &"":
		fb.play(data.sfx, 0.0)


## 줄의 양 끝 구성원을 잇는 붓 획 (둘 이상 남았을 때).
func _slash(fx: FxLayer, al: Array) -> void:
	if data.slash_time <= 0.0 or al.size() < 2:
		return
	var a := (al[0] as Enemy).global_position
	var b := a
	var far := -1.0
	for i in al.size():  # 가장 먼 두 사람
		for j in range(i + 1, al.size()):
			var d := (al[i] as Enemy).global_position.distance_squared_to((al[j] as Enemy).global_position)
			if d > far:
				far = d
				a = (al[i] as Enemy).global_position
				b = (al[j] as Enemy).global_position
	var dir := (b - a).normalized()
	fx.add_slash(a - dir * data.slash_extend, b + dir * data.slash_extend, data.slash_width, data.slash_time, data.slash_color)
