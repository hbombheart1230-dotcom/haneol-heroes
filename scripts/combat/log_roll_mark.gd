class_name LogRollMark
extends BossMark
## 통나무가 구르는 띠 (37, BossMarkData.roll): 칠 때 띠 전체가 한순간에 맞는 것이 아니라, 통나무가 띠의 시작에서 끝까지 구르며
## 몸을 지나는 때에 한 번 맞는다. 붉은 띠는 통나무 앞에만 남고, 이미 지나간 자리는 안전하다. 예고 시간·띠·피해는 BossMark 그대로.

var rolling := false
## 다 굴렀거나 영웅에게 닿았다 (남이 치운 것과 구별: 그림은 마저 구른다, LogRollFx).
var done := false
## 치는 순간부터 잰 초.
var _age := 0.0


## 구르는 쪽.
func way() -> Vector2:
	return LogRollFx.rolls(dir)


## 지금 통나무가 있는 곳 (띠 가운데에서 way로 잰 px).
func far() -> float:
	return data.roll.at(_age, band_len())


## 구르는 동안은 통나무와 그 앞만 위험하다.
func contains(p: Vector2) -> bool:
	return super(p) and (not rolling or (p - global_position).dot(way()) >= far() - data.roll.radius)


## 주인 공격이 칠 때: 이제부터 구른다.
func _strike() -> void:
	if rolling:
		return
	if _must_hidden:
		struck = true
		return
	if is_instance_valid(source):
		CritterSwat.swat(source, contains)
	rolling = true
	_fire_left = data.roll.span(band_len())
	_meet(far())


func _physics_process(delta: float) -> void:
	if not rolling:
		super(delta)
		return
	if struck:
		return
	var was := far()
	_age += delta
	_fire_left = maxf(data.roll.span(band_len()) - _age, 0.0)
	if _meet(was):
		return
	_check_escape()
	TelegraphTop.redraw(self, _top)
	if _fire_left <= 0.0:
		_end()


## was에서 지금까지 굴러 온 통나무가 영웅에게 닿았나. 닿으면 맞든 내닫아 넘기든 이 띠는 끝난다 (한 번만).
## 앞서 내달아 나갔어도 통나무 앞에 돌아와 서 있으면 맞는다.
func _meet(was: float) -> bool:
	if player == null or not is_instance_valid(player) or player.is_dead():
		return false
	var off := player.global_position - global_position
	var at := off.dot(way())
	if absf(off.dot(way().orthogonal())) > data.band_width * 0.5 or absf(at) > band_len() * 0.5 \
			or at < was - data.roll.radius or at > far() + data.roll.radius:
		return false
	player.bite.dash_out()
	if player.is_dashing():
		if not _evaded:
			HitLog.evade_from(source, player, big)
	else:
		struck = true  # 맞은 신호를 듣는 기록이 이 띠를 찾게 먼저 켠다 (BossMark._strike와 같은 차례)
		hit = player.apply_hit(damage, &"mark")
	_end()
	return true


func _end() -> void:
	done = true
	struck = true
	queue_free()


## 구르는 동안: 통나무에서 띠 끝까지만 붉다. 무늬가 미끄러지지 않게 끝에서부터 그린다.
func _paint(c: CanvasItem, fill: bool, rim: bool) -> void:
	if not rolling:
		super(c, fill, rim)
	elif not struck and band_len() * 0.5 - far() > data.roll.radius:
		TelegraphPaint.band(c, way() * band_len() * 0.5, way() * far(), dir.orthogonal() * data.band_width * 0.5, 1.0, true, fill, rim)
