extends Node2D
# Directional tapered sword ribbons, metallic impact streaks and dust bursts.
# Geometry is snapped to half-world pixels (one pixel on the 640x360 canvas).
var bursts:Array[Dictionary]=[]
var rng=RandomNumberGenerator.new()
var echoes:Array[Dictionary]=[]
func emit_echo(texture:Texture2D,count:int,frame:int,where:Vector2,flip:bool,scale:Vector2)->void:
	if echoes.size()>=6:echoes.pop_front()
	echoes.append({"texture":texture,"count":count,"frame":frame,"where":where,"flip":flip,"scale":scale,"age":0.0})
	queue_redraw()
func _ready() -> void:
	z_index=20
	rng.seed=173
func clear() -> void:
	bursts.clear()
	echoes.clear()
	queue_redraw()
func emit_slash(attack_kind:String,origin:Vector2,direction:int,reach:float) -> void:
	if bursts.size()>=24:bursts.pop_front()
	var heavy=attack_kind in ["heavy","charged","light5","plunge","finisher"]
	var finisher=attack_kind in ["light3","counter","uppercut","light4"]
	var life=0.31 if heavy else (0.25 if finisher else 0.20)
	var radius=reach-2.0
	var thickness=9.0 if heavy else (6.8 if finisher else 4.6)
	var reverse=attack_kind in ["light2","uppercut","light4"]
	var tilt=0.30 if attack_kind=="air_attack" else (-0.15 if attack_kind=="counter" else 0.0)
	if attack_kind in ["uppercut","light4"]:tilt=-0.55
	if attack_kind in ["plunge","light5"]:tilt=0.65
	if attack_kind=="charged":thickness=12.0;life=0.38
	if attack_kind=="charged_quick":thickness=8.0;life=0.28;finisher=true
	bursts.append({"kind":"sword_arc","attack":attack_kind,"origin":origin,"dir":direction,"life":life,"age":0.0,"radius":radius,"thickness":thickness,"reverse":reverse,"tilt":tilt,"heavy":heavy,"finisher":finisher})
	queue_redraw()
func emit_burst(kind:String,origin:Vector2,direction:int) -> void:
	if bursts.size()>=24:bursts.pop_front()
	var count=5
	var life=0.22
	if kind in ["heavy","guard_break"]:count=24;life=0.40
	elif kind=="parry":count=20;life=0.32
	elif kind=="block":count=13;life=0.27
	elif kind=="hit":count=13;life=0.29
	elif kind=="dust":count=7;life=0.28
	var particles:Array[Vector2]=[]
	for i in count:
		var angle=rng.randf_range(-1.65,1.65)
		var speed=rng.randf_range(35,125) if kind!="dust" else rng.randf_range(8,28)
		if kind=="heavy":speed*=1.25
		particles.append(Vector2(cos(angle)*direction,sin(angle))*speed)
	bursts.append({"kind":kind,"origin":origin,"dir":direction,"life":life,"age":0.0,"particles":particles})
	queue_redraw()
func _process(delta:float) -> void:
	for i in range(echoes.size()-1,-1,-1):
		echoes[i].age+=delta
		if echoes[i].age>=0.15:echoes.remove_at(i)
	for i in range(bursts.size()-1,-1,-1):
		bursts[i].age+=delta
		if bursts[i].age>=bursts[i].life:bursts.remove_at(i)
	queue_redraw()
func _snap(v:Vector2)->Vector2:
	return (v*2).round()/2
func _arc_point(p:Vector2,d:int,a:float,r:float)->Vector2:
	return _snap(p+Vector2(cos(a)*r*d,sin(a)*r))
func _triangle(a:Vector2,b:Vector2,c:Vector2,color:Color)->void:
	if absf((b-a).cross(c-a))>0.01:
		draw_colored_polygon(PackedVector2Array([a,b,c]),color)
func _ribbon(p:Vector2,d:int,start:float,end:float,radius:float,thickness:float,color:Color)->void:
	var n=20
	if absf(start-end)<=0.10:return
	for i in n:
		var u=float(i)/n
		var v=float(i+1)/n
		var a=lerpf(start,end,u)
		var b=lerpf(start,end,v)
		var ta=pow(maxf(0.0,sin(PI*u)),0.65)
		var tb=pow(maxf(0.0,sin(PI*v)),0.65)
		var oa=_arc_point(p,d,a,radius)
		var ob=_arc_point(p,d,b,radius)
		var ia=_arc_point(p,d,a,radius-thickness*ta)
		var ib=_arc_point(p,d,b,radius-thickness*tb)
		_triangle(oa,ob,ib,color)
		_triangle(oa,ib,ia,color)
func _slash(b:Dictionary)->void:
	var t:float=b.age/b.life
	var fade=clampf(1.0-maxf(0.0,t-0.25)/0.75,0.0,1.0)
	var p:Vector2=b.origin
	var d:int=b.dir
	var heavy:bool=b.heavy
	var wide=1.55 if heavy else 1.28
	var progress=clampf(t/0.42,0.0,1.0)
	var start=lerpf(-wide,-wide+1.15,clampf((t-0.45)/0.55,0,1))
	var end=lerpf(-wide+0.25,wide,progress)
	if b.reverse:
		start=-start
		end=-end
	start+=b.tilt
	end+=b.tilt
	var r:float=b.radius+2.5*progress
	var thickness:float=b.thickness
	# Outer crimson/ember edge, rich amber body and a fine ivory cutting edge.
	var outer=Color(0.95,0.24,0.12,fade*0.62) if heavy else Color(0.91,0.47,0.18,fade*0.48)
	_ribbon(p,d,start,end,r+1.9,thickness+3.5,outer)
	_ribbon(p,d,start,end,r,thickness,Color(1.0,0.58,0.17,fade*0.86))
	_ribbon(p,d,start,end,r-0.9,thickness*0.63,Color(1.0,0.88,0.55,fade*0.96))
	_ribbon(p,d,start,end,r-0.4,thickness*0.20,Color(1.0,0.98,0.87,fade))
	if heavy and t>0.10:
		_ribbon(p-Vector2(d*3,1),d,start-0.16,end-0.28,r+5.0,2.0,Color(1,0.43,0.17,fade*0.36))
	if heavy or b.finisher:
		_ribbon(p+Vector2(d*2,-1),d,start+0.22,end-0.15,r-9.0,2.6,Color(1,0.7,0.31,fade*0.57))
	# Bright moving sword-tip and separated streaks.
	if t<0.60:
		var tip=_arc_point(p,d,end,r)
		draw_line(tip-Vector2(3*d,0),tip+Vector2(3*d,0),Color(1,0.96,0.82,fade),1.0,false)
		draw_line(tip-Vector2(0,2),tip+Vector2(0,2),Color(1,0.96,0.82,fade),0.5,false)
func _draw() -> void:
	for e in echoes:
		var tex:Texture2D=e.texture
		var cell=Vector2(float(tex.get_width())/e.count,tex.get_height())
		var size:Vector2=cell*e.scale
		var pos:Vector2=_snap(e.where-size/2)
		if e.flip:
			pos.x+=size.x
			size.x=-size.x
		draw_texture_rect_region(tex,Rect2(pos,size),Rect2(Vector2(cell.x*e.frame,0),cell),Color(0.96,0.68,0.46,0.18*(1.0-e.age/0.15)))
	for b in bursts:
		var age:float=b.age
		var life:float=b.life
		var k:String=b.kind
		var fade=1.0-age/life
		var p:Vector2=b.origin
		var d:int=b.dir
		if k=="sword_arc":
			_slash(b)
			continue
		var color=Color("#f6d898")
		if k in ["block","parry"]:color=Color("#e1edf5")
		if k in ["heavy","guard_break"]:color=Color("#ffb765")
		if k=="dust":color=Color("#bd9978")
		color.a=fade
		if k in ["parry","heavy","block"] and age<0.22:
			draw_arc(p,4+age*(110 if k=="heavy" else 83),0,TAU,20,Color(color,fade*0.72),1,false)
		if k in ["hit","heavy","parry","guard_break"] and age<0.075:
			var flash=1.0-age/0.075
			draw_rect(Rect2(p-Vector2(3,1),Vector2(6,2)),Color(1,0.97,0.82,flash))
			draw_rect(Rect2(p-Vector2(1,3),Vector2(2,6)),Color(1,0.97,0.82,flash))
		for v:Vector2 in b.particles:
			var at=_snap(p+v*age+Vector2(0,age*age*(100 if k!="dust" else -20)))
			draw_rect(Rect2(at,Vector2(1.5,1) if k!="dust" else Vector2(2,2)),color)
			if k in ["heavy","parry","hit"] and fade>0.25:
				draw_line(at,at-v.normalized()*(5 if k=="heavy" else 3),color,0.8,false)
