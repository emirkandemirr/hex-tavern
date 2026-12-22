extends Node2D
# Kanatlar 12 kare (90 derece simetri) ile döner. Kareler: art-src/windmill_anim.py

const FRAME_PATHS = [
	"res://Assets/Art/Hi/windmill/f00.png", "res://Assets/Art/Hi/windmill/f01.png",
	"res://Assets/Art/Hi/windmill/f02.png", "res://Assets/Art/Hi/windmill/f03.png",
	"res://Assets/Art/Hi/windmill/f04.png", "res://Assets/Art/Hi/windmill/f05.png",
	"res://Assets/Art/Hi/windmill/f06.png", "res://Assets/Art/Hi/windmill/f07.png",
	"res://Assets/Art/Hi/windmill/f08.png", "res://Assets/Art/Hi/windmill/f09.png",
	"res://Assets/Art/Hi/windmill/f10.png", "res://Assets/Art/Hi/windmill/f11.png",
]
const FPS = 7.0

var frames: Array = []
var t := 0.0
var last := -1

func _ready():
	for p in FRAME_PATHS:
		frames.append(load(p))
	t = randf() * 12.0  # birden çok değirmen aynı fazda dönmesin

func _process(delta):
	t += delta * FPS
	var f = int(t) % frames.size()
	if f != last:
		last = f
		$Sprite2D.texture = frames[f]
