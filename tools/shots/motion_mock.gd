
extends Node
## 조사용 모습 견본 (사용자 12-07 '영웅이 직접 치는' 모션, 합치지 않음): 기술 판정·그림은 그대로 두고 영웅 몸만 바꿔 본다.
## skill_gif가 HH_MOTION에 따라 영웅 아래에 붙인다.
## 반격(counter): a = 순간이동 세 벰 (벰마다 그 쪽 적 앞으로 번쩍, 끝나면 제자리) / b = 제자리 세 번 휘두름 (벰마다 그 쪽을 보고 1·2·3타 동작)
##                c = 분신 (몸은 한 번, 양옆에 먹빛 분신 둘이 2·3번째 벰을 친다)
## 1번 4타(tap): ta = 몸 돌려 베기 (3타 동작 + 몸이 한 바퀴) / tb = 뛰어올라 내리찍기 (뛰기 동작 → 3타) / tc = 파고들어 베기 (가까운 적 앞으로 들어가 2타, 되돌아옴)

var mode := ""
var player: Player
var view: Node2D
var gap := 0.08


func _ready() -> void:
	player = get_parent() as Player
	view = player.get_node("PlayerView")
	(player.get_node("SkillCaster") as SkillCaster).skill_started.connect(_on_started)


func _on_started(slot: SkillCaster.Slot, def: SkillDef) -> void:
	if slot == SkillCaster.Slot.COUNTER and mode in ["a", "b", "c"]:
		gap = (def as CounterSlashSkill).cut_gap if def is CounterSlashSkill else 0.08
		var en := Targeting.nearest(_enemies(), player.global_position, 400.0)
		var dir := (en.global_position - player.global_position).normalized() if en else player.facing
		call("_counter_" + mode, dir, deg_to_rad((def as CounterSlashSkill).cone_deg if def is CounterSlashSkill else 140.0))
	elif slot == SkillCaster.Slot.TAP and mode in ["ta", "tb", "tc"]:
		call("_tap_" + mode.substr(1))


func _enemies() -> Array:
	return player.get_parent().get_node("EnemySpawner").get_children().filter(func(c: Node) -> bool: return c is Enemy)


## 벰 k의 방향 (counter_skill._cut과 같게 좌우로 번갈아 비스듬히 → 가운데).
func _cut_dir(dir: Vector2, half: float, k: int) -> Vector2:
	return dir.rotated([-half * 0.5, half * 0.5, 0.0][k % 3])


func _after(sec: float, f: Callable) -> void:
	TickDelay.after(player.get_parent(), sec, f)


func _swing(anim: String, dir: Vector2, sec: float) -> void:
	FaceTarget.look(player, dir, sec + 0.1)
	view.play_oneshot(anim, sec)


# --- 반격 ---

func _counter_a(dir: Vector2, half: float) -> void:
	var home := player.global_position
	for k in 3:
		_after(gap * 2.0 * k, func() -> void:
			var d := _cut_dir(dir, half, k)
			_ghost(player.global_position, 0.18)  # 떠난 자리에 잔상
			player.global_position = home + d * 120.0
			_swing(["attack", "attack2", "attack3"][k], d, gap * 2.0))
	_after(gap * 6.0 + 0.05, func() -> void:
		_ghost(player.global_position, 0.18)
		player.global_position = home)


func _counter_b(dir: Vector2, half: float) -> void:
	for k in 3:
		_after(gap * k, func() -> void:
			_swing(["attack", "attack2", "attack3"][k], _cut_dir(dir, half, k), gap * 1.6))


func _counter_c(dir: Vector2, half: float) -> void:
	_swing("attack3", dir, 0.3)
	for k in [1, 2]:
		_after(gap * k, func() -> void:
			var d := _cut_dir(dir, half, k - 1)
			_clone(player.global_position + d.rotated(PI * 0.5 * (1 if k == 1 else -1)) * 70.0 + d * 60.0, d,
				"attack2" if k == 1 else "attack3", 0.35))


# --- 1번 4타 (해룡참: 둘레 한 바퀴) ---

func _tap_a() -> void:
	view.play_oneshot("attack3", 0.32)
	for i in 8:  # 몸이 한 바퀴 (8방향을 0.04초씩)
		_after(0.04 * i, func() -> void:
			FaceTarget.look(player, Vector2.from_angle(-PI * 0.5 + TAU * i / 8.0), 0.06))


func _tap_b() -> void:
	view.play_oneshot("jump_leap", 0.12)
	var tw := view.create_tween()
	tw.tween_property(view, "position:y", -40.0, 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(view, "position:y", 0.0, 0.05).set_ease(Tween.EASE_IN)
	_after(0.12, func() -> void: view.play_oneshot("attack3", 0.25, 2))


func _tap_c() -> void:
	var home := player.global_position
	var en := Targeting.nearest(_enemies(), home, 260.0) as Node2D
	var d := (en.global_position - home).normalized() if en else player.facing
	_ghost(home, 0.15)
	player.global_position = home + d * 110.0
	_swing("attack2", d, 0.22)
	_after(0.22, func() -> void:
		player.global_position = home)


# --- 그림 도우미 (영웅 시트 그대로, 먹빛) ---

func _sprite_copy(at: Vector2, anim: String, dir: Vector2, alpha: float) -> AnimatedSprite2D:
	var src: AnimatedSprite2D = view.get("_sprite")
	var s := AnimatedSprite2D.new()
	s.sprite_frames = src.sprite_frames
	s.scale = src.scale
	var sheet: SpriteSheetSet = view.get("_sheet")
	var name := StringName("%s_%d" % [anim, sheet.dir_index(dir)])
	s.global_position = at + src.position
	s.modulate = Color(0.12, 0.14, 0.2, alpha)
	player.get_parent().add_child(s)
	if s.sprite_frames.has_animation(name):
		s.play(name)
	return s


func _ghost(at: Vector2, sec: float) -> void:
	var src: AnimatedSprite2D = view.get("_sprite")
	var s := AnimatedSprite2D.new()
	s.sprite_frames = src.sprite_frames
	s.animation = src.animation
	s.frame = src.frame
	s.scale = src.scale
	s.global_position = at + src.position
	s.modulate = Color(0.12, 0.14, 0.2, 0.55)
	player.get_parent().add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, sec)
	tw.tween_callback(s.queue_free)


func _clone(at: Vector2, dir: Vector2, anim: String, sec: float) -> void:
	var s := _sprite_copy(at, anim, dir, 0.8)
	s.modulate = Color(0.55, 0.85, 1.25, 0.8)  # 물빛 분신 (먹빛은 그림자 덩어리로 보였다)
	s.z_index = 5
	var tw := s.create_tween()
	tw.tween_interval(sec * 0.6)
	tw.tween_property(s, "modulate:a", 0.0, sec * 0.4)
	tw.tween_callback(s.queue_free)
