extends AnimatableBody2D
# Floor-only dynamic platforms. The top center is the collision/visual anchor.
signal cue(name:String,where:Vector2)
signal dust(where:Vector2)
var kind="bridge"
var section=0
var size=Vector2(38,8)
var travel=Vector2.ZERO
var period=2.8
var origin=Vector2.ZERO
var target:CharacterBody2D
var state="ready"
var age=0.0
var phase=0.0
var warning_duration=0.72
var sprite:Sprite2D
var collision:CollisionShape2D
var drops:Array[Dictionary]=[]

func _ready()->void:
	origin=position
	collision_layer=1
	collision_mask=0
	sync_to_physics=true
	collision=CollisionShape2D.new()
	var box=RectangleShape2D.new()
	box.size=size
	collision.shape=box
	collision.position=Vector2(0,size.y/2)
	collision.one_way_collision=true
	collision.one_way_collision_margin=2
	add_child(collision)
	sprite=Sprite2D.new()
	sprite.texture=load("res://assets/hd/traversal/"+kind+".png")
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position=Vector2(0,size.y/2)
	sprite.scale=size/sprite.texture.get_size()
	sprite.modulate=Color(0.84,0.78,0.70)
	add_child(sprite)
	warning_duration=0.88 if kind=="bridge" else 0.58

func standing()->bool:
	return is_instance_valid(target) and target.hp>0 and target.is_on_floor() and absf(target.position.x-position.x)<size.x/2 and absf(target.position.y-position.y)<2.1

func _physics_process(delta:float)->void:
	if kind=="lift":
		phase=fposmod(phase+delta/period,1)
		# Starts at the low/left endpoint, reverses with zero velocity.
		position=origin+travel*(0.5-0.5*cos(phase*TAU))
		queue_redraw()
		return
	if state=="ready" and standing():
		state="warning"
		age=0
		cue.emit("wood_hit" if kind=="bridge" else "arrow_stone",position)
	if state=="warning":
		age+=delta
		sprite.position=Vector2(roundf(sin(age*78)*minf(1.2,age*3)*2)/2,size.y/2)
		sprite.modulate=Color(1.12,0.93,0.69) if int(age*15)%2==0 else Color(0.82,0.75,0.68)
		if age>=warning_duration:
			state="falling"
			age=0
			collision.set_deferred("disabled",true)
			cue.emit("wood_break" if kind=="bridge" else "land",position)
			dust.emit(position)
			for i in range(6):
				drops.append({"at":Vector2((i-2.5)*size.x/6,0),"vx":(i-2.5)*13.0,"vy":-18.0-float(i%3)*9,"angle":0.0,"spin":(i-2.5)*2})
			sprite.visible=false
	if state=="falling":
		age+=delta
		for part in drops:
			part.vy+=310*delta
			part.at+=Vector2(part.vx,part.vy)*delta
			part.angle+=part.spin*delta
		if age>=0.65:
			state="gone"
			drops.clear()
			set_physics_process(false)
		queue_redraw()

func _draw()->void:
	if kind=="lift":
		# Two chains extend upward toward the unseen fortress hoist.
		for x in [-size.x*0.38,size.x*0.38]:
			draw_line(Vector2(x,-position.y),Vector2(x,1),Color("#5a493b"),1.5)
			for y in range(-int(position.y),0,5):
				draw_rect(Rect2(x-0.5,y,1,2),Color("#c0a17c"))
	var color=Color("#9c724c") if kind=="bridge" else Color("#ab8359")
	for i in drops.size():
		var part=drops[i]
		draw_set_transform((part.at*2).round()/2,part.angle)
		draw_rect(Rect2(-size.x/13,-size.y/3,size.x/7,size.y*.65),color)
		draw_line(Vector2(-size.x/13,-size.y/3),Vector2(size.x/14,-size.y/3),Color("#d4ab70"),0.5)
	draw_set_transform(Vector2.ZERO)
