extends CharacterBody2D

signal attacked(kind: String, damage: int, reach: float)
signal status_changed(message: String)
signal sound_event(cue: String, where: Vector2)
signal defense_event(outcome: String, where: Vector2, dir: int)
signal motion_echo(texture:Texture2D, count:int, frame:int, where:Vector2, flip:bool, scale:Vector2)
# Contact poses are authored keyframes, not uniformly spaced movie frames.
const CONTACT_FRAME={"light1":4,"light2":3,"light3":3,"heavy":4,"air_attack":3,"counter":2,"light4":2,"light5":1,"uppercut":2,"plunge":1,"charged":1,"charged_quick":3,"finisher":1}
const ATTACK_DRIVE={"light1":22.0,"light2":18.0,"light3":28.0,"light4":18.0,"light5":35.0,"heavy":32.0,"uppercut":12.0,"charged":42.0,"charged_quick":30.0}
const BUFFER_WINDOW=0.14
var pending_action=""
var pending_time=0.0
var echo_count=0
var land_duration=0.18
var landing_speed=0.0

const SPEED = 120.0
const GRAVITY = 1056.0
const JUMP = 338.0
const MAX_HP = 5
const ATTACKS = {
	"light1": [0.40, 0.15, 1, 38.0], "light2": [0.30, 0.10, 1, 38.0],
	"light3": [0.35, 0.15, 2, 42.0], "heavy": [0.75, 0.30, 3, 45.0],
	"air_attack": [0.40, 0.15, 1, 38.0], "counter": [0.30, 0.10, 2, 44.0],
	"light4": [0.38, 0.20, 1, 42.0], "light5": [0.55, 0.22, 3, 48.0],
	"uppercut": [0.40, 0.20, 2, 38.0], "plunge": [0.48, 0.14, 2, 42.0],
	"charged": [0.72, 0.28, 5, 54.0],
	"charged_quick": [0.46, 0.15, 3, 43.0], "finisher": [0.52, 0.15, 2, 32.0]
}
var hp = MAX_HP
var stamina = 100.0
var facing = 1
var state = "idle"
var state_time = 0.0
var invulnerable = 0.0
var counter_window = 0.0
var guard_time = 0.0
# The original six-pose atlas mixes raise/brace and hit-recoil keyframes.
# Play the impact poses only when receive_hit confirms a real block.
const GUARD_STEP=0.045
const GUARD_HOLD_FRAME=3
const GUARD_RELEASE_STEP=0.04
const GUARD_RECOIL_DURATION=0.14
var guard_recoil_time=0.0
var guard_release_from=0
var guard_was_held=false
var coyote = 0.0
var jump_buffer = 0.0
var queued_combo = false
var attack_sent = false
var swing_sent = false
const CHARGE_FLASH_DURATION=0.18
var charge_flash_remaining=0.0
var flash_material:ShaderMaterial

func _update_charge_flash(delta:float)->void:
	charge_flash_remaining=maxf(0.0,charge_flash_remaining-delta)
	if flash_material:
		flash_material.set_shader_parameter("flash_strength",clampf(charge_flash_remaining/CHARGE_FLASH_DURATION,0.0,1.0))

var air_used = false
var jump_time = 0.0
var sprite: Sprite2D
var clips: Dictionary = {}
var hd_visuals=false
var enhanced_combat=false
var hurt_duration=0.25
var contact_recoil=0.0
var contact_recoil_velocity=0.0
func recoil_on_guard()->void:
	# Weapon bounce without interrupting the authored swing or combo buffer.
	contact_recoil_velocity=-facing*68.0
	contact_recoil=0.13
	hitstop=maxf(hitstop,0.025)

var hitstop=0.0
var buffered_jump=false
var finisher_query: Callable
const QUICK_CHARGE_THRESHOLD = 0.40
const HEAVY_CHARGE_THRESHOLD = 0.65
const QUICK_CHARGE_COST = 12.0
const HEAVY_CHARGE_COST = 25.0
var held_attack=""
var held_seconds=0.0
var attack_request=""
var request_time=0.0
var request_direction=""
var suppress_attack_until_release=false

func charge_threshold()->float:
	return QUICK_CHARGE_THRESHOLD if held_attack=="light" else HEAVY_CHARGE_THRESHOLD

func charge_ratio()->float:
	return clampf(held_seconds/charge_threshold(),0,1) if held_attack!="" else 0.0

func cancel_attack_input()->void:
	held_attack=""
	held_seconds=0.0
	attack_request=""
	request_time=0.0
	queued_combo=false
	suppress_attack_until_release=true
	if state=="charge":begin("idle" if is_on_floor() else "jump")

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		cancel_attack_input()

func _sample_attack_input(delta:float)->void:
	var light_down=Input.is_action_pressed("light")
	var heavy_down=Input.is_action_pressed("heavy")
	if suppress_attack_until_release:
		if not light_down and not heavy_down:suppress_attack_until_release=false
		return
	request_time=maxf(0,request_time-delta)
	if request_time==0:attack_request=""
	if state in ["hurt","death","guard_break","block"] or (Input.is_action_pressed("block") and state!="parry"):
		if held_attack!="" or attack_request!="":cancel_attack_input()
		return
	if held_attack=="":
		# First button owns the gesture until release. A second button cannot
		# launch an attack on top of it.
		if Input.is_action_just_pressed("light"):held_attack="light"
		elif Input.is_action_just_pressed("heavy"):held_attack="heavy"
		if held_attack!="":held_seconds=0.0
	if held_attack=="":return
	if Input.is_action_pressed(held_attack):
		var before=charge_ratio()
		held_seconds+=delta
		if before<1.0 and charge_ratio()>=1.0:
			charge_flash_remaining=CHARGE_FLASH_DURATION
			_update_charge_flash(0.0)
			sound_event.emit("parry",position)
			status_changed.emit("QUICK READY" if held_attack=="light" else "HEAVY READY")
		return
	var charged=charge_ratio()>=1.0
	attack_request=held_attack+("_charged" if charged else "")
	request_direction="up" if Input.is_action_pressed("attack_up") else ("down" if Input.is_action_pressed("attack_down") else "")
	request_time=BUFFER_WINDOW
	held_attack=""
	held_seconds=0.0

func _consume_attack(grounded:bool)->bool:
	if attack_request=="":return false
	var request=attack_request
	attack_request=""
	request_time=0
	if not grounded and air_used:return false
	if not grounded:air_used=true
	var next="heavy" if request.begins_with("heavy") else "light1"
	if request=="light_charged" and _spend(QUICK_CHARGE_COST):next="charged_quick"
	elif request=="heavy_charged" and _spend(HEAVY_CHARGE_COST):next="charged"
	elif request.begins_with("light"):
		if grounded and counter_window>0:
			counter_window=0
			next="counter"
		elif request_direction=="down":next="plunge"
		elif grounded:next="uppercut" if request_direction=="up" else "light1"
		else:next="air_attack"
	begin(next)
	return true
func _spend(cost:float) -> bool:
	if stamina < cost:
		status_changed.emit("Not enough stamina")
		return false
	stamina -= cost
	return true

func _capture_recovery_input() -> void:
	if Input.is_action_just_pressed("block"):
		pending_action="block"
		pending_time=BUFFER_WINDOW

func _echo() -> void:
	motion_echo.emit(sprite.texture,sprite.hframes,sprite.frame,position+sprite.position,sprite.flip_h,sprite.scale)

var step_distance=0.0
var step_index=0
var last_step_x=0.0

func _ready() -> void:
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(18, 43)
	shape.shape = rect
	shape.position = Vector2(0, -21.5)
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.position = Vector2(0, -28)
	sprite.scale=Vector2(0.5,0.5) if hd_visuals else Vector2.ONE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flash_material=ShaderMaterial.new()
	flash_material.shader=preload("res://shaders/character_flash.gdshader")
	sprite.material=flash_material
	add_child(sprite)
	var art_root="res://assets/hd/sprites/" if hd_visuals else "res://assets/sprites/"
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(art_root+"manifest.json"))
	for key in manifest.animations:
		var m: Dictionary = manifest.animations[key]
		clips[key] = {"texture": load(art_root + m.file), "count": int(m.count), "fps": float(m.fps), "loop": bool(m.loop)}
	_show("idle", 0)
	last_step_x=position.x

func begin(next: String) -> void:
	state = next
	state_time = 0
	attack_sent = false
	swing_sent = false
	queued_combo = false
	echo_count=0
	if next in ["hurt","death","guard_break"]:
		cancel_attack_input()
		contact_recoil=0
		contact_recoil_velocity=0
		pending_action=""
		pending_time=0
		buffered_jump=false
	guard_recoil_time=0.0
	if next == "block":
		guard_time = 0.0

func _guard_frame() -> int:
	return mini(GUARD_HOLD_FRAME,int((state_time+0.00001)/GUARD_STEP))

func _release_frame() -> int:
	return maxi(0,guard_release_from-int(state_time/GUARD_RELEASE_STEP))

func _enter_guard(fresh:bool,raised:int=0) -> void:
	begin("block")
	state_time=clampi(raised,0,GUARD_HOLD_FRAME)*GUARD_STEP
	# Returning from a parry, guard break, or a held guard does not
	# create a second perfect-parry window without a new press.
	guard_time=0.0 if fresh else 0.151
	if pending_action=="block":
		pending_action=""
		pending_time=0.0
	velocity.x=0.0

func _release_guard() -> void:
	var raised=GUARD_HOLD_FRAME if guard_recoil_time>0 else _guard_frame()
	begin("guard_release")
	guard_release_from=raised

func _show(clip: String, frame: int) -> void:
	var data: Dictionary = clips[clip]
	sprite.texture = data.texture
	sprite.hframes = data.count
	sprite.frame = clampi(frame, 0, data.count - 1)
	sprite.flip_h = facing < 0

func _animate() -> void:
	var clip = state
	if state=="block":
		var f=_guard_frame()
		if guard_recoil_time>0:
			f=4 if guard_recoil_time>0.07 else 5
		_show("block",f)
		return
	if state=="guard_release":
		_show("block",_release_frame())
		return
	if state=="parry":
		# No neutral-to-raised rewind at the moment of contact.
		var f=2 if state_time<0.045 else (3 if state_time<0.12 else 4)
		if state_time>=0.24 and not Input.is_action_pressed("block"):f=5
		_show("parry",f)
		return
	if state == "jump":
		if velocity.y>130 and clips.has("landing"):
			_show("landing",0)
			return
		var f = 1 if velocity.y < -120 else (2 if velocity.y < -30 else (3 if velocity.y < 45 else 4))
		_show("jump", f)
		return
	if state == "land":
		if clips.has("landing"):
			var f=1 if state_time<land_duration*0.42 else (2 if state_time<land_duration*0.8 else 3)
			_show("landing",f)
		else:
			_show("jump",5)
		return
	if state == "charge":
		if clips.has("charge_hold"):
			_show("charge_hold",mini(3,int(charge_ratio()*4)))
		else:
			_show("heavy",1 if charge_ratio() < 1.0 else 2)
		return
	var aliases={"light4":"uppercut","light5":"plunge","charged":"charged_release","charged_quick":"light3","finisher":"finishing_cut"}
	clip=aliases.get(state,state)
	var fallback={"uppercut":"light3","plunge":"air_attack","charged_release":"heavy","finishing_cut":"counter"}
	if not clips.has(clip):clip=fallback.get(clip,"idle")
	var data: Dictionary = clips[clip]
	var index = int(state_time * data.fps)
	if ATTACKS.has(state):
		index=attack_frame(state_time,data.count)
	if data.loop:
		index %= int(data.count)
	_show(clip, index)

func attack_frame(t:float,count:int) -> int:
	var a:Array=ATTACKS[state]
	var active=clampi(CONTACT_FRAME.get(state,2),1,count-1)
	var contact:float=a[1]
	if t<contact:
		# Slow anticipation; accelerate into the contact pose.
		return mini(active-1,int(pow(clampf(t/contact,0,1),1.22)*active))
	var after=clampf((t-contact)/maxf(0.01,float(a[0])-contact),0,1)
	# Impact pose held initially, then the recovery frames advance.
	return mini(count-1,active+int(pow(after,1.25)*(count-active)))

func _physics_process(delta: float) -> void:
	_update_charge_flash(delta)
	_sample_attack_input(delta)
	var guard_held=Input.is_action_pressed("block")
	var guard_edge=guard_held and not guard_was_held
	guard_was_held=guard_held
	if hitstop>0:
		hitstop=maxf(0,hitstop-delta)
		buffered_jump=buffered_jump or Input.is_action_just_pressed("jump")
		_capture_recovery_input()
		if guard_edge:
			pending_action="block"
			pending_time=BUFFER_WINDOW
		return
	var jump_pressed=Input.is_action_just_pressed("jump") or buffered_jump
	buffered_jump=false
	state_time += delta
	guard_recoil_time=maxf(0,guard_recoil_time-delta)
	pending_time=maxf(0,pending_time-delta)
	if pending_time==0:pending_action=""
	invulnerable = maxf(0.0, invulnerable - delta)
	counter_window = maxf(0.0, counter_window - delta)
	sprite.modulate.a = 0.4 if invulnerable > 0 and state != "death" and int(invulnerable*16) % 2 == 0 else 1.0
	var axis = Input.get_axis("move_left", "move_right")
	var fresh_guard=guard_edge or Input.is_action_just_pressed("block") or (pending_action=="block" and pending_time>0)
	var grounded = is_on_floor()
	if grounded:
		coyote = 0.1
		air_used = false
	else:
		coyote = maxf(0.0, coyote - delta)
		velocity.y += GRAVITY * delta
	if jump_pressed:
		jump_buffer = 0.1
	else:
		jump_buffer = maxf(0.0, jump_buffer - delta)
	if Input.is_action_just_released("jump") and velocity.y < -120:
		velocity.y = -120
	if state not in ["block","parry","guard_break","charge","charged","charged_quick"]:
		stamina = minf(100, stamina + delta * 20)
	if state == "death":
		velocity.x = move_toward(velocity.x, 0, 500*delta)
	elif state == "hurt" or state == "guard_break":
		velocity.x = move_toward(velocity.x, 0, 350*delta)
		if state_time >= (hurt_duration if state == "hurt" else 0.75):
			begin("idle" if grounded else "jump")
	elif state == "charge":
		velocity.x=0 if grounded else axis*SPEED*0.7
		if guard_held and grounded and stamina>0:
			cancel_attack_input()
			_enter_guard(fresh_guard)
		elif _consume_attack(grounded):
			pass
		elif held_attack=="":
			begin("idle" if grounded else "jump")
	elif ATTACKS.has(state):
		var a: Array = ATTACKS[state]
		velocity.x = axis * SPEED * 0.7 if state == "air_attack" else move_toward(velocity.x, 0, 700*delta)
		if grounded and ATTACK_DRIVE.has(state):
			var contact:float=a[1]
			var drive:float=ATTACK_DRIVE[state]
			var phase=clampf((state_time-(contact-0.10))/0.14,0,1)
			# Quick step into the cut, then planted recovery.
			if state_time>contact-0.10 and state_time<contact+0.04:
				velocity.x=facing*drive*sin(PI*phase)
		if state_time>=float(a[0])-BUFFER_WINDOW:
			_capture_recovery_input()
		if state=="plunge" and not grounded:velocity.y=maxf(velocity.y,280.0)
		if state.begins_with("light") and state != "light5" and attack_request=="light":
			queued_combo = true
			attack_request=""
			request_time=0
		# The whoosh has its loudest part about 0.11–0.23s into the WAV.
		# Start it during the acceleration, never at the contact signal.
		var heavy_swing=state in ["heavy","charged","light5"]
		var lead=0.22 if heavy_swing else 0.11
		if not swing_sent and state_time>=maxf(0.0,float(a[1])-lead):
			swing_sent=true
			sound_event.emit("heavy_swing" if heavy_swing else "slash",position)
		if not attack_sent and state_time >= float(a[1]):
			attack_sent = true
			# Pose before damage and local hitstop: freeze at actual contact.
			_animate()
			if state in ["charged","charged_quick","light5","heavy","finisher"]:_echo()
			attacked.emit(state, int(a[2]), float(a[3]))
		if state_time >= float(a[0]):
			var next_combo = "light"+str(int(state.substr(5))+1) if state.begins_with("light") else "idle"
			if attack_request!="" and _consume_attack(grounded):
				pass
			elif queued_combo and grounded:
				begin(next_combo)
			else:
				begin("idle" if grounded else "jump")
	elif state == "parry":
		velocity.x = 0.0
		if attack_request=="light" and counter_window > 0:
			_consume_attack(grounded)
		elif state_time >= 0.30:
			if Input.is_action_pressed("block") and grounded and stamina>0:
				_enter_guard(false,GUARD_HOLD_FRAME)
			else:
				begin("idle" if grounded else "jump")
	elif state == "block":
		guard_time += delta
		velocity.x = 0
		if not grounded:
			begin("jump")
		elif not Input.is_action_pressed("block"):
			_release_guard()
	else:
		if absf(axis) > 0.1:
			facing = 1 if axis > 0 else -1
		velocity.x = move_toward(velocity.x, axis*SPEED, 1300*delta)
		if jump_buffer > 0 and coyote > 0:
			velocity.y = -JUMP
			coyote = 0.0
			jump_buffer = 0.0
			jump_time = 0
			begin("jump")
			sound_event.emit("jump",position)
		elif _consume_attack(grounded):
			pass
		elif held_attack!="" and held_seconds>=0.10 and (grounded or not air_used) and not guard_held:
			begin("charge")
		elif grounded and (fresh_guard or Input.is_action_pressed("block")) and stamina > 0:
			_enter_guard(fresh_guard,_release_frame() if state=="guard_release" else 0)
		elif state=="guard_release" and grounded and absf(axis)<=0.1 and state_time<(guard_release_from+1)*GUARD_RELEASE_STEP:
			pass
		elif state == "land" and state_time < land_duration:
			pass
		elif grounded and state != "jump":
			var next = "run" if absf(axis) > 0.1 else "idle"
			if next != state:
				begin(next)
		elif not grounded and state != "jump":
			begin("jump")
	# Contact recoil is additive to the pose timing and never moves sprite
	# registration during idle. The physics body absorbs the actual impulse.
	if enhanced_combat and contact_recoil>0:
		if state in ["block","light1","light2","light3","light4","light5","heavy","charged","charged_quick","counter","uppercut","plunge","air_attack"]:
			velocity.x=contact_recoil_velocity*clampf(contact_recoil/0.13,0,1)
		contact_recoil=maxf(0,contact_recoil-delta)
	var fall_speed=velocity.y
	move_and_slide()
	if not grounded and is_on_floor():
		sound_event.emit("land",position)
		if state == "jump":
			landing_speed=fall_speed
			land_duration=clampf(fall_speed/1400.0,0.10,0.21)
			begin("land")
	if is_on_floor() and state=="run":
		step_distance+=minf(absf(position.x-last_step_x),3.0)
		if step_distance>=24.0:
			step_distance=0
			sound_event.emit("step"+str(step_index%4),position)
			step_index+=1
	else:
		step_distance=0
	last_step_x=position.x
	if position.y > 240 and state != "death":
		hp = 0
		begin("death")
		status_changed.emit("Fallen — press R")
		sound_event.emit("fall",position)
	_animate()

func receive_hit(amount: int, source_x: float, heavy: bool = false, unblockable:bool=false) -> String:
	if state == "death" or invulnerable > 0:
		return "ignored"
	var frontal = (source_x-position.x)*facing >= 0
	if not unblockable and state == "block" and frontal and stamina > 0:
		if guard_time <= 0.15 and not heavy:
			stamina = minf(100, stamina+5)
			counter_window = 0.60
			begin("parry")
			_animate()
			status_changed.emit("PERFECT PARRY — attack")
			defense_event.emit("parry",position+Vector2(facing*10,-24),facing)
			return "parried"
		stamina = maxf(0, stamina - (35 if heavy else 15))
		if stamina <= 0 or heavy:
			begin("guard_break")
			velocity.x = -facing*(170 if enhanced_combat else 75)
			status_changed.emit("GUARD BROKEN")
			defense_event.emit("guard_break",position+Vector2(facing*9,-24),facing)
			return "guard_break"
		# Only a confirmed hit may enter the recoil art.
		guard_recoil_time=GUARD_RECOIL_DURATION
		if enhanced_combat:
			contact_recoil_velocity=-facing*62
			contact_recoil=0.13
		# Settle directly back into full guard even for an early heavy impact.
		state_time=maxf(state_time,GUARD_HOLD_FRAME*GUARD_STEP)
		_animate()
		status_changed.emit("BLOCKED")
		defense_event.emit("block",position+Vector2(facing*10,-24),facing)
		return "blocked"
	hp = maxi(0, hp-amount)
	var impact_power=95.0
	if enhanced_combat:
		impact_power=212.0 if heavy or amount>=2 else 142.0
		hurt_duration=0.46 if heavy or amount>=2 else 0.34
	velocity.x = impact_power if source_x < position.x else -impact_power
	invulnerable = 0.8
	if hp == 0:
		begin("death")
		status_changed.emit("Fallen — press R")
		defense_event.emit("fall",position+Vector2(0,-24),int(signf(source_x-position.x)))
		return "defeated"
	begin("hurt")
	if enhanced_combat:
		hitstop=maxf(hitstop,0.033 if heavy or amount>=2 else 0.018)
		_animate()
	status_changed.emit("Hit!")
	defense_event.emit("hurt",position+Vector2(0,-24),int(signf(source_x-position.x)))
	return "hurt"
