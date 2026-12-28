class_name TickDelay
extends Node
## 싸움 결과에 닿는 '몇 초 뒤 한 번': SceneTree.create_timer 대신 물리 틱으로 센다 (sim_parity_12-03 2절 #2·#5).
## 판 시각을 손으로 굴리는 시뮬에서는 SceneTree 타이머가 판 동안 안 돈다 → 순신 겹물결·만주 벽꽝 묶음이 시뮬에서 사라졌다.
## 게임: 부모와 같이 멈추고(일시 정지) 물리 틱으로 돈다 (create_timer(t, false)와 같음). 시뮬: SimWorld가 무리 GROUP을 틱마다 굴린다.
## 부모가 사라지면 함께 사라진다 (부르기도 없음).

const GROUP := &"tick_delay"
const HELD := &"held_fight"  # hold가 멈추게 한 것의 표

var time := 0.0
var done: Callable
var _t := 0.0


## parent 아래에 붙여 time초 뒤 fn을 한 번 부른다. parent가 트리 밖이면 아무것도 안 하고 null.
static func after(parent: Node, time_sec: float, fn: Callable) -> TickDelay:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var d := TickDelay.new()
	d.time = maxf(time_sec, 0.0001)  # 0초도 다음 틱에 한 번 (create_timer(0)처럼)
	d.done = fn
	d.add_to_group(GROUP)
	hold(d, parent)
	parent.add_child(d)
	return d


## 싸우는 것(장판·탄·늦은 타·분신·동료)을 parent 아래 놓기 전에: 패 고르기·설정으로 멈춘 동안 함께 멈추고 풀리면 이어진다 (34).
## Main은 결과 화면의 누름을 받으려고 늘 돌고(ALWAYS), 멈추게 해 둔 것은 판 시작 때의 자식뿐이라 나중에 놓인 것은 멈춤에도 돌고 쳤다.
## 스스로 정한 것(멈춤 중에도 도는 연출)과 멈추는 부모 아래의 것은 그대로 둔다.
static func hold(n: Node, parent: Node) -> void:
	if n.process_mode == Node.PROCESS_MODE_INHERIT and parent.process_mode == Node.PROCESS_MODE_ALWAYS:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
		n.set_meta(HELD, true)


## 결과 화면으로 멈춘 순간: 다시 이어질 일이 없는 기술 그림(놓인 것 + 효과 층)만 sec초에 옅어진다. 싸움은 멈춘 그대로라 치지 않는다. 영웅 몸(고른 영웅·동료)은 그대로.
static func fade_held(main: Node, sec: float = 0.25) -> void:
	var tw: Tween = null
	for n in main.get_children():
		if n is Node2D and not n is Player and (n is FxLayer or n.has_meta(HELD)):
			if tw == null:
				tw = main.create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale()
			tw.tween_property(n, "modulate:a", 0.0, sec)


func _physics_process(delta: float) -> void:
	tick(delta)


## 한 틱 (시뮬이 직접 부른다). 이미 불렀으면 아무것도 안 함 (지우기는 프레임 끝이라 그 사이 또 불려도 한 번만).
func tick(delta: float) -> void:
	if _t >= time:
		return
	_t += delta
	if _t >= time:
		set_physics_process(false)
		remove_from_group(GROUP)
		if done.is_valid():
			done.call()
		queue_free()
