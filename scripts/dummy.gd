extends Node2D

var hp = 5
var shielded = false
var cooldown = 1.1
var windup = 0.0
var stagger = 0.0
var flash = 0.0
var hits = 0
var target: CharacterBody2D
var direction = -1

func _process(delta: float) -> void:
	queue_redraw()
	flash = maxf(0.0,flash-delta)
	if hp <= 0 or not is_instance_valid(target) or target.hp <= 0:
		return
	direction = -1 if target.position.x < position.x else 1
	if stagger > 0:
		stagger -= delta
		return
	if windup > 0:
		windup -= delta
		if windup <= 0:
			hits += 1
			if absf(target.position.x-position.x) < 39 and absf(target.position.y-position.y) < 30:
				var result: String = target.receive_hit(1,position.x,shielded and hits%3==0)
				if result == "parried":
					stagger = 0.6
			cooldown = 1.2
	elif absf(target.position.x-position.x) < 37 and absf(target.position.y-position.y)<30:
		cooldown -= delta
		if cooldown <= 0:
			windup = 0.42
	else:
		cooldown = maxf(cooldown,0.35)

func strike(kind: String, damage: int) -> bool:
	if hp <= 0:
		return false
	if shielded and kind != "heavy" and kind != "counter" and stagger <= 0:
		flash = 0.15
		return false
	hp = maxi(0,hp-damage)
	stagger = 0.65 if kind=="heavy" else 0.22
	windup = 0.0
	flash = 0.15
	return true

func _draw() -> void:
	if hp <= 0:
		draw_rect(Rect2(-12,-5,24,4),Color("#664633"))
		return
	var wood = Color("#C2A47A") if flash>0 else Color("#855C40")
	var dark = Color("#40302A")
	draw_rect(Rect2(-12,-3,24,3),dark)
	draw_rect(Rect2(-3,-33,6,31),Color("#46322A"))
	draw_rect(Rect2(-10,-34,20,24),dark)
	draw_rect(Rect2(-8,-32,16,20),wood)
	for y in [-28,-22,-16]:
		draw_rect(Rect2(-8,y,16,1),dark)
	draw_rect(Rect2(-5,-42,10,10),dark)
	draw_rect(Rect2(-4,-41,8,8),wood)
	draw_rect(Rect2(-2,-39,4,2),Color("#3E2D25"))
	var sword_x = direction*17 if windup>0 else direction*12
	draw_line(Vector2(direction*6,-27),Vector2(sword_x,-43 if windup>0 else -15),Color("#CED0BA"),2)
	if shielded:
		var sp = direction*10
		draw_colored_polygon(PackedVector2Array([Vector2(sp-5,-32),Vector2(sp+5,-32),Vector2(sp+5,-19),Vector2(sp,-13),Vector2(sp-5,-19)]),Color("#3D5555"))
		draw_line(Vector2(sp,-32),Vector2(sp,-17),Color("#BCA980"),1)
	draw_rect(Rect2(-12,-48,24,3),Color("#29232A"))
	draw_rect(Rect2(-11,-47,22.0*hp/5.0,1),Color("#BF5145"))
	if windup>0:
		draw_string(ThemeDB.fallback_font,Vector2(-2,-51),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#FFD36D"))
