extends Node2D
# Props live at their bottom-center world anchor. Their collision and debris
# are separate from the rendered sprite, so destruction never moves the hero.
const DEFINITIONS={
	"crate":{"size":Vector2(23,23),"hp":2,"solid":false},
	"barrel":{"size":Vector2(20,25),"hp":2,"solid":false},
	"door":{"size":Vector2(35,47),"hp":4,"solid":true},
	"barricade":{"size":Vector2(37,30),"hp":3,"solid":true}
}
var kind="crate"
var section=0
var hp=2
var max_hp=2
var size=Vector2(23,23)
var solid=false
var destroyed=false
var sprite:Sprite2D
var body:StaticBody2D
var pieces:Array[Dictionary]=[]
var impact_time=0.0
var impact_dir=1
var debris_age=0.0
var rng=RandomNumberGenerator.new()

func _ready()->void:
	var info:Dictionary=DEFINITIONS[kind]
	size=info.size
	max_hp=info.hp
	hp=max_hp
	solid=info.solid
	rng.seed=int(position.x)*271+section
	sprite=Sprite2D.new()
	sprite.position=Vector2(0,-size.y/2)
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture=load("res://assets/hd/props/"+kind+".png")
	sprite.hframes=2
	sprite.scale=Vector2(0.5,0.5)
	sprite.modulate=Color(0.88,0.82,0.74)
	add_child(sprite)
	if solid:
		body=StaticBody2D.new()
		body.position=Vector2(0,-size.y/2)
		var col=CollisionShape2D.new()
		var rect=RectangleShape2D.new()
		rect.size=Vector2(size.x*0.70,size.y)
		col.shape=rect
		body.add_child(col)
		add_child(body)
	# Props render behind combatants but over the masonry.
	z_index=0
	set_process(false)

func hit_bounds()->Rect2:
	return Rect2(position-Vector2(size.x/2,size.y),size)

func strike(damage:int,dir:int)->bool:
	if destroyed or damage<=0:return false
	hp=maxi(0,hp-damage)
	impact_dir=dir
	impact_time=0.13
	if hp<=0:
		destroyed=true
		sprite.visible=false
		# The physics query can call this during a locked physics step.
		if is_instance_valid(body):
			body.set_deferred("collision_layer",0)
			body.set_deferred("collision_mask",0)
		_emit_pieces(14 if solid else 10,dir)
	else:
		sprite.frame=1
		_emit_pieces(4,dir)
	set_process(true)
	queue_redraw()
	return true

func _emit_pieces(count:int,dir:int)->void:
	debris_age=0
	for i in count:
		if pieces.size()>=24:pieces.pop_front()
		var w=rng.randf_range(2.0,5.5) if destroyed else rng.randf_range(1.0,2.5)
		var h=rng.randf_range(1.0,2.8)
		var p=Vector2(rng.randf_range(-size.x*.35,size.x*.35),rng.randf_range(-size.y*.85,-size.y*.20))
		var v=Vector2(dir*rng.randf_range(14,76)+rng.randf_range(-24,24),-rng.randf_range(35,95))
		pieces.append({"position":p,"velocity":v,"angle":rng.randf_range(-PI,PI),"spin":rng.randf_range(-7,7),"size":Vector2(w,h),"tone":rng.randi_range(0,3),"rest":false})

func _process(delta:float)->void:
	impact_time=maxf(0,impact_time-delta)
	debris_age+=delta
	sprite.position=Vector2(roundf(impact_dir*sin(impact_time*50)*impact_time*8)*0.5,-size.y/2)
	sprite.modulate=Color(1.16,1.04,0.89) if impact_time>0.09 else Color(0.88,0.82,0.74)
	for p in pieces:
		if p.rest:continue
		var v:Vector2=p.velocity
		var at:Vector2=p.position
		v.y+=320*delta
		at+=v*delta
		p.angle+=p.spin*delta
		if at.y>=-1:
			at.y=-1
			v.y=-absf(v.y)*0.25
			v.x*=0.52
			p.spin*=0.35
			if absf(v.y)<12:
				p.rest=true
				v=Vector2.ZERO
				p.angle=0
		p.position=at
		p.velocity=v
	if debris_age>1.4:
		if destroyed:
			# Leave a small, non-solid rubble silhouette in the level.
			pieces=pieces.slice(0,4)
			for p in pieces:
				p.position=Vector2(clampf(p.position.x,-size.x*.65,size.x*.65),-1)
				p.angle=0
				p.rest=true
		else:pieces.clear()
		set_process(false)
	queue_redraw()

func clear_debris()->void:
	pieces.clear()
	impact_time=0
	sprite.position=Vector2(0,-size.y/2)
	sprite.modulate=Color(0.88,0.82,0.74)
	set_process(false)
	queue_redraw()

func _draw()->void:
	var colors=[Color("#795039"),Color("#a67543"),Color("#c4975d"),Color("#4c372a")]
	for p in pieces:
		var tone:Color=colors[p.tone]
		if not destroyed:tone.a=clampf(1.4-debris_age,0,1)
		draw_set_transform((p.position*2).round()/2,p.angle)
		draw_rect(Rect2(-p.size/2,p.size),tone)
		draw_line(Vector2(-p.size.x/2,-p.size.y/2),Vector2(p.size.x/2,-p.size.y/2),Color("#d1a16b"),0.5)
	draw_set_transform(Vector2.ZERO)
