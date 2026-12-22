extends GdUnitTestSuite
## 예고 그림 경계 = 맞는 판정 경계 (12-22 사용자 "바닥 예고랑 스킬 효과가 안 맞는다").
## 판정(EnemyAttackHit.contains)은 둥근 원인데 원·고리 예고는 세로를 0.6으로 눌러 그렸다 → 붉은 타원 위아래 밖에서도 맞았다.
## 고침 가 = 예고를 둥글게 (data/ui/telegraph_style.tres circle_squash 1, 판정·난이도 그대로) — 12-22 사용자 승인으로 기본.

const R := 120.0


var _keep := 1.0


func before_test() -> void:
	_keep = TelegraphStyleData.default().circle_squash


func after_test() -> void:
	TelegraphStyleData.default().circle_squash = _keep
	TelegraphPaint.clear_cache()


func _attack(kind: EnemyAttackData.Kind) -> EnemyAttack:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.radius = R
	d.angle_degrees = 90.0
	d.length = 300.0
	d.width = 80.0
	var a := EnemyAttack.new(d)
	a.aim_origin = Vector2.ZERO
	a.target_point = Vector2.ZERO
	a.aim_dir = Vector2.RIGHT
	return a


## 가가 기본 (12-22 사용자 승인): 원 예고에서 위로 0.8r 자리 = 그림 안이고 맞는다 (실제 판정 길 EnemyAttackHit.contains).
## 예전 0.6이면 그림 밖인데 맞았다 — 기본값을 되돌리면 여기서 걸린다.
func test_default_circle_is_round_like_its_hit() -> void:
	var s := TelegraphStyleData.default()
	assert_float(s.circle_squash).is_equal(1.0)
	var a := _attack(EnemyAttackData.Kind.SLAM)
	var p := Vector2(0, -0.8 * R)
	assert_bool(EnemyAttackHit.contains(a, p)).is_true()
	assert_bool(_inside_drawn_circle(p, s.circle_squash)).is_true()
	assert_bool(_inside_drawn_circle(p, TelegraphPaint.SQUASH)).is_false()  # 예전 그림이면 밖


## 필살 답 불 고리: 기본(가)이면 그림 = 판정 원 그대로 (눌림 없고 아래로 안 밀림), 판정 반지름 = 그리는 반지름.
func test_fire_ring_drawn_like_its_hit() -> void:
	assert_that(PilsalFireRing.floor_shape()).is_equal(Vector2(1.0, 0.0))
	var d := PilsalAnswerData.new()
	d.fire_px = 130.0
	d.fire_grow = 2.0
	assert_float(PilsalTargetRules.fire_radius(d, 9.0)).is_equal(130.0)


## 가: 모든 예고 그림 경계(붓 테 점) = 판정 경계 ±4% (손떨림 BAND_WOBBLE은 봐줌). 원·고리(바깥·안)·부채·띠.
func test_every_rim_point_sits_on_hit_edge_round() -> void:
	var s := TelegraphStyleData.default()  # 기본값 그대로 (덮어쓰지 않음: 되돌리면 걸린다)
	TelegraphPaint.clear_cache()
	var slam := _attack(EnemyAttackData.Kind.SLAM)
	_check(TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, R, 0.0, s), slam, R, "circle")
	var ring := _attack(EnemyAttackData.Kind.SHOCKWAVE)
	ring.data.ring_inner = 60.0
	_check(TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, R, 0.0, s), ring, R, "ring outer")
	_check(TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, 60.0, 0.0, s), ring, R, "ring inner")
	var cone := _attack(EnemyAttackData.Kind.CONE)
	_check(TelegraphPaint._rim_pts(TelegraphPaint.Rim.CONE, R, deg_to_rad(45.0), s), cone, R, "cone")
	var band := _attack(EnemyAttackData.Kind.THRUST)  # 띠 그림 = 원점(뒤 끝 −반폭)에서 길이+반폭까지
	var pts := TelegraphPaint._rim_pts(TelegraphPaint.Rim.BAND, band.data.length + band.data.width * 0.5, band.data.width * 0.5, s)
	for i in pts.size():
		pts[i] += Vector2(-band.data.width * 0.5, 0.0)
	_check(pts, band, band.data.width, "band")


## 예전 0.6이면 같은 시험이 원에서 걸린다 (다시 생기면 잡히는지).
func test_rim_check_catches_squash() -> void:
	var s := TelegraphStyleData.default()
	s.circle_squash = TelegraphPaint.SQUASH
	TelegraphPaint.clear_cache()
	var slam := _attack(EnemyAttackData.Kind.SLAM)
	var bad := 0
	for p in TelegraphPaint._rim_pts(TelegraphPaint.Rim.CIRCLE, R, 0.0, s):
		if not _near_edge(p, slam, R):
			bad += 1
	assert_int(bad).is_greater(0)


func _check(pts: PackedVector2Array, a: EnemyAttack, size: float, what: String) -> void:
	for p in pts:
		assert_bool(_near_edge(p, a, size)).override_failure_message("%s rim %s off the hit edge" % [what, p]).is_true()


## 점 둘레 허용 반경 안에 맞는 자리와 안 맞는 자리가 다 있으면 판정 경계가 그 안을 지난다.
func _near_edge(p: Vector2, a: EnemyAttack, size: float) -> bool:
	var tol := maxf(size * 0.04, TelegraphPaint.BAND_WOBBLE + 0.5)
	var hit := false
	var miss := false
	for i in 16:
		var q := p + Vector2.from_angle(TAU * i / 16.0) * tol
		if EnemyAttackHit.contains(a, q):
			hit = true
		else:
			miss = true
	return hit and miss


func _inside_drawn_circle(p: Vector2, squash: float) -> bool:
	return Vector2(p.x / R, p.y / (R * squash)).length() <= 1.0
