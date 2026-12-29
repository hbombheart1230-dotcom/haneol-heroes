class_name BossBarView
extends Control
## 우두머리 체력 띠만 그리는 HUD 층 (Hud가 자식으로 붙인다). 우두머리를 칠 때마다 체력이 바뀌는데, 띠가 Hud 안에 있으면
## 그때마다 Hud 전체(영웅 묶음·내닫기·기술 단추·물결 줄, PC 디버그 다시 그리기당 ~0.6ms)를 다시 그려야 했다.
## 따로 두면 띠(~0.14ms)만 다시 그린다 (build/plan 노트 stutter_ongoing_12-04).
## 다시 그리는 때는 전과 같다: 우두머리 체력·전환 무적이 바뀌면 바로, Hud가 매 틀 그리는 연출 중(_animating)이면 매 틀, 그 밖엔 초당 20번.
## (전에 Hud의 다른 값—처치 수·영웅 체력 등—이 바뀔 때 띠도 덩달아 다시 그려지던 것만 없다: 그때 띠는 20번 간격 그대로.)
## show_behind_parent: Hud 그림보다 먼저 그린다. 띠는 위쪽 가운데라 Hud의 다른 그림과 겹치지 않는다 (물결 줄·알림 띠·결과 화면은 전처럼 띠 위).

const CHIP_DELAY := 0.45
const CHIP_SPEED := 0.6

const FADE := 5.0  ## 등장 그림에 비켰다 들어오는 빠르기 (초당)

var hud: Hud
## 방금 깎인 자국 (비율): CHIP_DELAY초 뒤 CHIP_SPEED/초로 따라 내려간다.
var chip: float = 1.0
var _chip_wait: float = 0.0
var _owner_id := 0  # 지금 띠의 주인: 바뀌면 자국은 새 주인의 값에서 시작
var _pace := RedrawPace.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var b := hud.boss() if hud else null
	_tick_chip(b, delta)
	var bb := hud.get_node_or_null(^"../BossBanner") as BossBanner if hud else null
	modulate.a = move_toward(modulate.a, 0.0 if bb and bb.card and bb.card.covers_bar() else 1.0, delta / maxf(Engine.time_scale, 0.001) * FADE)
	var many := BossBarRows.bosses(get_tree()) if b else ([] as Array[Enemy])
	var key := BossBarRows.key(many) if many.size() > 1 else [b.health.current if b else -1, b != null and b.phase_invuln > 0.0, BossBreakBar.redraw_key(b)]
	if _pace.due(delta, key, hud != null and hud.animating()):
		queue_redraw()


func _tick_chip(b: Enemy, delta: float) -> void:
	var pct := b.health.percent() if b else 1.0
	var id := b.get_instance_id() if b else 0
	if id != _owner_id:
		if _owner_id != 0:
			chip = pct
			_chip_wait = CHIP_DELAY
		_owner_id = id
		queue_redraw()
	if chip <= pct:
		chip = pct
		_chip_wait = CHIP_DELAY
	elif _chip_wait > 0.0:
		_chip_wait -= delta
	else:
		chip = move_toward(chip, pct, CHIP_SPEED * delta)


func _draw() -> void:
	if hud == null or hud.state == null:
		return
	var b := hud.boss()
	var many := BossBarRows.bosses(get_tree()) if b else ([] as Array[Enemy])
	if many.size() > 1:  # 대장 둘: 대장마다 얇은 줄 하나씩
		BossBarRows.draw(self, many, hud.size.x, BossBarDrawer.TOP_FREE.x, hud.boss_bar_right)
	elif b:
		BossBarDrawer.draw(self, b, chip, hud.size.x, BossBarDrawer.TOP_FREE.y, BossBarDrawer.TOP_FREE.x, hud.boss_bar_right)  # 단계 눈금·자국·전환 무적
