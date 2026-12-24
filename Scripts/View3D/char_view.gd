extends Node3D
# 3D karakter görünümü (işçi, müşteri). Hız ve yön 2D konumun değişiminden çıkar; oyun mantığını
# bilmez. Modelin ön yüzü +Z; leg_l/leg_r/arm_l/arm_r düğümleri eklem kökenlidir.

const STEP := 11.0             # yürüme fazı: radyan / dünya birimi
const TURN := 11.0             # yöne dönme çabukluğu
const SWING_TIME := 0.55       # hasat vuruşunun süresi (sn)
const TELEPORT := 0.6          # tek karede bundan uzun yol = ışınlanma, yürüme sayılmaz
const CARRY_POS := Vector3(0.0, 0.21, -0.14)   # yük sırtta durur (karakter boyu ~0.60)

signal struck                  # alet kaynağa indi (ses için)

var model: Node3D
var legs: Array[Node3D] = []   # sol, sağ
var arms: Array[Node3D] = []
var tool: Node3D               # arm_r altında, elde kökenli alet (yoksa null)
var tool_rest := Basis.IDENTITY
var lift := 1.0                # vuruşta kaldırma miktarı (1 = baş üstü)
var twist := PI / 2.0           # keskin ağzı vuruş yönüne çeviren dönüş (balta, kazma)
var carry := {}                # tür -> yük modeli (bir kez kurulur, sonra gizlenir)
var carry_kind := ""
var speed := 0.0
var yaw := 0.0
var goal_yaw := 0.0
var phase := 0.0
var load_kind := ""            # geçen karede taşınan tür
var load_to = null             # yükün gittiği yapı (silinmiş olabilir, tipsiz)
var swing := 1.0               # 0..1 vuruş ilerlemesi, 1 = vuruş yok
var grown := 0.0               # belirirken 0 -> 1
var placed := false

func setup(m: Node3D):
	model = m
	add_child(m)
	for pair in [["leg_l", "leg_r", legs], ["arm_l", "arm_r", arms]]:
		for i in 2:
			var j := m.find_child(pair[i], true, false) as Node3D
			if j != null:
				j.set_meta("side", 1.0 if i == 0 else -1.0)
				pair[2].append(j)
	tool = m.find_child("tool", true, false) as Node3D
	if tool != null:
		tool_rest = tool.basis
	phase = randf() * TAU      # yan yana duranlar aynı anda nefes almasın

func strike():
	if swing >= 1.0:
		swing = 0.0

func has_carry(kind: String) -> bool:
	return carry.has(kind)

func add_carry(kind: String, m: Node3D):
	m.position = CARRY_POS
	m.visible = false
	model.add_child(m)
	carry[kind] = m

func show_carry(kind: String):
	if kind == carry_kind:
		return
	if carry.has(carry_kind):
		carry[carry_kind].visible = false
	carry_kind = kind
	if carry.has(kind):
		carry[kind].visible = true

func tick(pos: Vector3, dt: float, size: float):
	if dt > 0.0 and placed:
		var step := pos - position
		var dist := step.length()
		if dist < TELEPORT:
			# fizik adımı kare hızından seyrek olabilir: hızı yumuşat
			speed = lerpf(speed, dist / dt, 1.0 - exp(-12.0 * dt))
			if dist > 0.0005:
				goal_yaw = atan2(step.x, step.z)
	placed = true
	position = pos
	grown = minf(grown + dt * 5.0, 1.0)
	var s := size * grown
	visible = s > 0.02
	if not visible:
		return
	scale = Vector3.ONE * s
	if swing >= 0.8:      # vuruş inene kadar kaynağa bakmayı sürdür
		yaw = lerp_angle(yaw, goal_yaw, 1.0 - exp(-TURN * dt))
	rotation.y = yaw

	var walk := smoothstep(0.08, 0.6, speed)
	phase = fmod(phase + dt * lerpf(2.2, speed * STEP, walk), TAU)
	var w := sin(phase)
	for j in legs:
		j.rotation.x = w * 0.55 * walk * j.get_meta("side")
	for j in arms:
		j.rotation.x = -w * 0.5 * walk * j.get_meta("side")
	# yürürken adım sekmesi ve hafif yalpalama, dururken nefes
	model.position.y = absf(cos(phase)) * 0.02 * walk
	model.rotation.z = w * 0.05 * walk
	model.scale.y = 1.0 + w * 0.018 * (1.0 - walk)

	model.rotation.x = 0.0
	if swing < 1.0:
		var before := swing
		swing = minf(swing + dt / SWING_TIME, 1.0)
		if before < 0.7 and swing >= 0.7:
			struck.emit()
		# geril (0-0.55), hızla vur (0.55-0.75), bırak
		var up := smoothstep(0.0, 0.5, swing) * (1.0 - smoothstep(0.55, 0.75, swing))
		var hit := smoothstep(0.55, 0.75, swing) * (1.0 - smoothstep(0.8, 1.0, swing))
		if tool != null and not arms.is_empty():
			# geniş vuruş: kol başın üstüne kalkar, öne iner; alet elde kolun uzantısına döner
			var use := maxf(up, hit)
			arms[-1].rotation.x = lerpf(arms[-1].rotation.x, 0.0, use) - 2.6 * lift * up - 1.0 * hit
			# twist: balta ağzı ve kazma ucu öne gelir, yabanın dişleri yan yana kalır
			tool.basis = Basis(Vector3.RIGHT, 2.1 * lift * up + 2.6 * hit) * Basis(Vector3.UP, twist * use) * tool_rest
		elif not arms.is_empty():
			# alet kola gömülü ve omza uzanıyor: ucunun öne inmesi kolun geriye dönmesiyle olur
			arms[-1].rotation.x = lerpf(arms[-1].rotation.x, 0.0, maxf(up, hit)) - 0.9 * up + 1.45 * hit
		model.rotation.x = 0.42 * hit - 0.12 * up
