class_name BossFall
extends EnemyDeathPose
## 대장이 쓰러지는 순간 (BossFallData, 12-24 점수표 '몸이 사라지고 글 띠만'): 3D 몸이 있는 우두머리는 이 길로.
## 기록상 살아남은 장수(defeat_retreat, '적장 퇴각')는 무릎을 꿇고 원소에 싸여 사라지고, 나머지 여덟은 지금 있는 쓰러짐과 흩어짐 그대로 — 하얀 화면과 글 띠만 치워 몸이 보이게.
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


func _process(_delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	var s := BossFallData.get_default().at((GameTime.now_ms() - _start_ms) / 1000.0, _k)
	if s.z > 0.0 and not _let_go:
		_let_go = true
		if _kneel.x >= 0.0:
			BossRelease.play(enemy, (_rig.data as Live3DHeroData).wide_view)
		else:
			Feedback.enemy_dissolved(enemy)  # 쓰러진 대장은 지금 게임의 흩어짐 그대로
	_apply(s.x, s.y)
	if (GameTime.now_ms() - _start_ms) / 1000.0 >= BossFallData.get_default().end() * _k:  # 몸이 사라진 뒤 남은 기운까지
		enemy.queue_free()


func _apply(fall: float, fade: float) -> void:
	if _kneel.x < 0.0:
		super(fall, fade)
	else:
		_rig.play_body(BreakSlump.KEY, false, lerpf(_kneel.x, _kneel.y, ease(fall, 0.6)), 0.0)
	if enemy.sprite:
		enemy.sprite.modulate.a = 1.0 - fade * fade
