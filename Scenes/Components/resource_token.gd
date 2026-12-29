extends Node2D
# Zar jetonu (Catan tarzı): 2 zarın toplamı jetondaki sayıya eşit olunca bağlı kaynak türünden bonus verir.
# hand_mode: elde taşınan jeton — fareyi izler, zar dinlemez.

const TokenArt = preload("res://Scripts/UI/token_art.gd")
const FXLib = preload("res://Scripts/FX/fx.gd")
const FloatText = preload("res://Scripts/WorkerScr/float_text.gd")

var number: int = 6
var hand_mode := false

func _ready():
	z_index = 60
	if not hand_mode:
		GameManager.zar_atildi.connect(_on_roll)
	queue_redraw()

func _process(_delta):
	if hand_mode:
		position = get_global_mouse_position() + Vector2(34, -34)

func _draw():
	TokenArt.draw(self, number)

func _on_roll(n):
	var seven = n == 7 and "seven" in GameManager.medals
	if n != number and not seven:
		return
	var res = get_parent()
	var type = res.resource_type
	var gain = 1 if seven else int(GameManager.TOKEN_BONUS * GameManager.perk_mult("token"))
	GameManager.add_resource(type, gain)
	GameManager.week_stats["tokens"] += gain
	GameManager.week_stats["hits"] += 1
	# geri bildirim: sıçrama + kıvılcım + yüzen yazı
	var tw = create_tween()
	tw.tween_property(self, "scale", scale * 1.5, 0.12)
	tw.tween_property(self, "scale", scale, 0.2)
	var world = res.get_parent()
	var p = res.position + position * res.scale
	FXLib.burst(world, p, Color(1.0, 0.9, 0.4, 0.95), 8, 80.0, 0.25)
	FloatText.show(world, p + Vector2(0, -44), "+%d %s" % [gain, GameManager.RES_TR[type]], Color(1.0, 0.92, 0.55))
