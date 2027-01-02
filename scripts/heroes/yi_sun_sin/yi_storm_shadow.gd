class_name YiStormShadow
extends Node2D
## 칼바람 그림자 (그림만, YiStormRun.leave): 영웅이 떠난 뒤 시전 자리에서 남은 벰을 영웅과 같은 박자·자리(BodyMotionData BLINK)로 이어 가고,
## 막타를 친 뒤 붓결로 흩어진다. 칼줄·막타 획·피해는 BladeStormSkill이 그대로 낸다.
## 몸 꼴은 영웅 잔상(DashLookFx)과 같은 구운 벰 칸 — 판 시작에 이미 읽어 둔 것 (HeroGhostAnims) — 을 먹 셰이더(ink_shadow)로 칠한다.
## 3D 영웅의 두 번째 화면(SubViewport)을 띄우지 않으려고. 그리기 호출 1, 자세가 바뀐 직후 2.

const GROUP := &"yi_storm_shadow"
const SHADER := preload("res://shaders/ink_shadow.gdshader")

static var _mat: ShaderMaterial

var data: YiStormShadowData
var player_view: PlayerView
var sheet: SpriteSheetSet
var motion: BodyMotionData
var dirs: Array[Vector2] = []
var dir := Vector2.UP
var total := 1.0
var lead := 0.05
var pull_at := -1.0  ## >= 0: 영웅과 같은 새 박자 (휘두름 수 + 이 때부터 당김)
var wind_at := -1.0  ## 막타 자세를 잡는 때 (환영검기: 칼질이 이어지는 동안 당김에서 멈추지 않고 벤다, 사용자 01-02)
var sweep := Vector2.ZERO  ## 막타 획의 [반각(rad), 훑는 초]: 0이면 옛 막타 자세 (data.final_anim)
var face_aim := false  ## 몸이 늘 겨눈 쪽을 본다 (새 붓획 초승달 칼바람)
var t := 0.0
## 그만둔 시각 (-1 = 아직): 그때 자세로 멈춰 빨리 흩어진다.
var _cut := -1.0
var _scale := Vector2.ONE
var _offset := Vector2.ZERO
## 지금 벰 번호와 앞 벰의 마지막 자세 [그림, 자리], 바뀐 뒤 지난 시간.
var _beat := -1
var _now: Array = []
var _prev: Array = []
var _since := 0.0


## 영웅 바로 아래 층에 하나 남긴다. 그림 자료·영웅 그림이 없으면 null (시뮬).
static func spawn(run: YiStormRun) -> YiStormShadow:
	var look := run.skill.look
	var view := BodyMotion.view_of(run.player)
	if look == null or look.shadow == null or look.body_motion == null or look.body_motion.anims.is_empty() or view == null \
			or run.player.hero == null or run.player.hero.sprite_sheet == null or run.player.get_parent() == null:
		return null
	var h := run.player.hero
	var s := YiStormShadow.new()
	s.data = look.shadow
	s.player_view = view
	s.sheet = h.sprite_sheet
	s.motion = YiFinalWave.motion(run.skill, run.total)
	s.dir = run.dir.normalized()
	s.total = run.total
	s.lead = run.skill.cast_lead
	s.face_aim = false  # 몸은 옮겨 가는 쪽을 본다 (29처럼)
	var new_beat := not run.skill.is_line() and look.crescent != null and look.crescent.tex_stroke and look.body_motion.pull_lead > 0.0
	s.dirs = BladeStormFx.body_dirs(run.skill, look.body_motion, run.dir, run.total)
	if new_beat:  # 영웅 몸과 같은 박자: 줄 수만큼 휘두르고 마지막은 당김
		s.dirs = YiStormRows.swing_dirs(s.dirs, YiCrescentFx.swings(run.skill, run.total))
		s.dirs.append(run.dir)
		s.pull_at = maxf(YiCrescentFx.pull_at(run.skill, run.total), float(s.dirs.size() - 2) * s.motion.blink_step + YiCrescentFx.SWING_END)
		if sheet_has(s.sheet, s.motion.pull_sheet):
			s.sweep = Vector2(YiFinalWave.sweep_half(run.skill), look.sweep_time)
		s.wind_at = s.pull_at
		if YiStormBurst.of(run.skill) and s.sweep.x > 0.0:
			s._keep_slashing(YiStormBurst.of(run.skill).shadow_wind)
	s.t = run.elapsed
	s._scale = Vector2.ONE * h.sprite_scale * _live_ratio(view, h.sprite_sheet)
	s._offset = h.sprite_offset
	s.material = _material(look.shadow)
	s.z_index = view.z_index  # 기술 그림 위로 올라와 베던 영웅과 같은 층
	s.add_to_group(GROUP)
	var parent := run.player.get_parent()
	TickDelay.hold(s, parent)
	parent.add_child(s)
	parent.move_child(s, run.player.get_index())  # 적 위, 영웅 아래
	s.global_position = run.center
	s._pose()
	return s


## 막타 획이 돌기 직전까지 같은 박자로 벰을 잇는다 (전에는 당김 0.25초 동안 한 자세로 서 있었다).
func _keep_slashing(wind: float) -> void:
	wind_at = maxf(total - sweep.y * 0.5 - wind, pull_at)
	var n := dirs.size() - 1
	for k in range(n, ceili(wind_at / maxf(motion.blink_step, 0.001))):
		dirs.insert(k, dirs[k - 3] if k >= 3 else dirs[k % n])


## 3D 화면 판과 구운 칸의 크기 비 (DashLookFx._baked_frame과 같은 셈). 2D 영웅은 1.
static func _live_ratio(view: PlayerView, sh: SpriteSheetSet) -> float:
	var sp := view._sprite
	var tex := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame) if sp and sp.sprite_frames else null
	return Live3DHeroData.still_px(view, tex) / maxf(sh.frame_size, 1.0) if tex is ViewportTexture else 1.0


static func _material(d: YiStormShadowData) -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	for k: StringName in [&"deep", &"wash", &"rim", &"rim_px", &"detail", &"blade", &"edge_px", &"fray", &"stroke"]:
		_mat.set_shader_parameter(k, d.get(k))
	return _mat


## 남은 칼을 버리고 빨리 흩어진다.
func vanish() -> void:
	if _cut < 0.0 and not is_fading():
		_cut = t


## 베기를 끝내고 흩어지는 중인지.
func is_fading() -> bool:
	return _cut >= 0.0 or t >= total + data.hold


func _process(delta: float) -> void:
	t += delta
	_since += delta
	if fade() >= 1.0:
		queue_free()
		return
	if not is_fading():
		_pose()
	queue_redraw()


## 흩어진 몫 0~1.
func fade() -> float:
	if _cut >= 0.0:
		return clampf((t - _cut) / maxf(data.vanish, 0.001), 0.0, 1.0)
	return clampf((t - total - data.hold) / maxf(data.dissolve, 0.001), 0.0, 1.0)


static func sheet_has(sh: SpriteSheetSet, anim: StringName) -> bool:
	return anim != &"" and sh.has_anim(String(anim))


## 막타 획의 각 want에 칼이 가장 가까운 칸 [쪽, 칸]. 비슷하면 몸이 face 쪽에 가까운 것 (몸이 이리저리 튀지 않게).
static func swing_cell(deg: PackedFloat32Array, want: float, face: float) -> Vector2i:
	var best := Vector2i(0, 2)
	var cost := INF
	for i in deg.size():
		if i % 6 < 2:
			continue
		var c := absf(angle_difference(deg_to_rad(deg[i]), want)) + 0.25 * absf(angle_difference(TAU * (i / 6) / 8.0, face))
		if c < cost:
			cost = c
			best = Vector2i(i / 6, i % 6)
	return best


## 시각 at의 [벰 번호, 동작, 칸, 보는 쪽, 자리]: 벰마다 영웅 몸(BodyMotion.blink)과 같은 동작·쪽·자리, 끝은 막타가 total에 닿는 자세.
func pose_at(at: float) -> Array:
	var n := dirs.size()
	if sweep.x > 0.0 and at >= wind_at:  # 막타: 몸(YiBladeTurn)과 같은 가로 베기, 획이 도는 각 그대로
		var u := clampf((at - total) / maxf(sweep.y, 0.001) + 0.5, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		var want := dir.angle() + lerpf(-sweep.x, sweep.x, e)
		var cell := swing_cell(data.swing_deg, want, want + lerpf(2.0, 0.3, e))
		return [n - 1, String(motion.pull_sheet), cell.y, Vector2.from_angle(TAU * cell.x / 8.0), dirs[n - 1] * maxf(motion.pull_px, 0.0)]
	if sweep.x <= 0.0 and at >= total - data.final_lead:
		var anim := String(data.final_anim)
		var f := sheet.strike_frame(anim) + floori((at - total) * _fps(anim))
		var out := 1.0 - pow(1.0 - clampf((at - total + data.final_lead) / maxf(data.final_lead, 0.001), 0.0, 1.0), 2.0)
		return [n, anim, clampi(f, 0, sheet.frame_count(anim) - 1), dir, dir * data.final_px * out]
	if pull_at >= 0.0 and at >= maxf(pull_at, wind_at):  # 당김: 끝 동작을 0번 칸부터
		var pa := String(motion.anims[motion.anims.size() - 1])
		return [n - 1, pa, clampi(floori((at - pull_at) * _fps(pa)), 0, sheet.frame_count(pa) - 1), dir, dirs[n - 1] * motion.blink_px]
	var k := clampi(floori(at / maxf(motion.blink_step, 0.001)), 0, n - 1 - (1 if pull_at >= 0.0 else 0))
	var a := String(motion.anims[k % motion.anims.size()])
	var from := BodyMotion.beat_from(player_view, motion, k, a, lead) if is_instance_valid(player_view) else 0
	var fr := from + floori((at - motion.blink_step * k) * _fps(a) * motion.blink_speed)
	return [k, a, clampi(fr, 0, sheet.frame_count(a) - 1), dir if face_aim else dirs[k], dirs[k] * motion.blink_px]  # 자리는 벰마다, 보는 쪽은 (새 초승달 칼바람) 늘 겨눈 쪽


func _fps(anim: String) -> float:
	return sheet.fps[sheet.anim_names.find(anim)] if sheet.has_anim(anim) else 12.0


func _pose() -> void:
	var p := pose_at(t)
	var tex := sheet.frame_texture(p[1], sheet.dir_index(p[3]), p[2])
	if tex == null:
		return
	if int(p[0]) != _beat:
		if _beat >= 0 and not _now.is_empty():
			_prev = _now
			_since = 0.0
			_streak(_now[1], p[4])
		_beat = p[0]
	_now = [tex, p[4]]


## 번쩍 옮겨 간 길 붓 자국 (영웅이 서서 벨 때와 같은 띠).
func _streak(from: Vector2, to: Vector2) -> void:
	if motion.streak_on and motion.streak_tex and from.distance_squared_to(to) > 1.0:
		Feedback.vfx_strip(motion.streak_tex, global_position + from, global_position + to, motion.streak_width, motion.streak_time,
			motion.streak_time * 0.3)


func _draw() -> void:
	var gone := fade()
	if not _prev.is_empty() and _since < data.trail_life:
		_stamp(_prev, data.trail_alpha * (1.0 - _since / data.trail_life) * (1.0 - gone), Vector2.ZERO)
	if not _now.is_empty():
		_stamp(_now, 1.0 - gone, data.stroke.normalized() * data.drift_px * gone)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 자세 하나 (life = 남은 몫: 셰이더가 붓결로 갉는다).
func _stamp(p: Array, life: float, drift: Vector2) -> void:
	var tex := p[0] as Texture2D
	draw_set_transform((p[1] as Vector2) + _offset + drift - tex.get_size() * 0.5 * _scale, 0.0, _scale)
	draw_texture(tex, Vector2.ZERO, Color(1.0, 1.0, 1.0, life))
