class_name QuakeMany
extends RefCounted
## 뇌진격 많은 진동의 땅 (37): 새 금을 다시 찍지 않고 그 금이 타마다 자란다. 길어지고 굵어지고 새 곁가지가 하나둘 갈라져, 끝 타에서 닿는 끝까지 가며 땅이 통째로 한 번 튄다.
## QuakeEarthFx가 한 묶음 그대로 그린다 (그리기 수는 그대로). 그림뿐.

const FROM := 0.7      ## 첫 타의 금 길이 (끝 타 = 1, 0장의 길이)
const FAT := 0.55      ## 끝 타에서 이만큼 더 굵다
const GROW := 0.03    ## 타마다 자라는 시간 (초)
const KICKS := Vector2(0.55, 0.85)  ## 앞 타마다 벌컥 벌어지는 만큼 (둘째 타 → 끝 바로 앞 타)
const LAST := 1.7      ## 끝 타: 땅이 통째로 튄다
## 어두운 바닥에서는 검은 금이 묻힌다: 한쪽 가장자리에 흙빛이 얇게 비치고, 치는 순간 옅은 금빛으로 밝아진다 (색은 정복자 땅의 흙과 빛, gw_broken_ground). 밝은 바닥은 그대로.
const LIP := Vector2(7.0, 12.0)  ## 그 가장자리의 두께 (금 그림 px, 첫 타 → 끝 타)
const SOIL := Color(0.66, 0.45, 0.24)
const SPARK := Color(1.0, 0.93, 0.68)
const LAST_SLAM := 0.2  ## 끝 타에서 가운데 자국이 더 큰 몫

var beats: int
var beat := 0
var _at := -1.0  # 마지막 타의 때


func _init(p_beats: int) -> void:
	beats = p_beats


## 타 b(1부터)가 t에 왔다. 반환: 벌컥 벌어지는 만큼 (QuakeEarthFx.kick).
func hit(b: int, t: float) -> float:
	beat = clampi(b, 0, beats - 1)
	_at = t
	return LAST if beat >= beats - 1 else lerpf(KICKS.x, KICKS.y, float(beat - 1) / maxi(beats - 3, 1))


## 그 타까지 자란 몫 (0 첫 타 → 1 끝 타), 타 사이는 GROW초에 확.
func grown(t: float) -> float:
	var last := maxi(beats - 1, 1)
	var k := clampf((t - _at) / GROW, 0.0, 1.0) if beat > 0 else 1.0
	return (maxi(beat - 1, 0) + (1.0 - pow(1.0 - k, 2.0)) * mini(beat, 1)) / last


## 금의 가장자리 빛을 재질에 싣는다. jolt = 지금 벌컥 벌어진 몫.
func light(m: ShaderMaterial, t: float, jolt: float) -> void:
	if m == null or TelegraphStyleData.floor_luma >= TelegraphStyleData.default().dark_below:
		if m and m.get_shader_parameter("lip_px"):
			m.set_shader_parameter("lip_px", 0.0)  # 금이 남은 사이 바닥이 밝아졌다
		return
	m.set_shader_parameter("lip_px", lerpf(LIP.x, LIP.y, grown(t)))
	m.set_shader_parameter("lip_col", SOIL.lerp(SPARK, clampf(0.25 + 0.75 * jolt / LAST, 0.0, 1.0)))


func length(t: float) -> float:
	return lerpf(FROM, 1.0, grown(t))


func fat(t: float) -> float:
	return 1.0 + FAT * grown(t)


## 곁가지가 자란 몫: 제 타(on)가 오기 전에는 없다.
func sprout(on: int, t: float) -> float:
	return 0.0 if beat < on else (1.0 if beat > on else clampf((t - _at) / GROW, 0.0, 1.0))


## 타마다 새로 갈라질 곁가지들 (큰 금 몇에 번갈아): [{pts, w, at, beat}]. 그때까지 자란 금 위에서 갈라지고, 닿는 끝을 넘지 않는다.
func forks(paths: Array, d: EarthCrackData, reach: float, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mains := paths.filter(func(p: Dictionary) -> bool: return float(p["at"]) <= 0.0)
	var out: Array = []
	for b in range(1, beats):
		var most := lerpf(FROM, 1.0, float(b - 1) / maxi(beats - 1, 1)) - 0.08
		for i in mains.size():
			if (i + b) % 2 == 1:
				continue
			var pts: PackedVector2Array = mains[i]["pts"]
			var f := (pts.size() - 1) * rng.randf_range(0.3, most)
			var from := QuakeEarthFx._at(pts, f)
			var side := 1.0 if (i + b / 2) % 2 == 0 else -1.0
			var a := (QuakeEarthFx._at(pts, minf(f + 0.3, pts.size() - 1)) - from).angle() + side * deg_to_rad(rng.randf_range(30.0, 58.0))
			var limb := QuakeEarthFx._jag(rng, from, a, reach * rng.randf_range(0.2, 0.34), 3, d.bend_deg)
			for j in limb.size():
				limb[j] = limb[j].limit_length(reach * d.len_by_stage[0])
			out.append({"pts": limb, "w": float(mains[i]["w"]) * rng.randf_range(0.5, 0.72), "at": f / (pts.size() - 1), "beat": b})
	return out
