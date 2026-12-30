class_name GwStorm
extends GwStormRoad
## 광개토 낙뢰 그림 (27, 사용자 "그래픽 개선 좀 강력하게"): 멈춘 그림 없이 그물 + 셰이더 + 던진 물체 셈으로만. 판정·피해·박자·반경은 LightningSkill 그대로.
## 한 순간 한 박자 — 작은 벼락은 하늘에서 0.06초에 꽂혀 한 번 깜빡이고 사라지며 (셋에 하나만 뚜렷, 나머지는 가늘게) 불꽃 몇 줄기와 가는 갈라짐만 남긴다.
## 끝 큰 벼락이 주인공: 화면 위에서 끝까지 굵은 기둥 → 땅이 사방으로 갈라지며 틈으로 금빛 → 흙·돌이 튀고 (완성·변형은 돌 없이) → 잔전기가 땅을 기며 꺼진다.
## 겹 만들기는 GwStormLayers, 벽력돌파의 길은 GwStormRoad (한 노드, 그리기 겹은 함께 쓴다).

const NAME := &"GwStorm"
const MAIN_EVERY := 3  ## 작은 벼락 몇에 하나를 뚜렷하게
const OPEN := 0.03  ## 큰 벼락이 닿는 순간 땅은 이미 이만큼(초) 갈라져 있다: 바로 멈칫이 와서, 가장 센 순간에 땅이 성한 채 멈춰 있었다 (34)

static var _quiet: Dictionary = {}


## fx(FxLayer)에 붙은 것 (없으면 만든다).
static func of(fx: Node) -> GwStorm:
	if fx == null or not fx.is_inside_tree():
		return null
	var s := fx.get_node_or_null(NodePath(NAME)) as GwStorm
	if s == null:
		s = GwStorm.new()
		s.name = NAME
		fx.add_child(s)
	return s


## 판 시작 예열: 그물을 만들고 겹마다 하나씩 그려 셰이더를 미리 짠다 (parent = FxWarmupLayer, 두어 틀 뒤 같이 사라진다).
## 옅음은 부모(예열 층)의 0.012만 쓴다 — 여기서 더 낮추면 합이 0.007 아래로 가 엔진이 아예 안 그려 셰이더가 안 데워진다 (BossHitFx.warm 12-25와 같은 고침).
static func warm(parent: Node) -> void:
	var s := GwStorm.new()
	parent.add_child(s)
	s.fall(Vector2.ZERO, 0.0, false)
	s.fall(Vector2.ZERO, 0.0, true)
	s.land(Vector2.ZERO, 40.0)
	s.land_big(Vector2.ZERO, 40.0)
	s.arc(Vector2.ZERO, Vector2(40, 0))
	s.path_run(Vector2.ZERO, Vector2(40, 0))
	s.path_burn(Vector2.ZERO, Vector2(40, 0), 40.0)
	s.field_tick(Vector2.ZERO, 40.0)
	s.path_live(s.path_stroke(Vector2.ZERO, Vector2(40, 0)), 2)
	s.path_ember(Vector2.ZERO, Vector2(40, 0), 0.1)
	s.path_lance(Vector2.ZERO, Vector2(40, 0))
	s.path_plant(Vector2.ZERO, 80.0, true)
	s.web_flash(Vector2.ZERO, Vector2(40, 0), s.web_link(Vector2.ZERO, Vector2(40, 0)))
	GwQuakeGround.warm(parent)  # 정복자의 땅도 같이
	DeepSealFx.warm(parent)
	ConquerorSealFx.warm(parent)
	RisingRockSlab.warm(parent)
	GwLiftedGround.warm(parent)


## 싸움이 비고 패가 열렸다 (CastLife.settle): 이미 꽂힌 벼락은 멈춘 화면에 얼어붙지 않고 마저 꺼진다.
func run_out() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## 맞기까지 left초 남았을 때 하늘에서 꽂기 시작 (left < FALL이면 그만큼 건너뛴다).
## strands = 큰 기둥으로 끌려드는 곁줄기 수 (0~8), thick = 기둥 굵기 배율 — 자료(LightningSkill.big_strands·big_thick)에서 와서 패가 키울 수 있다.
func fall(at: Vector2, left: float, big: bool, faint: bool = false, strands: int = 3, thick: float = 1.0, stay: float = 0.49, dim_at: float = 0.0, behind: bool = false) -> void:
	var early := FALL - clampf(left, 0.0, FALL)
	if big:
		var xf := _at(at)
		var set_no := _pick(&"big")
		if behind:
			_pierce_at = _now + FALL - early
		for l: GwStormLayer in ([_behind[&"big"], _pierce.front] if behind else [_big]):  # 같은 기둥을 앞·뒤 겹이 때를 나눠 그린다
			l.put(xf, _now, early, set_no, 1.0 + clampf(dim_at, 0.0, 0.45),  # dim_at초 뒤부터 반 밝기 (0 = 없음)
				clampi(strands, 0, GwStormMesh.STRANDS) + clampf(thick, 0.2, 7.5) / 8.0, FALL + stay)
		return
	var main := not faint and (thick > 1.0 or _count % MAIN_EVERY == 0)
	_count += 1
	_bolts.put(_at(at), _now, early, _pick(&"bolt"), 0.0, maxf(thick, 1.0) if main else VfxRng.f() * 0.99, 0.24)  # 1보다 크면 그만큼 굵은 줄기 (모으기 칸)


## 큰 벼락 앞의 숨 멈춤: 하늘에 남은 작은 벼락을 걷는다 (흐린 줄이 걸린 채 멈추면 숨이 비지 않았다, 34).
static func hush(fx: FxLayer) -> void:
	var s := fx.get_node_or_null(NodePath(NAME)) as GwStorm if is_instance_valid(fx) else null
	if s:
		s._bolts.clear()


## 맞은 순간: 불꽃 튐 + 가는 갈라짐 (reach = 판정 끝 px, wide = 금만 이 배로 크게).
func land(at: Vector2, reach: float, faint: bool = false, wide: float = 1.0) -> void:
	_cracks.put(Transform2D(0.0, Vector2(reach, reach * SQUASH) * wide, 0.0, at), _now, 0.0, _pick(&"crack"), 0.0, 0.55 if faint else 0.8, 0.8)
	_light(at, reach * (1.1 if faint else 1.7), 0.2)
	_sparks.put(_at(at), _now, 0.0, _pick(&"spark"), 0.7 if faint else 1.0, 0.26, 0.26)


## 큰 벼락이 맞은 순간: 크게 갈라지는 땅, 솟는 흙·돌, 사방 불꽃, 땅을 기는 전기.
## soft = 땅의 빛만 0.1초 뒤 반으로 (튀는 벼락의 첫 줄이 묻히지 않게, 갈라진 땅은 그대로).
## behind = 솟는 빛과 불꽃이 몸 뒤에서 터진다 (변형). stones = 튀는 돌: 0장에서 자란 것까지만. 완성·변형에서는 모난 먹 테가 벌집처럼 보여 뺐다 (메인 12-28).
func land_big(at: Vector2, reach: float, soft: bool = false, stones: bool = true, behind: bool = false) -> void:
	_glow.put(Transform2D(0.0, Vector2(reach, reach * SQUASH) * 2.0, 0.0, at), _now, 0.0, 0, 3.0, 1.7, 1.7)
	_light(at, reach * 3.2, 0.3 if soft else 0.75)
	var set_no := _pick(&"big_crack")
	var ground := Transform2D(0.0, Vector2(reach, reach * SQUASH) * GROUND_K, 0.0, at)
	_big_cracks.put(ground, _now, OPEN, set_no, 1.3 if soft else 1.0, 1.6, 1.6)
	(_behind[&"shaft"] if behind else _shafts).put(ground, _now, OPEN, set_no, 4.0, 0.3 if soft else 0.62, 0.62)
	(_behind[&"burst"] if behind else _burst).put(Transform2D(0.0, Vector2(reach * 1.5, reach * 0.5), 0.0, at), _now, 0.0, 0, 2.0, 0.22, 0.22)
	if stones:
		_stones.put(_at(at), _now, 0.0, 0, 1.0, 1.15, 1.15)
	if behind:
		_sparks.put(_at(at), _now, 0.0, _pick(&"spark"), 1.0, 0.26, 0.26)  # 맞은 자리는 몸 위에도 작게 튄다
	for i in 3:
		(_behind[&"spark"] if behind else _sparks).put(_at(at), _now, 0.0, (i + _count) % int(GwStormMesh.SETS[&"spark"]), 1.9 - 0.3 * i, 0.42, 0.42)
	for i in int(GwStormMesh.SETS[&"crawl"]):
		_crawl.put(Transform2D(0.0, Vector2(reach, reach * SQUASH) * VfxRng.range_f(1.0, 1.3), 0.0, at), _now, 0.0, i, 2.0, VfxRng.f(), 0.8)


## 한 기둥의 거듭 꽂힘: 갈라짐과 불꽃만, 빛은 아주 짧게 (쌓여 하얘지지 않게). swell = 벼락 기둥이 굵어진 배율: 발밑의 빛이 함께 커진다.
func land_again(at: Vector2, reach: float, swell: float = 1.0) -> void:
	_cracks.put(Transform2D(0.0, Vector2(reach, reach * SQUASH), 0.0, at), _now, 0.0, _pick(&"crack"), 0.0, 0.55, 0.8)
	_light(at, reach * 1.1 * swell, 0.08 if swell <= 1.0 else 0.13)
	_count += 1
	_sparks.put(_at(at), _now, 0.0, _pick(&"spark"), 1.0, 0.26, 0.26)


## 벼락 기둥의 마지막 타: 발치의 흰 빛이 몸 뒤 땅에서 터진다 (land_big이 쓰는 빛을 겹쳐 희게, 39).
func land_foot(at: Vector2, reach: float) -> void:
	for k: float in [2.0, 1.4]:
		_behind[&"burst"].put(Transform2D(0.0, Vector2(reach * k, reach * k * 0.5), 0.0, at), _now, 0.0, 0, 2.0, 0.34, 0.34)


## 이 낙뢰의 큰 벼락에 돌이 튀는가: 0장에서 자란 것까지만 (완성 = 한 기둥, 변형 = 튀는 벼락·벼락 기둥은 아니다).
static func stony(l: LightningSkill) -> bool:
	return l.leap_count == 0 and l.pillar_strikes <= 1


## 적에서 적으로 건너뛰는 사슬.
func arc(a: Vector2, b: Vector2) -> void:
	_arcs.put(_along(a, b), _now, FALL * 0.5, _pick(&"arc"), 3.0, VfxRng.f(), 0.26)


## 튀는 벼락 (낙뢰 변형) 1: 적에게서 옆 적으로 번갯줄 하나가 발밑으로 달려가고, 가는 불씨로 남는다. 반환: 그림 벌 (번쩍일 때 같은 획).
func web_link(a: Vector2, b: Vector2) -> int:
	var set_no := VfxRng.range_i(GwStormMesh.LINKS.x, GwStormMesh.LINKS.y)
	_live.put(_along(a, b, 1.0), _now, 0.03, set_no, 6.0, 8.0, 0.55)
	return set_no


## 2: 이어진 그 줄들이 함께 한 번 번쩍인다 (몸 위로 0.16초만).
func web_flash(a: Vector2, b: Vector2, set_no: int) -> void:
	var xf := _along(a + Vector2(0, -26), b + Vector2(0, -26), 1.0)
	_live_top.put(xf, _now, 0.03, set_no, 6.0, 6.0, 0.36)
	_live.put(_along(a, b, 1.0), _now, 0.03, set_no, 6.0, 2.0, 0.36)  # 몸 위의 것이 걷힌 뒤 바닥에서 꺼진다


## 벼락 소리·떨림·무대 장치만 남긴 기술 그림 자료 (SkillContext.impact에 줄 것): 그림은 GwStorm이 맡는다.
static func quiet(d: SkillVfxData) -> SkillVfxData:
	if d == null:
		return null
	var c: SkillVfxData = _quiet.get(d.get_instance_id())
	if c == null:
		c = d.duplicate() as SkillVfxData
		c.bolt_segments = 0
		c.decal = null
		c.count = 0
		c.ground_time = 0.0
		c.stage_look = null
		c.stack = null
		_quiet[d.get_instance_id()] = c
	return c
