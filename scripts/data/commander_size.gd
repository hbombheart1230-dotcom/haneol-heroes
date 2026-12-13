class_name CommanderSize
extends Resource
## 대장 크기 (시험 화면 '대장 크기: 지금 / 1.1배 / 1배', 사용자 12-11 일기토 느낌): 사람 대장(EnemyData.duel_scale > 0, 와키자카부터)을
## 영웅 키의 1.1배(크기 0.68, 기본) 또는 1배(0.62)로 — 크기 배율(Enemy.size_mult, EnemySetup)에 곱해 그림·몸 판정·그림자·고리가 같이 작아지고 (판정이 보이는 몸을 따라감),
## 칼로 닿는 공격(쓸기·연타 부채·필살 잡기·빠른 두 타)의 닿는 거리도 같은 몫으로 (shape). 시작 거리(trigger_range)는 줄이지 않고,
## 돌진·먼 돌진·필살 마지막 칼(돌진꼴)·충격파·갈고리·사격·내려치기 거리는 그대로.
## 1.1배·1배는 시험판(TestToggles.enabled)에서만. 기본·출시는 '지금+고해상' (12-13): 판정은 '지금' 그대로, 그림만 적 자료 art_scale (look)·3D 대장 hires_render_scale (hires).

const PATH := "res://data/feel/commander_size.tres"
## 고른 크기 배율 (지금 크기 기준 몫). 음수 = 지금+고해상 (기본, 12-13, 그림만 art_scale + 고해상), 0 = 지금, 1.1배 = 0.68, 1배 = 0.62 (몸 판정·칼 거리도 같이).
@export var duel_scale: float = -1.0
## 칼로 닿는 공격 종류 (EnemyAttackData.Kind, 그림을 따라 줄어듦): 부채 CONE (radius), 찌르기 THRUST (length). 돌진꼴(CHARGE)은 그대로.
@export var blade_kinds: Array[int] = [EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.THRUST]

static var _data: CommanderSize


## 크기 배율 (1 = 그대로).
static func art(d: EnemyData) -> float:
	if d == null or d.duel_scale <= 0.0 or not TestToggles.enabled():
		return 1.0
	if _data == null:
		_data = load(PATH) as CommanderSize
	return _data.duel_scale if _data and _data.duel_scale > 0.0 else 1.0


## 크기 기준표 (12-13): 그림만의 배율 = 적 자료 art_scale. 스위치가 '지금+고해상'(duel_scale < 0, 자원 파일 기본 = 출시)일 때만, 아니면 1.
static func look(d: EnemyData) -> float:
	return d.art_scale if d and standard() else 1.0


## 고해상 render_scale (0 = 3D 설정 그대로): '지금+고해상'일 때만 적 자료 hires_render_scale.
static func hires(d: EnemyData) -> float:
	return d.hires_render_scale if d and standard() else 0.0


static func standard() -> bool:
	if _data == null:
		_data = load(PATH) as CommanderSize
	return _data != null and _data.duel_scale < 0.0


## 판 시작 (StageApply, 모든 공격 사본이 선 뒤): 칼로 닿는 공격의 닿는 거리를 art배로 한 사본 (필살 사슬 포함). 1이면 e 그대로.
static func shape(e: EnemyData) -> EnemyData:
	var k := art(e)
	if is_equal_approx(k, 1.0):
		return e
	var c := e.duplicate() as EnemyData
	var done := {}
	c.patterns = _list(e.patterns, k, done)
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		var pc := ph.duplicate() as BossPhaseData if ph else null
		if pc:
			pc.patterns = _list(ph.patterns, k, done)
		phases.append(pc)
	c.phases = phases
	if e.boss_feel and e.boss_feel.big_beat:
		c.boss_feel = e.boss_feel.duplicate() as BossFeelData
		c.boss_feel.big_beat = e.boss_feel.big_beat.duplicate() as BigBeatData
		c.boss_feel.big_beat.attack = blade(e.boss_feel.big_beat.attack, k, done)
	return c


static func _list(src: Array[EnemyAttackData], k: float, done: Dictionary) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	for a in src:
		out.append(blade(a, k, done))
	return out


## 공격 하나 (이어치기까지): 칼 공격이면 닿는 거리(부채 radius, 찌르기 length) × k. 시작 거리는 그대로. 같은 공격은 같은 사본.
static func blade(a: EnemyAttackData, k: float, done: Dictionary) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	if _data == null:
		_data = load(PATH) as CommanderSize
	var kinds: Array[int] = _data.blade_kinds if _data else []
	if int(a.kind) in kinds and not a.leap:
		if a.kind == EnemyAttackData.Kind.THRUST:
			c.length = a.length * k
		else:
			c.radius = a.radius * k
	c.follow_up = blade(a.follow_up, k, done)
	return c
