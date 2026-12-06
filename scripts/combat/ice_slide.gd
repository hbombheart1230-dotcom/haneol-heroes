class_name IceSlide
extends RefCounted
## 적 얼음 미끄럼 계산 (IceFloorData): 쫓는 속도를 바로 바꾸지 못하고 turn_time에 걸쳐 따라간다.
## Enemy._physics_process가 부른다. 얼음이 없으면 받은 그대로 (지금 게임).

## 이 적이 서 있는 얼음 (부모 스포너의 구역 얼음, 없으면 null).
static func floor_of(e: Enemy) -> IceFloorData:
	var sp := e.get_parent() as EnemySpawner
	if sp == null or sp.ice == null or not sp.ice.slides(e):
		return null
	return sp.ice


## 미끄러진 쫓는 속도: prev(지난 틱 쫓는 속도) → want로 speed/turn_time 가속만큼만 다가간다.
## busy = 제 속도를 그대로 쓰는 때 (공격 중·뛰기·경직·날아감 — Enemy가 정한다, 공격 중은 while_busy면 미끄러짐).
static func chase(ice: IceFloorData, prev: Vector2, want: Vector2, speed: float, delta: float, busy: bool) -> Vector2:
	if ice == null or ice.turn_time <= 0.0 or (busy and not ice.while_busy):
		return want
	var accel := maxf(speed, want.length()) / ice.turn_time
	return prev.move_toward(want, accel * delta)


## 밀림 줄어드는 빠르기 배율.
static func knock_damping(ice: IceFloorData) -> float:
	return ice.knock_damping_mult if ice else 1.0
