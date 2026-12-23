extends RefCounted
## 벤치 전용 (초충도 끊김 12-14): 판마다 물결·우두머리 구간별 프레임 수·시간·느린 수를 모아 logcat 한 줄씩 찍는다.
## FrameLog는 느린 프레임만 적어 구간 길이(초)를 몰랐다 → '느린 수'가 싸움 길이에 따라 늘었는지 프레임이 비싸졌는지 못 갈랐다.
## 줄: [benchseg] <판 번호> <전장> w<물결> b<우두머리 0/1> frames <n> sec <초> avg <ms> p95 <ms> slow50 <n> slow33 <n> per_min50 <분당>
## 판 밖(고르기 화면·멈춤·판 끝)은 FrameLog와 같이 빼고, 그 다음 프레임 길이에도 넣지 않는다.
## 게임 코드는 건드리지 않는다 (BenchLoop만 부른다).

const BenchSplit := preload("res://tools/bench/bench_split.gd")

var tree: SceneTree
## 프레임 시간 나눠 재기 (bench.cfg split=1일 때만, BenchSplit — 감시 노드·우선순위를 바꿔 조금 무겁다).
var split: RefCounted
## 광폭 기운을 잴 때만 (bench.cfg aura=): 우두머리 칸을 b1 광폭 전 · b2 무적 껍질 · b3 광폭으로 나눈다.
var frenzy_cut := false
var _last := 0
var _t0 := 0
var _seg := {}  # 열쇠 "w%d b%d" → PackedFloat32Array 대신 Array (값 복사 피함): [frames, sum_ms, slow50, slow33, ms 목록]


func _init(t: SceneTree, with_split: bool = false) -> void:
	tree = t
	if with_split:
		split = BenchSplit.new(t)
	tree.process_frame.connect(_on_frame)


func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	var m: Node = tree.current_scene
	var playing: bool = m != null and ("state" in m) and m.state != null and m.state.is_playing() \
		and not bool(m.get("waiting_pick")) and not tree.paused and ("spawner" in m) and m.spawner != null
	if not playing:
		if split:
			split.call("cut", false, 0.0, 0.0, 0, 0, 0, false)
		_last = 0
		return
	if _t0 == 0:
		_t0 = now
	if _last > 0:
		var ms := (now - _last) / 1000.0
		var sp = m.spawner
		var key := "w%d b%d" % [sp.waves.index + 1 if sp.waves else 0, boss_part(tree.get_nodes_in_group(Enemy.BOSS_GROUP), frenzy_cut)]
		var s: Array = _seg.get_or_add(key, [0, 0.0, 0, 0, []])
		s[0] += 1
		s[1] += ms
		s[2] += int(ms > 50.0)
		s[3] += int(ms > 33.4)
		(s[4] as Array).append(ms)
		if split:
			split.call("cut", true, (now - _t0) / 1e6, ms, sp.alive_count(), 0, 0, not key.ends_with("b0"))
	elif split:
		split.call("cut", false, 0.0, 0.0, 0, 0, 0, false)
	_last = now


## 0 우두머리 없음 · 1 있음 (cut이면 1 광폭 전 · 2 무적 껍질 · 3 광폭).
static func boss_part(bosses: Array, cut: bool) -> int:
	if bosses.is_empty():
		return 0
	var e := bosses[0] as Enemy
	if not cut or e == null:
		return 1
	if FrenzyAuraFx.guarded(e):
		return 2
	return 3 if BossFrenzy.on(e) else 1


## 판 하나가 끝났을 때 (BenchLoop._run): 구간별 줄을 찍고 비운다. base가 있으면 나눠 잰 것을 base_split.csv·_drawby.csv로.
func flush(run: int, stage: String, base: String = "") -> void:
	if split:
		if base != "":
			split.call("write", base, "stage=%s run=%d" % [stage, run])
		split.call("reset")
	_t0 = 0
	var keys := _seg.keys()
	keys.sort()
	for k in keys:
		print(line(run, stage, k, _seg[k]))
	_seg.clear()
	_last = 0


static func line(run: int, stage: String, key: String, s: Array) -> String:
	var n: int = s[0]
	var ms: Array = (s[4] as Array).duplicate()
	ms.sort()
	var sec: float = s[1] / 1000.0
	return "[benchseg] %d %s %s frames %d sec %.1f avg %.1f p95 %.1f slow50 %d slow33 %d per_min50 %.1f" % [run, stage, key, n, sec,
		s[1] / maxi(n, 1), ms[int(n * 0.95)] if n > 0 else 0.0, s[2], s[3], s[2] * 60.0 / sec if sec > 0.0 else 0.0]
