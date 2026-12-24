extends "res://scripts/arena.gd"

# A 5,760-unit continuous combat route: seven encounter sectors and a boss arena.
const TraversalHazard=preload("res://scripts/traversal_hazard.gd")
const BreakableProp=preload("res://scripts/breakable_prop.gd")
const STAGE_NAMES=["Outer Ramparts","Ruined Arcade","Western Court","Inner Battlements","Siege Courtyard","Eastern Wall","Gate Approach","Commander's Keep"]
const CHECKPOINTS=[Vector2(55,144),Vector2(775,144),Vector2(1495,144),Vector2(2215,144),Vector2(2935,144),Vector2(3655,144),Vector2(4375,144),Vector2(5095,144)]
const GATES=[702,1422,2142,2862,3582,4302,5022]
const ENCOUNTERS=[
	[[150,144,"swordsman"],[340,144,"shield"],[552,144,"swordsman"]],
	[[860,144,"swordsman"],[1068,104,"archer"],[1260,144,"shield"]],
	[[1590,144,"shield"],[1750,144,"swordsman"],[1875,104,"archer"],[2048,144,"swordsman"]],
	[[2310,144,"swordsman"],[2515,104,"archer"],[2690,144,"shield"]],
	[[3000,144,"shield"],[3160,144,"swordsman"],[3305,104,"archer"],[3458,144,"shield"]],
	[[3760,144,"swordsman"],[3900,104,"archer"],[4050,144,"shield"],[4190,144,"swordsman"]],
	[[4490,144,"shield"],[4670,104,"archer"],[4848,144,"shield"]],
	[[5480,144,"commander"]]
]
const TOTAL_DEFENDERS=25
var hazards:Array[Node2D]=[]
var props:Array[Node2D]=[]
var hazard_layout:Array=[]
var prop_layout:Array=[]
var checkpoint=0
var area_index=0
var gate_open:Array[bool]=[false,false,false,false,false,false,false]
var gate_bodies:Array[StaticBody2D]=[]
var far_layer: TextureRect
var mid_layer: TextureRect
var masonry: Texture2D
var area_label: Label
var duel_started=false
var banner_time=0.0
var banner_title=""

func _banner(title:String)->void:
	banner_title=title
	banner_time=1.25
	status.visible=false

func _commander_event(cue:String,origin:Vector2,facing:int)->void:
	match cue:
		"thrust","cleave":
			combat_fx.emit_slash("heavy" if cue=="cleave" else "light2",origin+Vector2(0,-24),facing,54)
			if cue=="cleave":
				combat_fx.emit_burst("dust",origin+Vector2(38*facing,-1),facing)
				_shake(1.25,0.10)
		"rage","fall":
			_banner("LAST STAND" if cue=="rage" else "COMMANDER FALLEN")
			for side in [-1,1]:
				combat_fx.emit_burst("guard_break" if cue=="rage" else "dust",origin+Vector2(0,-22 if cue=="rage" else -2),side)
			_shake(2.4,0.18)
			if cue=="fall":audio.cue("land",origin)

var finished=false
var particles_time=0.0
var vitality_hud:Control
# Encounter reservations are local to a sector, not across the whole level.
# They are rebuilt on every checkpoint retry; no stale holders survive death.
const DEFENDER_GAP=22.0
const EARLY_ATTACK_GAP=0.28
const LATE_ATTACK_GAP=0.17
const MIN_CONTACT_GAP=0.18
var sector_rosters:Dictionary={}
var next_attack_at:Dictionary={}

func _sector_at(x:float)->int:
	return clampi(int(x/720.0),0,ENCOUNTERS.size()-1)

func _encounter_active(enemy:Node2D)->bool:
	return is_instance_valid(player) and player.hp>0 and _sector_at(enemy.home_x)==_sector_at(player.position.x)

func _permit_attack(enemy:Node2D)->bool:
	if not _encounter_active(enemy):return false
	# The commander is a dedicated duel and retains its full cadence.
	if enemy.kind=="commander":return true
	var section=_sector_at(enemy.home_x)
	if particles_time<float(next_attack_at.get(section,0.0)):return false
	var active_count=0
	var lane=signf(enemy.position.x-player.position.x)
	for other in sector_rosters.get(section,[]):
		if other==enemy or other.hp<=0 or other.windup<=0:continue
		active_count+=1
		# Early sectors introduce attacks one at a time. Later sectors permit
		# a second threat (ranged or opposite flank), but not simultaneous hits.
		if section<2:return false
		if enemy.kind==other.kind and enemy.kind=="archer":return false
		if enemy.kind!="archer" and other.kind!="archer" and lane==signf(other.position.x-player.position.x):return false
		if absf(other.windup-enemy.attack_length)<MIN_CONTACT_GAP:return false
	if active_count>=2:return false
	next_attack_at[section]=particles_time+(EARLY_ATTACK_GAP if section<2 else LATE_ATTACK_GAP)
	return true

func _space_approach(enemy:Node2D,next:float)->float:
	# Prevent ground defenders from stacking on top of each other without
	# restricting the existing hit recoil or the knight's own movement.
	if enemy.kind=="archer" or enemy.kind=="commander":return next
	var start:float=enemy.position.x
	for other in sector_rosters.get(_sector_at(enemy.home_x),[]):
		if other==enemy or other.hp<=0 or absf(other.position.y-enemy.position.y)>12:continue
		var distance:float=other.position.x-start
		if distance>0 and next>start:next=minf(next,maxf(start,other.position.x-DEFENDER_GAP))
		elif distance<0 and next<start:next=maxf(next,minf(start,other.position.x+DEFENDER_GAP))
	return next


func _ready() -> void:
	hd_visuals=true
	get_tree().root.content_scale_size=Vector2i(640,360)
	enhanced_combat=true
	world_width=5760
	finish_x=5690
	# Ground remains unbroken. Only archers have elevated platforms.
	platforms=[Rect2(0,144,world_width,36)]
	for section in ENCOUNTERS.size():
		for data in ENCOUNTERS[section]:
			if data[1]<144:platforms.append(Rect2(data[0]-30,data[1],60,9))
		if section==ENCOUNTERS.size()-1:continue
		var base=section*720
		for local in [100,404,650]:prop_layout.append([section,base+local,144,"barrel"])
		for local in [250,604]:hazard_layout.append([section,"trap",Vector2(base+local,144)])
	# Keep the boss arena free of incidental damage.
	prop_layout.append([7,5205,144,"barrel"])
	masonry=load("res://assets/hd/level/masonry.png")
	super._ready()
	for child in background_layer.get_children(): child.queue_free()
	far_layer=_parallax_texture("res://assets/hd/level/far.png",Vector2(640,213))
	mid_layer=_parallax_texture("res://assets/hd/level/mid.png",Vector2(750,250))
	mid_layer.position.y=-78
	mid_layer.modulate=Color(0.73,0.68,0.70)
	far_layer.position.y=-24
	# Each gate is both visible and physically solid until its defenders fall.
	for x in GATES:
		var body=StaticBody2D.new()
		var col=CollisionShape2D.new()
		var shape=RectangleShape2D.new()
		shape.size=Vector2(9,144)
		col.shape=shape
		body.position=Vector2(x,72)
		body.add_child(col)
		add_child(body)
		gate_bodies.append(body)
	_sync_gates()
	area_label=_label(hud.get_parent(),Vector2(7,19),9,Color("#e5bc83"))
	hud.hide()
	area_label.hide()
	vitality_hud=preload("res://scripts/vitality_hud.gd").new()
	vitality_hud.level=self
	vitality_hud.size=Vector2(320,35)
	hud.get_parent().add_child(vitality_hud)
	status.position.y=34
	help.position.y=157
	help.text="A/D move  SPACE jump  J quick  K heavy  L guard\nHold J/K to charge  W/S+J directional  ESC pause"
	_update_parallax()

func _parallax_texture(file:String, size:Vector2) -> TextureRect:
	var image=TextureRect.new()
	image.texture=load(file)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.size=size
	image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	background_layer.add_child(image)
	return image

func _sync_gates() -> void:
	for i in gate_bodies.size():
		gate_bodies[i].set_deferred("collision_layer",0 if gate_open[i] else 1)

func reset() -> void:
	# Previous cleared sections stay clear on checkpoint retry. R after victory restarts.
	if finished:
		checkpoint=0
	duel_started=false
	banner_time=0
	finished=false
	area_index=checkpoint
	spawn_data=[]
	for i in range(checkpoint,ENCOUNTERS.size()):
		spawn_data.append_array(ENCOUNTERS[i])
	super.reset()
	player.position=CHECKPOINTS[checkpoint]
	player.invulnerable=1.0 if checkpoint>0 else 0.0
	camera.position.x=clampf(player.position.x,160,world_width-160)
	for i in GATES.size(): gate_open[i]=i<checkpoint
	_sync_gates()
	_reset_props()
	_reset_hazards()
	sector_rosters.clear()
	next_attack_at.clear()
	for enemy in enemies:
		# Pursuit and recoil stay inside each encounter.
		var sector=_sector_at(enemy.home_x)
		if not sector_rosters.has(sector):sector_rosters[sector]=[]
		sector_rosters[sector].append(enemy)
		enemy.platform_left=maxf(enemy.platform_left,sector*720+12)
		enemy.platform_right=minf(enemy.platform_right,(sector+1)*720-32)
		enemy.obstacle_filter=Callable(self,"_limit_enemy_motion")
		enemy.melee_clear=Callable(self,"_melee_clear")
		enemy.encounter_active=Callable(self,"_encounter_active")
		enemy.attack_permission=Callable(self,"_permit_attack")
		if enemy.kind=="commander":enemy.commander_event.connect(_commander_event)
		enemy.approach_filter=Callable(self,"_space_approach")
	_status("Checkpoint — "+STAGE_NAMES[checkpoint] if checkpoint>0 else "The Fallen Fortress")

func _reset_hazards()->void:
	for hazard in hazards:
		remove_child(hazard)
		hazard.queue_free()
	hazards.clear()
	for data in hazard_layout:
		var hazard=TraversalHazard.new()
		hazard.section=data[0]
		hazard.kind=data[1]
		hazard.position=data[2]
		hazard.target=player
		hazard.cue.connect(func(cue,where):audio.cue(cue,where,-4))
		hazard.dust.connect(func(where):combat_fx.emit_burst("dust",where,1))
		add_child(hazard)
		hazards.append(hazard)

func _reset_props()->void:
	var kept:Array[Node2D]=[]
	for prop in props:
		if prop.section<checkpoint:
			prop.clear_debris()
			kept.append(prop)
		else:
			remove_child(prop)
			prop.queue_free()
	props=kept
	for data in prop_layout:
		if data[0]<checkpoint:continue
		var prop=BreakableProp.new()
		prop.section=data[0]
		prop.position=Vector2(data[1],data[2])
		prop.kind=data[3]
		add_child(prop)
		# Render props behind the hero/enemies, with positive world draw order.
		move_child(prop,0)
		props.append(prop)

func _limit_enemy_motion(enemy:Node2D,next:float)->float:
	var start:float=enemy.position.x
	for prop in props:
		if prop.destroyed or not prop.solid:continue
		var bounds:Rect2=prop.hit_bounds()
		# Match the narrower solid collision, expanded by the defender's body.
		if enemy.position.y<=bounds.position.y or enemy.position.y-43>=bounds.end.y:continue
		var edge:float=prop.size.x*0.35+8
		var left:float=prop.position.x-edge
		var right:float=prop.position.x+edge
		if start<=left and next>left:next=left
		elif start>=right and next<right:next=right
	return next

func _melee_clear(from:Vector2,to:Vector2)->bool:
	var lo=minf(from.x,to.x)
	var hi=maxf(from.x,to.x)
	var y=(from.y+to.y)/2-24
	for prop in props:
		if prop.destroyed or not prop.solid:continue
		var bounds:Rect2=prop.hit_bounds()
		if prop.position.x>lo and prop.position.x<hi and y>=bounds.position.y and y<=bounds.end.y:return false
	return true

func _can_finish()->bool:
	for d in enemies:
		var dx=(d.position.x-player.position.x)*player.facing
		if d.finishable() and dx>=-2 and dx<=32 and absf(d.position.y-player.position.y)<30 and _melee_clear(player.position,d.position):
			return true
	return false

func _attack_environment(kind:String,damage:int,reach:float)->float:
	# A finisher cannot damage scenery or pass through a solid barrier.
	var direction:int=player.facing
	var from:Vector2=player.position
	var top:float=from.y-42
	var bottom:float=from.y+12
	if kind=="uppercut":
		top=from.y-70
		bottom=from.y-8
	elif kind=="plunge":
		top=from.y-24
		bottom=from.y+65
	elif kind=="bash":
		top=from.y-36
		bottom=from.y-6
	var targets:Array[Dictionary]=[]
	for prop in props:
		if prop.destroyed:continue
		var bounds:Rect2=prop.hit_bounds()
		var center_distance=(prop.position.x-from.x)*direction
		var near_distance=maxf(0,center_distance-bounds.size.x/2)
		if center_distance>=-2 and near_distance<=reach and bounds.position.y<bottom and bounds.end.y>top:
			targets.append({"prop":prop,"distance":near_distance})
	targets.sort_custom(func(a,b):return a.distance<b.distance)
	var enemy_reach=reach
	for entry in targets:
		var prop=entry.prop
		if entry.distance>enemy_reach:break
		if kind=="finisher":
			if prop.solid:return minf(enemy_reach,entry.distance)
			continue
		if prop.strike(damage,direction):
			var point:Vector2=prop.position+Vector2(0,-prop.size.y*0.6)
			audio.cue("wood_break" if prop.destroyed else "wood_hit",point)
			combat_fx.emit_burst("dust",point,direction)
			player.hitstop=maxf(player.hitstop,0.025 if prop.destroyed else 0.016)
			_shake(1.4 if prop.destroyed else 0.6,0.1)
			if prop.solid:
				# An intact barrier absorbs this swing even if it breaks.
				enemy_reach=minf(enemy_reach,entry.distance)
				break
	return enemy_reach

func _section_clear(i:int) -> bool:
	for enemy in enemies:
		for data in ENCOUNTERS[i]:
			if is_equal_approx(enemy.home_x,float(data[0])) and enemy.hp>0:
				return false
	return true

func _update_parallax() -> void:
	if far_layer==null:return
	var t=clampf((camera.position.x-160.0)/(world_width-320.0),0,1)
	far_layer.position.x=roundf(-320*t)
	mid_layer.position.x=roundf(-430*t)

func _process(delta:float) -> void:
	if Input.is_action_just_pressed("reset"):
		reset()
	particles_time+=delta
	player.position.x=clampf(player.position.x,10,world_width-10)
	camera.position.x=roundf(clampf(player.position.x,160,world_width-160))
	_update_parallax()
	_update_feedback(delta)
	for i in GATES.size():
		if not gate_open[i] and _section_clear(i):
			gate_open[i]=true
			_sync_gates()
			_status("Gate opened")
			audio.cue("gate",Vector2(GATES[i],100))
	for i in range(checkpoint+1,CHECKPOINTS.size()):
		if player.position.x>=CHECKPOINTS[i].x and gate_open[i-1] and player.is_on_floor() and player.hp>0:
			checkpoint=i
			area_index=i
			player.hp=5
			player.stamina=100
			_status("Checkpoint reached")
			audio.cue("checkpoint",player.position)
	if player.position.y>230 and player.hp>0:
		player.hp=0
		player.begin("death")
		_status("Fallen — press R to retry checkpoint")
		audio.cue("fall",player.position)
	if player.hp<=0:
		status.text="Fallen — R to retry checkpoint"
	else:
		status_timer=maxf(0,status_timer-delta)
		if status_timer==0:status.text=""
		if player.position.x>finish_x and _section_clear(ENCOUNTERS.size()-1) and gate_open.all(func(v):return v):
			if not finished:audio.cue("victory",player.position)
			finished=true
			status.text="FORTRESS CLEARED — R to replay"
	fx_time=maxf(0,fx_time-delta)
	var alive_count=0
	for enemy in enemies:
		if enemy.hp>0:alive_count+=1
	# Earlier defeated enemies remain in array during the current run.
	hud.text="Sacred Oath   HP %d/5   GUARD %d%%   %d/%d" %[player.hp,int(player.stamina),TOTAL_DEFENDERS-alive_count,TOTAL_DEFENDERS]
	area_label.text="01  /  "+STAGE_NAMES[area_index]
	banner_time=maxf(0,banner_time-delta)
	status.visible=banner_time<=0 or player.hp<=0 or finished
	var boss_active=false
	for enemy in enemies:
		if enemy.kind=="commander" and enemy.hp>0 and absf(enemy.position.x-player.position.x)<145:
			boss_active=player.hp>0 and not finished
			if boss_active and not duel_started:
				duel_started=true
				enemy.salute_time=0.46
				_banner("THE COMMANDER")
	audio.set_boss_active(boss_active)
	queue_redraw()

func _draw() -> void:
	# Render masonry art on the same platform rectangles used for physics.
	if masonry!=null:
		for rect in platforms:
			var visible_left=camera.position.x-180 if camera!=null else 0.0
			var visible_right=camera.position.x+180 if camera!=null else 360.0
			var left=maxf(rect.position.x,rect.position.x+floorf((visible_left-rect.position.x)/144)*144)
			while left<minf(visible_right,rect.end.x):
				var width=minf(144,rect.end.x-left)
				var source=Rect2(0,0,width*2,minf(rect.size.y,36)*2)
				draw_texture_rect_region(masonry,Rect2(left,rect.position.y,width,rect.size.y),source,Color(0.84,0.76,0.70))
				left+=width
			draw_rect(Rect2(rect.position.x,rect.end.y-1,rect.size.x,1),Color("#352826"))
	# Exit flag.
	draw_rect(Rect2(finish_x+11,108,4,36),Color("#45322C"))
	draw_rect(Rect2(finish_x+15,110,21,21),Color("#D2C09C"))
	draw_rect(Rect2(finish_x+23,112,3,17),Color("#9A3329"))
	draw_rect(Rect2(finish_x+17,118,15,3),Color("#9A3329"))
	for i in GATES.size():
		var x=GATES[i]
		draw_rect(Rect2(x-9,45,19,13 if gate_open[i] else 99),Color("#50382f"))
		draw_rect(Rect2(x-10,44,21,4),Color("#a17c59"))
		# Open gates show the raised iron teeth, not an invisible barrier.
		var bottom=58 if gate_open[i] else 143
		draw_rect(Rect2(x-4,0,8,bottom),Color("#382d2d"))
		for j in range(0,bottom,10):
			draw_rect(Rect2(x-5,j,10,2),Color("#8c735e"))
		draw_rect(Rect2(x-2,bottom-6,4,5),Color("#d9b984") if gate_open[i] else Color("#a35c44"))
	for cp in CHECKPOINTS:
		var x=cp.x-20
		draw_rect(Rect2(x,105,2,39),Color("#60422e"))
		for j in range(18):
			var wobble=roundi(sin(particles_time*2.1+j*0.3)*1.2)
			draw_rect(Rect2(x+3+wobble,107+j,11-j/3,1),Color("#c4b090") if cp.x<=CHECKPOINTS[checkpoint].x else Color("#78685b"))
		draw_rect(Rect2(x+6,111,2,10),Color("#923f35"))
	# Ash drifts through the view with restrained, sparse highlights.
	if camera!=null:
		for i in range(35):
			var left=camera.position.x-160
			var px=left+fposmod(i*71.0-particles_time*(4+i%3),320)
			var py=fposmod(i*37.0-particles_time*(2+i%4),144)
			draw_rect(Rect2(roundf(px),roundf(py),1,1),Color(0.96,0.75,0.46,0.40 if i%4==0 else 0.15))
