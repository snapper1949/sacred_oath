extends Node2D

signal commander_event(cue:String, origin:Vector2, facing:int)
var lunging=false
var recovery_length=0.0
var salute_time=0.0

signal arrow_requested(origin: Vector2, aim: Vector2)
signal sound_event(cue: String, where: Vector2)
var hitstop=0.0
var swing_sent=false
const DEFEAT_FLASH_DURATION=0.22
var defeat_flash_remaining=0.0
var flash_material:ShaderMaterial

func _update_defeat_flash(delta:float)->void:
	defeat_flash_remaining=maxf(0,defeat_flash_remaining-delta)
	if flash_material:
		flash_material.set_shader_parameter("flash_strength",clampf(defeat_flash_remaining/DEFEAT_FLASH_DURATION,0.0,1.0))

var last_step_frame=-1
var kind = "swordsman"
var hd_visuals=false
var enhanced_combat=false
var power_attack=false
var attack_serial=0
var reaction_direction=0
var reaction_strength=0.0
var interrupt_lockout=0.0
var hp = 5
var max_hp = 5
var shielded = false
var target: CharacterBody2D
var direction = -1
var cooldown = 0.35
var windup = 0.0
var recovery = 0.0
var stagger = 0.0
var knockback_velocity=0.0
var knockdown=0.0
var knockdown_grounded=false
var guard_recoil=0.0
var reaction_age=0.0
var platform_left=-INF
var platform_right=INF
var obstacle_filter:Callable
var melee_clear:Callable
var encounter_active:Callable
var attack_permission:Callable
var approach_filter:Callable

func _request_attack()->void:
	if not attack_permission.is_valid() or attack_permission.call(self):
		_begin_attack()


func _bounded(x:float) -> float:
	var limited=clampf(x,maxf(home_x-patrol_radius,platform_left),minf(home_x+patrol_radius,platform_right))
	return obstacle_filter.call(self,limited) if obstacle_filter.is_valid() else limited

func react(attack_kind:String,dir:int) -> void:
	if hp<=0 and not enhanced_combat:return
	var power=95.0 if attack_kind in ["charged","light5","plunge"] else (78.0 if attack_kind in ["heavy","bash","charged_quick"] else 22.0)
	if enhanced_combat:
		power=142.0 if attack_kind in ["charged","light5","plunge","finisher"] else (108.0 if attack_kind in ["heavy","bash","charged_quick"] else 46.0)
		reaction_direction=dir
		reaction_strength=4.0 if power>=100 else 2.0
	knockback_velocity=dir*power*(0.28 if enhanced_combat and kind=="commander" else (0.35 if kind=="commander" else 1.0))
	if hp>0 and attack_kind in ["charged","light5","plunge"] and kind!="commander":
		knockdown=0.75
		knockdown_grounded=false
		stagger=maxf(stagger,knockdown)

func is_enraged()->bool:
	return enhanced_combat and kind=="commander" and hp<=max_hp/2.0

func _begin_attack()->void:
	attack_serial+=1
	swing_sent=false
	power_attack=kind=="commander" and (attack_serial%2==0 or (is_enraged() and attack_serial%3==0))
	if enhanced_combat and kind=="commander":
		lunging=is_enraged() and not power_attack
		attack_length=0.53 if is_enraged() else 0.63
		if power_attack:attack_length+=0.12
		if lunging:attack_length=0.61
	windup=attack_length

func finishable() -> bool:
	return hp>0 and hp<=2 and (stagger>0 or knockdown>0) and kind!="commander"
var flash = 0.0
var elapsed = 0.0
var death_elapsed = 0.0
var hits = 0
var home_x = 0.0
var patrol_radius = 42.0
var sprite: Sprite2D
var textures: Dictionary = {}
var attack_length = 0.45
var moving = false
var idle_frames = 12
var idle_phase = 0.0
const IDLE_FPS = 8.0

func _ready() -> void:
	home_x = position.x
	idle_frames = 12 if kind == "swordsman" else 16
	# Offset each defender so groups do not sway in unison.
	idle_phase = fposmod(home_x * 0.017, idle_frames / IDLE_FPS)
	shielded = kind == "shield" or kind == "commander"
	max_hp = 12 if kind=="commander" else (3 if kind == "archer" else 5)
	if enhanced_combat and kind=="commander":max_hp=28
	hp = max_hp
	attack_length = 0.78 if kind=="commander" else (0.65 if kind=="archer" else (0.57 if shielded else 0.40))
	if kind=="commander":
		idle_frames=16
		patrol_radius=100
	if enhanced_combat:
		patrol_radius=240 if kind=="commander" else (26 if kind=="archer" else 146)
		attack_length=0.46 if kind=="archer" else (0.45 if shielded else 0.32)
		cooldown=0.12
	sprite = Sprite2D.new()
	sprite.position = Vector2(0,-28)
	sprite.scale=Vector2(0.5,0.5) if hd_visuals else Vector2.ONE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.hframes = 4
	flash_material=ShaderMaterial.new()
	flash_material.shader=preload("res://shaders/character_flash.gdshader")
	flash_material.set_shader_parameter("flash_color",Color("#ff3030"))
	sprite.material=flash_material
	add_child(sprite)
	for clip in ["idle","walk","attack","hurt"]:
		textures[clip] = load(("res://assets/hd/enemies/" if hd_visuals else "res://assets/enemies/")+kind+"_"+clip+".png")
	_show("idle",0)

func _show(clip:String,frame:int) -> void:
	sprite.texture=textures[clip]
	sprite.hframes=idle_frames if clip=="idle" else 4
	sprite.frame=clampi(frame,0,sprite.hframes-1)
	sprite.flip_h=direction<0
	sprite.modulate=Color(1.35,1.25,1.2) if flash>0 else Color.WHITE
	var recoil=-direction*roundf(guard_recoil*12)
	if enhanced_combat:
		recoil+=reaction_direction*roundf(reaction_strength*maxf(0,1-reaction_age/0.20))
	sprite.position=Vector2(recoil,-28)

func _idle_frame() -> int:
	return int((elapsed+idle_phase)*IDLE_FPS)%idle_frames

func _process(delta:float) -> void:
	_update_defeat_flash(delta)
	if hitstop>0:
		hitstop=maxf(0,hitstop-delta)
		return
	elapsed+=delta
	flash=maxf(0,flash-delta)
	guard_recoil=maxf(0,guard_recoil-delta)
	reaction_age+=delta
	interrupt_lockout=maxf(0,interrupt_lockout-delta)
	queue_redraw()
	if hp<=0:
		if enhanced_combat and absf(knockback_velocity)>0.1:
			position.x=_bounded(position.x+knockback_velocity*delta)
			knockback_velocity=move_toward(knockback_velocity,0,440*delta)
		death_elapsed+=delta
		if enhanced_combat and kind=="commander":
			if death_elapsed-delta<0.76 and death_elapsed>=0.76:
				commander_event.emit("fall",position,direction)
			_show("hurt",0 if death_elapsed<0.14 else (1 if death_elapsed<0.30 else (2 if death_elapsed<0.76 else 3)))
		else:
			_show("hurt",mini(3,1+int(death_elapsed*7)))
		return
	if not is_instance_valid(target) or target.hp<=0:
		_show("idle",_idle_frame())
		return
	if encounter_active.is_valid() and not encounter_active.call(self):
		# Guards behind unopened gates remain visible and idle but cannot
		# begin or continue threats into the previous sector.
		windup=0.0
		recovery=0.0
		moving=false
		_show("idle",_idle_frame())
		return
	if absf(knockback_velocity)>0.1:
		position.x=_bounded(position.x+knockback_velocity*delta)
		knockback_velocity=move_toward(knockback_velocity,0,(440 if enhanced_combat else 350)*delta)
	if knockdown>0:
		knockdown=maxf(0,knockdown-delta)
		stagger=maxf(0,stagger-delta)
		var frame=0 if knockdown>0.65 else (1 if knockdown>0.55 else (2 if knockdown>0.43 or knockdown<0.17 else 3))
		if frame==3 and not knockdown_grounded:
			knockdown_grounded=true
			sound_event.emit("land",position)
		_show("hurt",frame)
		return
	if stagger>0:
		stagger=maxf(0,stagger-delta)
		_show("hurt",0 if reaction_age<0.12 else (2 if enhanced_combat and stagger<0.1 else 1))
		return
	if windup>0:
		var before=windup
		windup=maxf(0,windup-delta)
		if kind!="archer" and not swing_sent and windup<=(0.22 if kind=="commander" else 0.11):
			swing_sent=true
			sound_event.emit("heavy_swing" if kind=="commander" else "slash",position)
		if enhanced_combat and kind=="commander":
			# Face locks on commitment. Integrate only the last part of the
			# windup so the lunge travels the same distance at low frame rates.
			var travel=30.0 if lunging else ((14.0 if is_enraged() else 10.0) if power_attack else 0.0)
			var step=minf(before,0.17)-minf(windup,0.17)
			if step>0:
				position.x=_bounded(position.x+direction*travel*step/0.17)
			var progress=1.0-windup/attack_length
			_show("attack",2 if windup<=0 else (1 if power_attack and progress>0.15 else 0))
			if windup>0:
				sprite.position.x-=direction*roundf((5 if lunging else 3)*sin(progress*PI))
				if lunging:sprite.position.y+=roundf(2*sin(progress*PI))
			else:
				commander_event.emit("cleave" if power_attack else "thrust",position,direction)
		else:
			_show("attack",1 if windup>attack_length*0.45 else 2)
		if windup<=0:
			hits+=1
			if kind=="archer":
				arrow_requested.emit(position+Vector2(direction*12,-29),target.position+Vector2(0,-21))
			elif absf(target.position.x-position.x)<(54 if enhanced_combat and kind=="commander" else (48 if kind=="commander" else 39)) and absf(target.position.y-position.y)<30 and (target.position.x-position.x)*direction>=-2 and (not melee_clear.is_valid() or melee_clear.call(position,target.position)):
				var strong=power_attack if enhanced_combat and kind=="commander" else shielded and hits%3==0
				var damage=2 if kind=="commander" and (power_attack if enhanced_combat else hits%2==0) else 1
				var outcome: String=target.receive_hit(damage,position.x,strong)
				if outcome=="parried":
					stagger=0.42 if enhanced_combat and kind=="commander" else 0.6
					reaction_age=0
					if enhanced_combat:
						knockback_velocity=-direction*(45.0 if kind=="commander" else 92.0)
						reaction_direction=-direction
						reaction_strength=3.0
				elif enhanced_combat and outcome in ["blocked","guard_break"]:
					knockback_velocity=-direction*28.0
			recovery=0.60 if kind=="commander" else (0.22 if kind=="swordsman" else 0.35)
			cooldown=0.85 if kind=="swordsman" else 1.35
			if enhanced_combat:
				recovery=(0.21 if is_enraged() else 0.35) if kind=="commander" else (0.15 if kind=="swordsman" else 0.25)
				cooldown=(0.25 if is_enraged() else 0.42) if kind=="commander" else (0.30 if kind=="swordsman" else (0.48 if kind=="shield" else 0.72))
			recovery_length=recovery
		return
	if recovery>0:
		recovery=maxf(0,recovery-delta)
		if enhanced_combat and kind=="commander" and recovery>recovery_length*0.52:
			_show("attack",2)
			sprite.position.x+=direction*roundf(4*recovery/recovery_length)
		else:
			_show("attack",3)
		return
	var dx: float=target.position.x-position.x
	var dy: float=target.position.y-position.y
	direction=-1 if dx<0 else 1
	cooldown=maxf(0,cooldown-delta)
	moving=false
	if kind=="archer":
		if absf(dx)<(178 if enhanced_combat else 135) and absf(dy)<75 and cooldown<=0:
			_request_attack()
	elif absf(dx)<(230 if enhanced_combat and kind=="commander" else (174 if enhanced_combat else (160 if kind=="commander" else 112))) and absf(dy)<30:
		# Odd attacks that are not multiples of three become long thrusts.
		var ready_lunge=is_enraged() and (attack_serial+1)%2!=0 and (attack_serial+1)%3!=0
		if salute_time>0 and absf(dx)>75:
			salute_time=maxf(0,salute_time-delta)
			_show("attack",1)
			return
		salute_time=0
		if absf(dx)>(68 if ready_lunge else (38 if kind=="commander" else 28)):
			var next=_bounded(position.x+direction*((76 if is_enraged() else 58) if enhanced_combat and kind=="commander" else ((47 if shielded else 79) if enhanced_combat else (36 if kind=="commander" else (28 if shielded else 47))))*delta)
			if approach_filter.is_valid():next=approach_filter.call(self,next)
			moving=absf(next-position.x)>0.01
			position.x=next
		elif cooldown<=0:
			_request_attack()
	if windup>0:
		_show("attack",0)
	else:
		if moving:
			var frame=int(elapsed*10)%4
			_show("walk",frame)
			if frame!=last_step_frame and frame%2==0:sound_event.emit("step"+str(frame),position)
			last_step_frame=frame
		else:
			_show("idle",_idle_frame())

func strike(attack_kind:String,damage:int) -> bool:
	if hp<=0:return false
	# Heavy/counter bypass guarding; flanking or attacking during windup/recovery
	# also opens a window. Normal frontal blows against a standing shield fail.
	var front=true
	if is_instance_valid(target):
		front=(target.position.x-position.x)*direction>=-2
	if shielded and front and attack_kind not in ["heavy","counter","bash","charged","charged_quick","finisher"] and stagger<=0 and windup<=0 and recovery<=0:
		flash=0.12
		guard_recoil=0.15
		if enhanced_combat:
			knockback_velocity=-direction*32
			reaction_direction=-direction
			reaction_strength=2.5
			reaction_age=0
		return false
	var was_enraged=is_enraged()
	hp=maxi(0,hp-damage)
	if hp>0 and is_enraged() and not was_enraged:
		commander_event.emit("rage",position,direction)
	if hp==0:
		defeat_flash_remaining=DEFEAT_FLASH_DURATION
		_update_defeat_flash(0.0)
	reaction_age=0
	stagger=0.85 if attack_kind=="bash" else (0.65 if attack_kind in ["heavy","charged","charged_quick","light5","plunge"] else 0.38)
	# The commander cannot be stun-locked by ordinary blows, especially
	# during an already telegraphed power attack. Heavy/counter/charge disrupt.
	var strong_interrupt=attack_kind in ["heavy","charged","charged_quick","counter"]
	var commander=enhanced_combat and kind=="commander"
	# Prevent relentless heavy-attack spam from resetting every boss windup.
	# A successful interruption creates a short poise window. Damage still
	# lands; the player must respect the next telegraph and spacing/parry.
	var armored=commander and (interrupt_lockout>0 or (power_attack and windup>0 and not strong_interrupt))
	if commander:
		stagger=0.0 if armored else (0.36 if strong_interrupt else 0.16)
		if not armored and strong_interrupt:interrupt_lockout=1.28
	if not armored:
		windup=0
		recovery=0
		cooldown=maxf(cooldown,0.20 if enhanced_combat else 0.35)
	flash=0.12
	death_elapsed=0
	return true

func _draw() -> void:
	if hp<=0:return
	var bar_y = -62 if kind=="commander" else -53
	draw_rect(Rect2(-12,bar_y,24,3),Color("#29232A"))
	draw_rect(Rect2(-11,bar_y+1,22.0*hp/max_hp,1),Color("#E96B45") if is_enraged() else Color("#BF5145"))
	if kind=="commander" and interrupt_lockout>0:draw_rect(Rect2(-12,bar_y,24,3),Color("#E3B36E"),false,0.5)
	if windup>0:
		# A compact timing line fills toward the impact frame; red indicates
		# the commander's guard-breaking power swing.
		if lunging:
			for i in range(3):
				var x=direction*(20+i*10)
				draw_polyline(PackedVector2Array([Vector2(x,-6),Vector2(x+direction*4,-3),Vector2(x,0)]),Color("#ffd36d"),1.5)
		var progress=clampf(1.0-windup/maxf(0.01,attack_length),0.0,1.0)
		var warning=Color("#ff744d") if power_attack else Color("#ffd36d")
		draw_rect(Rect2(-12,bar_y-4,24,2),Color("#35282b"))
		draw_rect(Rect2(-12,bar_y-4,24*progress,2),warning)
		draw_string(ThemeDB.fallback_font,Vector2(-4 if power_attack else -2,bar_y-6),"!!" if power_attack else "!",HORIZONTAL_ALIGNMENT_LEFT,-1,10,warning)
