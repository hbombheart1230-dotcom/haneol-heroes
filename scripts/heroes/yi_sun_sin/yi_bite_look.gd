class_name YiBiteLook
extends RefCounted
## 무는 용(변형)이 모이며 한 마리가 되는 동안의 겉모습 (38 사용자 "머리를 좀 크게, 색이 좀 바뀌면 잘 보일 듯"): 색이 스르르 바뀌고 목이 머리에 맞게 굵어진다.
## 같은 그림에 색표만 (ink_stroke의 strands). 피해·박자·자리는 YiDragonBraid 그대로.


## 마리마다 색표 (가닥 1~3; 첫째는 그림 그대로).
static func strands(m: ShaderMaterial, b: YiBraidData) -> void:
	m.set_shader_parameter("strands", 1.0)
	for k in 3:
		m.set_shader_parameter("pal_d%d" % (k + 1), b.pal_dark[k])
		m.set_shader_parameter("pal_l%d" % (k + 1), b.pal_light[k])
		m.set_shader_parameter("pal_c%d" % (k + 1), b.pal_cut[k])


## 모인 몫 q (0 모이기 시작 ~ 1 무는 순간)의 색: 모든 가닥이 저마다의 색에서 무는 용의 색으로 같이 간다.
static func turn(m: ShaderMaterial, b: YiBraidData, q: float) -> void:
	m.set_shader_parameter("strands", 1.0)
	m.set_shader_parameter("bite_k", smoothstep(0.0, 1.0, q))
	m.set_shader_parameter("bite_dark", b.bite_dark)
	m.set_shader_parameter("bite_mid", b.bite_mid)
	m.set_shader_parameter("bite_light", b.bite_light)
	m.set_shader_parameter("bite_rim", b.bite_rim)
	m.set_shader_parameter("bite_cut", b.bite_cut)


## 몸 자리 v (0 꼬리 ~ 1 머리)의 굵기 배: 머리 쪽만 목으로 굵어진다.
static func neck(b: YiBraidData, q: float, v: float) -> float:
	return lerpf(1.0, b.bite_neck, smoothstep(0.55, 1.0, v) * smoothstep(0.2, 1.0, q))


## 몸 자리 v의 짙기: 꼬리 끝이 곧은 변으로 끊기지 않고 붓결대로 풀린다 (셰이더가 문턱으로 쓴다).
static func tail(b: YiBraidData, q: float, v: float) -> float:
	return lerpf(1.0, smoothstep(0.0, b.bite_dry, v), smoothstep(0.0, 1.0, q))
