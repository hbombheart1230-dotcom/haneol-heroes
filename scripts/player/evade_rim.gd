class_name EvadeRim
extends Node2D
## 회피 성공 무적 동안 영웅 몸 둘레 금빛 테두리 (EvadeRimData): 영웅 그림(_sprite) 뒤에서 지금 칸을 금색 실루엣으로
## 둘레 8방향에 조금씩 밀어 그린다 → 앞의 몸이 가운데를 덮어 테두리만 보인다. 2D 구운 칸이든 3D 화면 그림이든 같은 _sprite를 읽는다
## (몸 재질은 건드리지 않음: 3D 먹 셰이더와 겹치지 않게). Player.evaded 때 켜지고, 남은 무적만큼 옅어진다.

const SHADER := preload("res://shaders/silhouette.gdshader")
const DIRS: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
	Vector2(0.707, 0.707), Vector2(-0.707, 0.707), Vector2(0.707, -0.707), Vector2(-0.707, -0.707)]
## 늘 켜진 테두리(HeroData.idle_rim_*)의 방향별 굵기 덜어 내기 (0~1, 마른 붓처럼 고르지 않게, 고정 무늬라 깜빡이지 않음).
const BRUSH: Array[float] = [0.0, 0.7, 0.35, 0.9, 0.15, 0.55, 0.8, 0.3]

var player: Player
var sprite: AnimatedSprite2D
var data: EvadeRimData
var _total: float = 0.0
var _t: float = 0.0
var _last_k: float = 0.0
var _sig: Array = [null]
var _overlap := HeroOverlap.new()  # 큰 적 몸과 겹치면 늘 테두리 자리에 먹 테두리 (OverlapRimData, 12-14)


func _init(p: Player = null, s: AnimatedSprite2D = null) -> void:
	player = p
	sprite = s
	data = load(EvadeRimData.PATH) as EvadeRimData
	if data == null:
		data = EvadeRimData.new()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	material = m
	if player:
		player.evaded.connect(func() -> void: _total = maxf(EvadeInvulnData.time(player.evade_invuln_time), 0.001))


static var _data: EvadeRimData


## 무적 동안 몸 색 (PlayerView).
static func body_tint() -> Color:
	if _data == null:
		_data = load(EvadeRimData.PATH) as EvadeRimData
	return _data.body_tint if _data else Color.WHITE


## 0~1 진하기: 회피 무적 남은 시간 ÷ 전체 (회피로 켜진 무적만, 끝나기 직전 깜빡).
func strength() -> float:
	var braced := player.brace.strength() if player else 0.0  # 벽력돌파 단단해짐: 남은 만큼 (치는 내닫기 중에도)
	if _guard_rim():  # 광개토 가 버티기: 버티는 동안 먹빛 테두리
		braced = 1.0
	if DashLook.is_strike(player):  # 치는 내닫기: 회피 금테 없음 (단단해짐만)
		return braced
	if DashLook.is_evade(player):  # 피하는 내닫기: 대시 동안 금테
		return maxf(player.hero.dash_look.evade_rim, braced)
	braced = maxf(braced, _after_k())
	if player == null or _total <= 0.0:
		return braced
	var left := minf(player.skill_invuln_left(), _total)
	if left <= 0.0:
		_total = 0.0
		return braced
	var k := pow(left / _total, data.fade_power)
	if data.blink_below > 0.0 and left < data.blink_below and int(_t * data.blink_hz) % 2 == 1:
		return 0.0
	return maxf(k, braced)


## 진하기 k로 그릴 때의 색: 단단해짐이 테두리를 그리는 중이고 색이 정해졌으면 그 색
## (ThunderTrailSkill.brace_rim_color), 아니면 회피 금테 색.
func rim_color(k: float) -> Color:
	if player and player.brace.active() and player.brace.color.a > 0.0 and (k <= player.brace.strength() or _guard_rim()):  # 벽력돌파 색이 가 버티기 먹빛보다 먼저
		return player.brace.color
	if _guard_rim():
		return player.hero.swing_guard.rim_color
	if _after_k() >= k and player.skill_invuln_left() <= 0.0:  # 내닫기 끝 무적만: 먹빛 (금테는 스쳐 피함 전용)
		return DashAfterInvulnData.get_default().rim_color
	return data.color


## 내닫기 끝 무적 진하기 (남은 ÷ 전체, 없으면 0).
func _after_k() -> float:
	if player == null or player.dash_after_left <= 0.0 or player.dash_after_total <= 0.0:
		return 0.0
	return player.dash_after_left / player.dash_after_total


## 광개토 가 버티기 테두리를 그릴 때 (SwingGuardData.rim_color 알파 > 0이고 버티는 중).
func _guard_rim() -> bool:
	return player != null and player.hero != null and player.hero.swing_guard != null and player.hero.swing_guard.rim_color.a > 0.0 		and player.swing_braced() and not player.is_invulnerable()  # 무적 동안은 회피 금테 그대로 (피해 줄임이 뜻 없음, 검토 12-08)


func _process(delta: float) -> void:
	if sprite != null and not is_instance_valid(sprite):  # 영웅 그림이 지워지면 같이 (다시 만들 때 새 테두리가 붙는다)
		queue_free()
		return
	_t += delta
	if _overlap.tick(delta, player) or needs_redraw():
		queue_redraw()


## 다시 그릴지: 금테가 켜져 있거나 막 꺼진 틀, 또는 영웅 그림 칸·자리·크기가 바뀐 틀만 (늘 테두리는 칸이 그대로면 그대로 둔다.
## 3D 화면 그림은 같은 텍스처를 가리키므로 다시 그리지 않아도 새 그림이 나온다).
func needs_redraw() -> bool:
	var k := strength()
	var sig: Array = [sprite.animation, sprite.frame, sprite.position, sprite.offset, sprite.scale, sprite.visible] if sprite else []
	var need := k > 0.0 or _last_k > 0.0 or sig != _sig
	_last_k = k
	_sig = sig
	return need


## 늘 켜진 테두리 색 (영웅 자료, 알파 0이면 없음). 큰 적 몸과 겹친 동안은 먹 테두리 (OverlapRimData).
func idle_color() -> Color:
	if _overlap.on and player and player.hero:
		return _overlap.data.color
	return player.hero.idle_rim_color if player and player.hero else Color(0, 0, 0, 0)


func _draw() -> void:
	var k := strength()
	var idle := idle_color()
	if (k <= 0.0 and idle.a <= 0.0) or sprite == null or sprite.sprite_frames == null or not sprite.visible:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var size := tex.get_size()
	var at := sprite.position + sprite.offset - (size * 0.5 if sprite.centered else Vector2.ZERO) * sprite.scale
	if k <= 0.0:  # 회피 금테가 꺼져 있으면 얇은 늘 테두리 (굵기는 방향마다 BRUSH만큼 덜어 냄)
		for i in DIRS.size():
			var px := _overlap.data.width_px if _overlap.on else player.hero.idle_rim_px
			var w := px * (1.0 - player.hero.idle_rim_jitter * BRUSH[i])
			draw_set_transform(at + DIRS[i] * w, 0.0, sprite.scale)
			draw_texture(tex, Vector2.ZERO, idle)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var base := rim_color(k)
	var col := Color(base, base.a * k)
	for d in DIRS:  # 영웅 그림은 8방향 시트라 뒤집지 않는다 (flip_h 안 씀)
		draw_set_transform(at + d * data.width_px, 0.0, sprite.scale)
		draw_texture(tex, Vector2.ZERO, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
