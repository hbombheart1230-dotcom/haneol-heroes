class_name TellFloor
extends Node2D
## 졸병 예고의 바닥 채움과 빈틈 소용돌이만 따로 떼어 그린다 (끊김 12-29: 이 둘이 매 틱 바뀐다고 그림자·이름·막대까지 매 틱 다시 그렸다).
## 몸 뒤 자식 (show_behind_parent)이라 겹치는 차례는 예전과 같다: 채움 → 그림자 → 몸. 적(Enemy._draw)은 그 그림이 바뀐 때만 다시 그린다.
## 대장·중장·정예·둘레 힘이 있는 적·숨은 몸은 예전 길 그대로 (Enemy가 매 틱 통째로).

var enemy: Enemy
var held := false  # 마지막 몸 그림이 채움을 이 층에 맡겼나 (아니면 몸이 그린다)
var _look := 0.0  # 그때 그림자가 본 값: 그림 크기·공중·바위·기절
var _air := Vector2.ONE
var _up := false
var _stun := false
var painted := false  # 지금 이 층에 그림이 있을 수 있나


## 적이 다 차려진 뒤 한 번 (Enemy._ready).
static func attach(e: Enemy) -> void:
	if not TelegraphOverlap.is_grunt(e) or e.sprite == null or e.data.aura != null or BossInk.tier(e.data) > 0:
		return
	var f := TellFloor.new()
	f.name = "TellFloor"
	f.enemy = e
	f.show_behind_parent = true
	e.add_child(f)
	e.move_child(f, 0)  # 몸 뒤 그림들 가운데 맨 밑 (예전: 적이 직접 그림)
	e.tell_floor = f


## 이 층이 채움을 맡나.
static func on(e: Enemy) -> bool:
	return e.tell_floor != null and e.sprite != null and e.affix == null and (e.poise == null or e.poise.armor_max <= 0.0) \
		and not EnemyLeap.is_hidden(e)


## 매 틱 다시 그리던 자리들이 부른다: 몸 그림이 바뀌었으면 통째로, 아니면 이 층만, 둘 다 그대로면 아무것도.
static func touch(e: Enemy) -> void:
	var f := e.tell_floor
	if f == null or not f.held or e._stun_left > 0.0 or f._stun or not on(e) or not f._same_body():  # 기절 고리는 늘 돈다
		e.queue_redraw()
		return
	f.refresh()


## 몸을 그릴 때 (Enemy._draw 맨 앞): 그린 값을 적고 이 층도 같은 틀에 다시.
static func body_drawn(e: Enemy) -> void:
	var f := e.tell_floor
	if f == null:
		return
	f.held = on(e)
	f._look = EnemySprite.look(e)
	f._air = AirLook.shadow(e)
	f._up = RisingRockFx.raised(e) > 0.0
	f._stun = e._stun_left > 0.0
	f.painted = f._paints()
	f.queue_redraw()


## 지금 이 층이 그리고 있나 (EnemyArt: 그러면 몸은 채움을 그리지 않는다).
static func holds(e: Enemy) -> bool:
	return e.tell_floor != null and e.tell_floor.held


## 그릴 것이 있거나 지울 것이 있을 때만.
func refresh() -> void:
	var now := _paints()
	if now or painted:
		queue_redraw()
	painted = now


## 그리기 프레임마다 (TelegraphRim._process): 적이 틱을 돈 뒤 영웅이 멀어져 채움이 바닥으로 돌아온 틀을 놓치지 않게.
func late() -> void:
	if held and not painted and _paints():
		painted = true
		queue_redraw()


## 몸 그림(그림자)이 지난번 그대로인가. 이름·변종·갑옷 막대가 있는 적은 attach·on이 뺀다.
func _same_body() -> bool:
	return EnemySprite.look(enemy) == _look and _up == (RisingRockFx.raised(enemy) > 0.0) and AirLook.shadow(enemy) == _air


## 채움이나 소용돌이가 있을 수 있나 (없다고 하면 정말 아무것도 안 그린다: EnemyArt.floor_part와 같은 갈래).
func _paints() -> bool:
	var a := enemy.attack
	if a == null or a.state == EnemyAttack.State.READY:
		return false
	if a.state != EnemyAttack.State.WINDUP:
		return true  # 빈틈 소용돌이
	return a.data.kind != EnemyAttackData.Kind.SHOOT and EnemyArt.floor_shown(a, false) and not EnemyArt.fill_on_top(enemy)


func _draw() -> void:
	if enemy == null or not held or enemy.has_meta(EnemyDeathPose.META):
		return
	painted = _paints()  # 정말 그린 때의 값으로 (부른 뒤 그리기 전에 새 예고가 시작될 수 있다)
	EnemyArt.floor_part(enemy, self)
