extends Node2D
# A small optional elevated alcove: wall, chest and one persistent relic.
signal exposed(id:String,where:Vector2)
signal relic_collected(id:String,label:String,where:Vector2)
var id=""
var relic_name=""
var relic_kind="cross"
var section=0
var target:CharacterBody2D
var destroyed=false
var claimed=false
var opened=false
var hp=2
var solid=true
var size=Vector2(42,39)
var ledge_width=66.0
var wall_body:StaticBody2D
var age=0.0
var open_age=0.0
var impact=0.0
var particles:Array[Dictionary]=[]
var art:Dictionary={}
func _ready():
	for key in ["sealed","recess","closed","open","cross","reliquary","ledge"]:
		art[key]=load("res://assets/hd/exploration/"+key+".png")
	var floor_body=StaticBody2D.new()
	var floor_col=CollisionShape2D.new()
	var floor_shape=RectangleShape2D.new()
	floor_shape.size=Vector2(ledge_width,8)
	floor_col.shape=floor_shape
	floor_col.position.y=4
	floor_col.one_way_collision=true
	floor_col.one_way_collision_margin=2
	floor_body.add_child(floor_col)
	add_child(floor_body)
	wall_body=StaticBody2D.new()
	var wall_col=CollisionShape2D.new()
	var wall_shape=RectangleShape2D.new()
	wall_shape.size=Vector2(12,size.y)
	wall_col.shape=wall_shape
	wall_col.position.y=-size.y/2
	wall_body.add_child(wall_col)
	add_child(wall_body)
	if destroyed:
		hp=0
		wall_body.collision_layer=0
		wall_body.collision_mask=0
	opened=claimed
func hit_bounds()->Rect2:
	return Rect2(position-Vector2(size.x/2,size.y),size)
func strike(damage:int,dir:int)->bool:
	if destroyed or damage<=0:return false
	hp=maxi(0,hp-damage)
	impact=0.16
	if hp==0:
		destroyed=true
		wall_body.set_deferred("collision_layer",0)
		wall_body.set_deferred("collision_mask",0)
		exposed.emit(id,position)
	for i in range(12 if destroyed else 4):
		particles.append({"p":Vector2((i%5-2)*5,-8-(i%4)*8),"v":Vector2(dir*(16+i*5),-24-(i%3)*16),"life":0.65})
	queue_redraw()
	return true
func _physics_process(delta:float):
	age+=delta
	impact=maxf(0,impact-delta)
	for part in particles:
		part.life-=delta
		part.v.y+=260*delta
		part.p+=part.v*delta
	particles=particles.filter(func(p):return p.life>0 and p.p.y<3)
	if destroyed and not claimed and is_instance_valid(target) and target.hp>0:
		var nearby=absf(target.position.x-position.x)<=15 and absf(target.position.y-position.y)<=5 and target.is_on_floor()
		if nearby and not opened:
			opened=true
			open_age=0
		if opened:
			open_age+=delta
			if nearby and open_age>=0.30:
				claimed=true
				relic_collected.emit(id,relic_name,position)
	queue_redraw()
func _draw():
	draw_texture_rect(art.ledge,Rect2(-ledge_width/2,0,ledge_width,8),false,Color(0.85,0.78,0.70))
	var shift=roundf(sin(impact*66)*impact*10)
	draw_texture_rect(art.recess if destroyed else art.sealed,Rect2(-21+shift,-39,42,39),false,Color(1.1,1.03,0.89) if impact>0.09 else Color.WHITE)
	if destroyed:
		draw_texture_rect(art.open if opened else art.closed,Rect2(-11,-19,22,19) if opened else Rect2(-11,-16,22,16),false)
		if opened and not claimed:
			var y=-24-roundf(sin(age*4)*2)
			draw_circle(Vector2(0,y+1),8,Color(0.96,0.70,0.24,0.13))
			draw_texture_rect(art[relic_kind],Rect2(-5,y-7,10,13) if relic_kind=="cross" else Rect2(-6,y-6,12,12),false)
	for part in particles:
		draw_rect(Rect2(part.p.round(),Vector2(2,2)),Color("#ba8c5e"))
