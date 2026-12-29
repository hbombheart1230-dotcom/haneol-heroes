class_name BossFall
extends EnemyDeathPose
## 대장이 쓰러지는 순간 (BossFallData, 12-24 점수표 '몸이 사라지고 글 띠만'): 3D 몸이 있는 우두머리는 이 길로.
## 기록상 살아남은 장수(defeat_retreat, '적장 퇴각')는 무릎을 꿇고 원소에 싸여 사라지고, 나머지 여덟은 지금 있는 쓰러짐 그대로 — 하얀 화면과 글 띠만 치워 몸이 보이게.
## 중간 우두머리·정예(is_boss 아님)는 이 길이 아니다: 판을 멈추지도 화면을 옮기지도 않는다.
## 죽는 순간의 일(killed 신호·처치 연출·승리)은 EnemyDeathPose처럼 그대로 그 순간에 — 몸만 남는다.

var _k := 1.0
var _kneel := Vector2(-1.0, -1.0)  # "groggy" 동작의 선 시각 → 꿇은 시각 (물러나는 장수)
var _let_go := false


## 시작했으면 true. 시뮬(GameTime.clock)과 3D 몸이 없는 우두머리는 예전 길.
static func start(e: Enemy) -> bool:
	if GameTime.clock.is_valid() or e == null or e.data == null or not e.data.is_boss or e.data.boss_feel == null:
		return false
	var rig := EnemySprite3D.rig_of(e)
	if rig == null:
		return false
	var d: Live3DHeroData = rig.data
	var key := BreakSlump.KEY if e.data.defeat_retreat else ANIM
	var c := d.clip(key)
	if c.is_empty() or not rig.has_anim(key):
		return false
	var p := BossFall.new()
	p.name = "BossFall"
	p.enemy = e
	p._rig = rig
	p._k = minf(e.data.boss_feel.finale_time / BossFallData.get_default().full, 1.0)
	if e.data.defeat_retreat:
		p._kneel = Vector2(float(c.get("from", 0.0)), float(c.get("hold", 0.8)))
	else:
		p._clip_len = maxf(float(c.get("end", 0.0)) - float(c.get("start", 0.0)), 0.0)
	p._start_ms = GameTime.now_ms()
	e.set_meta(META, p)
	e.add_child(p)
	p._still(e)
	return true


static func on(e: Enemy) -> BossFall:
	return MetaRef.live(e, META) as BossFall if e else null


## 순수: 이 높이(그림 UV) 아래는 안 그린다. 넓힌 칸(wide)에서 몸이 있는 띠를 발에서 머리로.
static func wipe(fade: float, wide: float) -> float:
	var half := 0.46 / maxf(wide, 0.1)
	return lerpf(0.5 + half, 0.5 - half, clampf(fade, 0.0, 1.0))


## 쓰러진 몸이 사라지기 시작한 뒤 seconds초에 걸쳐 0 → 1 (몸과 함께 물러나는 것: 고정 거대형의 뱃전).
func after_rest(seconds: float) -> float:
	var d := BossFallData.get_default()
	return clampf(((GameTime.now_ms() - _start_ms) / 1000.0 / maxf(_k, 0.01) - d.hush - d.fall - d.rest) / maxf(seconds, 0.01), 0.0, 1.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	var s := BossFallData.get_default().at((GameTime.now_ms() - _start_ms) / 1000.0, _k)
	if s.z > 0.0 and not _let_go:
		_let_go = true
		if _kneel.x >= 0.0:
			BossRelease.play(enemy, (_rig.data as Live3DHeroData).wide_view)
		else:
			BossRelease.specks(enemy)
	_apply(s.x, s.y)
	if (GameTime.now_ms() - _start_ms) / 1000.0 >= BossFallData.get_default().end() * _k:  # 몸이 사라진 뒤 남은 기운까지
		enemy.queue_free()


func _apply(fall: float, fade: float) -> void:
	if _kneel.x < 0.0:
		super(fall, fade)
	else:
		_rig.play_body(BreakSlump.KEY, false, lerpf(_kneel.x, _kneel.y, ease(fall, 0.6)), 0.0)
	if enemy.sprite:  # 비치지 않고 발쪽부터 붓 자국처럼 지워진다 (적은 불투명, 뒤의 영웅이 유령처럼 비치지 않게)
		enemy.sprite.modulate.a = 1.0 if fade < 1.0 else 0.0
		var m := enemy.sprite.material as ShaderMaterial
		if m and fade > 0.0:
			m.set_shader_parameter(&"water_uv", wipe(fade, (_rig.data as Live3DHeroData).wide_view))
