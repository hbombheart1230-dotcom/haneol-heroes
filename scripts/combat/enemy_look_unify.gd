class_name EnemyLookUnify
extends RefCounted
## 적 보기값 한 벌 켜기 (12-15 시제품): 켜면 모든 적의 3D 빛·수묵, 붓 테, 먹 테두리를 EnemyLookUnifyData 하나로 덮어쓴다.
## 꺼져 있으면(기본) 아무것도 하지 않는다 → 예전 그대로. data/live3d/*.tres는 고치지 않고 사본에만 넣는다.
## 켜는 곳: data/feel/enemy_look_unify.tres의 active (presets 중 번호, -1 = 끔), 도구는 set_preset으로 바로.

const PATH := "res://data/feel/enemy_look_unify.tres"
const SRC := &"live3d_src"  # EnemySprite3D.SRC와 같은 열쇠 (동작 묶음·예열 리그는 원래 경로로)

static var _preset: EnemyLookUnifyData
static var _loaded := false
## 3D 설정 사본: "원래 경로@배율" → 빛·수묵 덮어쓴 사본.
static var _live: Dictionary = {}


## 지금 켜진 값 (없으면 null = 끔).
static func preset() -> EnemyLookUnifyData:
	if not _loaded:
		_loaded = true
		var cfg: Resource = load(PATH) if ResourceLoader.exists(PATH) else null
		if cfg:
			var list: Array = cfg.get("presets")
			var i := int(cfg.get("active"))
			if i >= 0 and i < list.size():
				_preset = list[i]
	return _preset


## 도구·시험: 바로 켜고 끈다 (null = 끔). 만든 사본을 비운다.
static func set_preset(p: EnemyLookUnifyData) -> void:
	_preset = p
	_loaded = true
	_live.clear()


## 3D 설정에 빛·수묵을 덮어쓴 사본 (켜져 있을 때만, 같은 것끼리 하나를 나눠 쓴다).
static func live(l: Live3DHeroData) -> Live3DHeroData:
	var p := preset()
	if p == null or l == null:
		return l
	var src := String(l.get_meta(SRC, l.resource_path))
	var k := "%s@%s#%d" % [src, l.render_scale, p.get_instance_id()]
	if not _live.has(k):
		var c := l.duplicate() as Live3DHeroData
		var light := l.light.duplicate()
		light["key"] = p.light_key
		light["ambient"] = p.light_ambient
		c.light = light
		var ink := l.ink.duplicate()
		for key in p.ink:
			ink[key] = p.ink[key]
		c.ink = ink
		c.set_meta(SRC, src)
		_live[k] = c
	return _live[k]


## 재질 마지막에: 붓 테·먹 테두리(세계 px → 그림 px), 3D면 몸 먹선·밝기도. 색 값은 건드리지 않는다.
static func apply(m: ShaderMaterial, d: EnemyData, is_live: bool) -> void:
	var p := preset()
	if p == null or m == null or d == null:
		return
	var s := maxf(d.sprite_scale * CommanderSize.look(d), 0.05)  # 그림 1px(3D는 기본 칸 1px)이 세계 몇 px
	var t := tier(d)
	if is_live and p.line_world >= 0.0:
		m.set_shader_parameter("line_px", p.line_world / s)
	if t == 3:
		return  # 대장 테·테두리·몸 밝기는 전장 대비색 체계(BossInk) 그대로 — 빛·수묵·몸 먹선만 같이
	if p.rim_world >= 0.0:
		m.set_shader_parameter("rim_width", p.rim_world / s)
	if p.halo_alpha >= 0.0:
		m.set_shader_parameter("halo_alpha", p.halo_alpha)
	var w := p.outline_world[t] if t < p.outline_world.size() else -1.0
	if w >= 0.0:
		m.set_shader_parameter("ink_outline_px", w / s)
		m.set_shader_parameter("ink_outline_alpha", p.outline_alpha)
	if is_live:
		if p.live_body_lift >= 0.0:
			m.set_shader_parameter("body_lift", p.live_body_lift)
		if p.live_body_contrast >= 0.0:
			m.set_shader_parameter("body_contrast", p.live_body_contrast)


## 0 졸병, 1 정예, 2 중장(boss_feel, 대장 아님), 3 대장.
static func tier(d: EnemyData) -> int:
	if d.is_boss:
		return 3
	if d.boss_feel != null:
		return 2
	return 1 if d.is_elite else 0
