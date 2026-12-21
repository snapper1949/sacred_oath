extends Node2D
signal collected(id:String,section:int,kind:String,where:Vector2)
var id=""
var kind="health"
var section=0
var target:CharacterBody2D
var consumed=false
var age=0.0
var art:Texture2D
func _ready():
	art=load("res://assets/hd/exploration/"+kind+".png")
	visible=not consumed
	set_physics_process(not consumed)
func _physics_process(delta:float):
	age+=delta
	if is_instance_valid(target) and target.hp>0 and target.is_on_floor() and absf(target.position.x-position.x)<=10 and absf(target.position.y-position.y)<=5:
		if kind=="health" and target.hp<target.MAX_HP:
			target.hp=mini(target.MAX_HP,target.hp+2)
			collect()
		elif kind=="stamina" and target.stamina<98:
			target.stamina=minf(100,target.stamina+40)
			collect()
	queue_redraw()
func collect():
	consumed=true
	hide()
	set_physics_process(false)
	collected.emit(id,section,kind,position)
func _draw():
	var y=-9-roundf(sin(age*4)*2)
	draw_circle(Vector2(0,y),6,Color(0.95,0.65,0.27,0.12) if kind=="health" else Color(0.25,0.68,0.94,0.12))
	draw_texture_rect(art,Rect2(-5,y-6,10,12),false)
