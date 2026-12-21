extends Node2D
# Telegraphs begin only when the knight enters the local activation radius.
signal cue(name:String,where:Vector2)
signal dust(where:Vector2)
var kind="trap"
var section=0
var target:CharacterBody2D
var state="ready"
var age=0.0
var rock_y=-115.0
var rock_v=0.0
var did_hit=false
var art:Texture2D
var rubble:Texture2D
const WARNING=0.68
const TRAP_WIDTH=26.0

func _ready()->void:
	art=load("res://assets/hd/traversal/"+("trap" if kind=="trap" else "rock")+".png")
	rubble=load("res://assets/hd/traversal/rubble.png")
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	z_index=1
	queue_redraw()

func _near()->bool:
	return is_instance_valid(target) and target.hp>0 and absf(target.position.x-position.x)<(42 if kind=="trap" else 48) and target.position.y>position.y-75 and target.position.y<position.y+8

func _hurt(rect:Rect2)->void:
	if did_hit or not is_instance_valid(target) or target.hp<=0:return
	var knight=Rect2(target.position-Vector2(9,43),Vector2(18,43))
	if rect.intersects(knight):
		var result:String=target.receive_hit(1,position.x,false,true)
		if result!="ignored":did_hit=true

func _physics_process(delta:float)->void:
	age+=delta
	if state=="ready":
		if _near():
			state="warning"
			age=0
			did_hit=false
			rock_y=-115
			rock_v=0
			cue.emit("arrow_stone",position+Vector2(0,-12))
	elif state=="warning":
		if age>=WARNING:
			state="active"
			age=0
			cue.emit("land" if kind=="trap" else "arrow_stone",position)
	elif state=="active":
		if kind=="trap":
			if age>=0.06 and age<=0.50:
				_hurt(Rect2(position+Vector2(-TRAP_WIDTH/2,-13),Vector2(TRAP_WIDTH,13)))
			if age>=0.58:
				state="cooldown"
				age=0
		else:
			rock_v+=380*delta
			rock_y+=rock_v*delta
			_hurt(Rect2(position+Vector2(-9,rock_y-8),Vector2(18,16)))
			if rock_y>=-5:
				rock_y=-5
				state="cooldown"
				age=0
				cue.emit("land",position)
				dust.emit(position)
	elif state=="cooldown" and age>=1.55:
		state="ready"
		age=0
	queue_redraw()

func _draw()->void:
	if kind=="trap":
		# Permanently visible inset base; points emerge only in active state.
		draw_rect(Rect2(-14,-3,28,3),Color("#372b26"))
		draw_rect(Rect2(-13,-3,26,1),Color("#9d8062"))
		if state=="warning":
			var glow=Color(1,0.68,0.24,0.45+0.35*sin(age*22))
			draw_rect(Rect2(-14,-4,28,4),glow,false,1)
			for x in [-9,0,9]:draw_rect(Rect2(x-1,-5,2,3),glow)
		elif state=="active":
			var extend=clampf(minf(age/0.06,(0.58-age)/0.08),0,1)
			# Texture region reveals the points from the base rather than stretching them.
			var h=maxf(1,14*extend)
			var src=Rect2(0,art.get_height()*(1-extend),art.get_width(),art.get_height()*extend)
			if extend>0:draw_texture_rect_region(art,Rect2(-14,-h,28,h),src)
	else:
		if state in ["warning","active"]:
			draw_rect(Rect2(-11,-2,22,2),Color(0.16,0.10,0.07,0.65))
			if state=="warning":
				var blink=0.55+sin(age*22)*0.25
				draw_rect(Rect2(-12,-2,24,3),Color(1,0.65,0.23,blink),false,1)
				for i in range(4):
					var y=fposmod(age*48+i*17,110)-115
					draw_rect(Rect2((i-1.5)*4,y,1,1),Color(0.82,0.62,0.41,0.8))
			draw_texture_rect(art,Rect2(-10,rock_y-9,20,18),false,Color(0.88,0.80,0.72))
		elif state=="cooldown":
			draw_texture_rect(rubble,Rect2(-12,-6,24,6),false,Color(0.85,0.75,0.66,clampf(1.55-age,0,1)))
