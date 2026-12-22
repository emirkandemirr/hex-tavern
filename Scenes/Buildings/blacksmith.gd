extends Node2D
const FXLib = preload("res://Scripts/FX/fx.gd")

func _ready():
	FXLib.smoke(self, Vector2(17, -63))  # ocak bacası
