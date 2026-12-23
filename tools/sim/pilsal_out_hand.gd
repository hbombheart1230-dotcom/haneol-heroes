extends RefCounted
## 굳은 필살 범위에서 빠져나가는 손 (pilsal_accident의 out). HH_ACC_TRACE=1이면 굳은 뒤 자취도 남긴다.

var said := ""
var trace := ""
var trace_at := -1.0
var _locked_at := -1.0
var _dashed_out := false
var _out_from := Vector2.ZERO


## 굳은 범위에서 빠져나가는 손: 굳고 0.25초 뒤 가장 트인 살 곳(pilsal_range_outs, 없는 옛 모양은 대장 반대쪽)으로 내닫기 한 번 + 걷기.
func go(e: Enemy, p: Player) -> bool:
	if not e.has_meta(&"pilsal_range_locked"):
		_locked_at = -1.0
		return false
	var now := EnemyAttack.now_sec()
	if _locked_at < 0.0:
		_locked_at = now
		_dashed_out = false
	p.set_move_input(Vector2.ZERO)
	if _log(e, p, now):
		return true
	if now - _locked_at < 0.25:
		_out_from = p.global_position
		return true
	var outs: PackedVector2Array = e.get_meta(&"pilsal_range_outs", PackedVector2Array())
	var way := (p.global_position - e.global_position).normalized()
	if int(e.get(&"data").boss_feel.frame.pilsal_range_kind) == 2:
		way = way.orthogonal()
	if not outs.is_empty():
		way = outs[0].normalized()
	p.set_move_input(way)
	if not _dashed_out and p.request_dash(way):
		_dashed_out = true
	said = "내달음 %s 남은 내닫기 %s 간 거리 %.0f / 살 곳 %.0f 묶임 %s 고른 쪽 %s" % [_dashed_out, p.dash.charges if p.dash else -1, (p.global_position - _out_from).dot(way), outs[0].length() if not outs.is_empty() else 0.0, p.hinder.move_locked() if p.hinder.has_method(&"move_locked") else "?", Vector2i(way * 100.0)]
	return true


## 굳은 뒤 자취: 0.05초마다 가운데에서 살 곳 쪽·옆으로 간 거리와 묶임 (못 나간 까닭 찾기, HH_ACC_TRACE=1). 늘 false.
func _log(e: Enemy, p: Player, now: float) -> bool:
	if OS.get_environment("HH_ACC_TRACE") != "1" or not e.has_meta(&"pilsal_range_center"):
		return false
	if now == _locked_at:
		trace = ""
		trace_at = -1.0
	if now - trace_at >= 0.05:
		trace_at = now
		var d: Vector2 = p.global_position - (e.get_meta(&"pilsal_range_center") as Vector2)
		var way: Vector2 = e.get_meta(&"pilsal_range_dir")
		trace += " %.2f:%d/%d%s%s%s%s" % [now - _locked_at, d.dot(way), d.dot(way.orthogonal()), "D" if p.is_dashing() else "", "K" if p.knock.active() else "",
			"P" if p.cc_guard.pulling() else "", "x%d" % p.dash.charges if p.dash else ""]
	return false
