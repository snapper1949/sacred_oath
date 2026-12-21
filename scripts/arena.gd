extends Node2D

const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Arrow = preload("res://scripts/arrow.gd")
const AudioDirector=preload("res://scripts/audio_director.gd")
const CombatFX=preload("res://scripts/combat_fx.gd")
var hd_visuals=false
var enhanced_combat=false
var audio:Node
var combat_fx:Node2D
var shake_strength=0.0
var shake_time=0.0
var shake_clock=0.0
var reduced_motion=false
var projectiles: Node2D
var player: CharacterBody2D
var camera: Camera2D
var enemies: Array[Node2D] = []
var hud: Label
var status: Label
var help: Label
var status_timer = 0.0
var kills = 0
var fx_time = 0.0
var fx_pos = Vector2.ZERO
var fx_kind = ""
var platforms = [Rect2(0,144,960,36),Rect2(205,113,58,10),Rect2(367,100,58,10),Rect2(510,115,51,10)]
const END_X = 880
var world_width = 960
var finish_x = END_X
var background_layer: CanvasLayer
var spawn_data = [[150,144,"swordsman"],[320,144,"shield"],[395,100,"archer"],[595,144,"swordsman"],[790,144,"shield"]]

func _ready() -> void:
	if not hd_visuals:get_tree().root.content_scale_size=Vector2i(320,180)
	_setup_input()
	var back = CanvasLayer.new()
	background_layer = back
	back.layer = -1
	if hd_visuals:back.scale=Vector2(2,2)
	add_child(back)
	var image = TextureRect.new()
	image.texture = preload("res://assets/fortress.png")
	image.size = Vector2(320,180)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.add_child(image)
	for rect in platforms:
		var body = StaticBody2D.new()
		var col = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = rect.size
		col.shape = shape
		col.one_way_collision=enhanced_combat and rect.position.y<144
		body.position = rect.get_center()
		body.add_child(col)
		add_child(body)
	camera = Camera2D.new()
	camera.position = Vector2(160,90)
	camera.zoom=Vector2(2,2) if hd_visuals else Vector2.ONE
	camera.limit_left = 0
	camera.limit_right = world_width
	camera.limit_top = 0
	camera.limit_bottom = 180
	add_child(camera)
	camera.make_current()
	audio=AudioDirector.new()
	add_child(audio)
	combat_fx=CombatFX.new()
	add_child(combat_fx)
	projectiles=Node2D.new()
	add_child(projectiles)
	var layer = CanvasLayer.new()
	if hd_visuals:layer.scale=Vector2(2,2)
	add_child(layer)
	hud = _label(layer,Vector2(7,4),11,Color("#F5DCA0"))
	status = _label(layer,Vector2(7,20),10,Color("#FFE1B0"))
	help = _label(layer,Vector2(7,161),8,Color("#F2E2C2"))
	help.text = "A/D move  SPACE jump  J/K attack  L guard  U bash"
	reset()

func _label(parent: Node, pos: Vector2, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color("#201B1B"))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",1)
	parent.add_child(label)
	return label

func reset() -> void:
	audio.clear_cues()
	combat_fx.clear()
	shake_time=0
	shake_strength=0
	camera.offset=Vector2.ZERO
	if is_instance_valid(player):
		remove_child(player)
		player.queue_free()
	for d in enemies:
		remove_child(d)
		d.queue_free()
	enemies.clear()
	for arrow in projectiles.get_children():
		projectiles.remove_child(arrow)
		arrow.queue_free()
	kills = 0
	player = Player.new()
	player.hd_visuals=hd_visuals
	player.enhanced_combat=enhanced_combat
	player.finisher_query=Callable(self,"_can_finish")
	player.position = Vector2(55,144)
	player.attacked.connect(_attack)
	player.status_changed.connect(_status)
	player.sound_event.connect(_player_sound)
	player.defense_event.connect(_defense_feedback)
	player.motion_echo.connect(combat_fx.emit_echo)
	add_child(player)
	for data in spawn_data:
		var d=Enemy.new()
		d.hd_visuals=hd_visuals
		d.enhanced_combat=enhanced_combat
		d.position=Vector2(data[0],data[1])
		d.kind=data[2]
		d.target=player
		for rect in platforms:
			if absf(rect.position.y-d.position.y)<1 and d.position.x>=rect.position.x and d.position.x<=rect.end.x:
				d.platform_left=rect.position.x+6
				d.platform_right=rect.end.x-6
				break
		d.arrow_requested.connect(_spawn_arrow)
		d.sound_event.connect(_enemy_sound)
		add_child(d)
		enemies.append(d)
	camera.position = Vector2(160,90)
	_status("The Fallen Fortress — clear the battlements")

func _spawn_arrow(origin:Vector2,aim:Vector2) -> void:
	var arrow=Arrow.new()
	arrow.configure(origin,aim,player)
	arrow.stone_impact.connect(func(where): audio.cue("arrow_stone",where,-3))
	projectiles.add_child(arrow)
	audio.cue("arrow",origin,-2)

func _player_sound(cue:String,where:Vector2) -> void:
	audio.cue(cue,where,-3 if cue.begins_with("step") else 0)
	if cue=="land":combat_fx.emit_burst("dust",where,player.facing)
func _enemy_sound(cue:String,where:Vector2) -> void:
	audio.cue(cue,where,-9 if cue.begins_with("step") else -4)
	if cue=="land":combat_fx.emit_burst("dust",where,1)

func _defense_feedback(outcome:String,where:Vector2,dir:int) -> void:
	audio.cue(outcome,where)
	var visual=outcome if outcome in ["parry","block","guard_break"] else "hit"
	combat_fx.emit_burst(visual,where,dir)
	# Parry input stays responsive; do not freeze the hero's counter window.
	_shake(2.0 if outcome=="guard_break" else (1.3 if outcome=="parry" else 0.75),0.13)
func _shake(strength:float,duration:float) -> void:
	if reduced_motion:return
	shake_strength=maxf(shake_strength,strength)
	shake_time=maxf(shake_time,duration)
func _update_feedback(delta:float) -> void:
	if Input.is_action_just_pressed("mute_audio"):
		audio.toggle_mute()
		_status("Audio muted" if audio.muted else "Audio enabled")
	if Input.is_action_just_pressed("reduce_motion"):
		reduced_motion=not reduced_motion
		_status("Camera shake off" if reduced_motion else "Camera shake on")
	if reduced_motion:
		shake_time=0
		shake_strength=0
		camera.offset=Vector2.ZERO
	elif shake_time>0:
		shake_time=maxf(0,shake_time-delta)
		shake_clock+=delta
		var strength=shake_strength*minf(1.0,shake_time/0.10)
		camera.offset=Vector2(roundf(sin(shake_clock*123)*strength),roundf(cos(shake_clock*97)*strength*.55))
	else:
		shake_strength=0
		camera.offset=Vector2.ZERO

func _can_finish() -> bool:
	for d in enemies:
		var dx=(d.position.x-player.position.x)*player.facing
		if d.finishable() and dx>=-2 and dx<=32 and absf(d.position.y-player.position.y)<30:return true
	return false

# The legacy training arena has no props. Levels may reduce the attack
# reach when an intact solid environmental obstacle intercepts a swing.
func _attack_environment(_kind:String,_damage:int,reach:float)->float:
	return reach

func _attack(kind: String, damage: int, reach: float) -> void:
	var heavy=kind in ["heavy","charged","light5","plunge","finisher"]
	var special=heavy or kind in ["light3","counter","bash","uppercut"]
	var origin=player.position+Vector2(player.facing*24,-23)
	audio.cue("heavy_swing" if heavy else "slash",origin,-2)
	if kind=="bash":
		combat_fx.emit_burst("block",origin,player.facing)
	else:
		combat_fx.emit_slash(kind,player.position+Vector2(player.facing*3,-24),player.facing,reach)
	if kind in ["charged","light5","finisher","heavy"] and player.is_on_floor():
		combat_fx.emit_burst("dust",player.position+Vector2(player.facing*8,0),-player.facing)
	var enemy_reach=_attack_environment(kind,damage,reach)
	var connected=false
	var guarded=false
	for d in enemies:
		var dist = (d.position.x-player.position.x)*player.facing
		var dy=d.position.y-player.position.y
		var vertical_ok=absf(dy)<40
		if kind=="uppercut":vertical_ok=dy>-65 and dy<20
		elif kind=="plunge":vertical_ok=dy>-15 and dy<65
		if kind=="finisher" and (connected or not d.finishable()):continue
		if d.hp>0 and dist>=-2 and dist<=enemy_reach and vertical_ok:
			var point=d.position+Vector2(0,-24)
			if d.strike(kind,damage):
				connected=true
				d.react(kind,player.facing)
				_status("Hit  +%d" % damage)
				combat_fx.emit_burst("heavy" if special else "hit",point,player.facing)
				d.hitstop=maxf(d.hitstop,0.033 if special else 0.017)
				if d.hp<=0:
					kills+=1
					audio.cue("fall",point,-4)
			else:
				guarded=true
				_status("Enemy guarded — K heavy / U bash")
				combat_fx.emit_burst("block",point,player.facing)
	if connected:
		audio.cue("heavy_hit" if special else "hit",origin)
		# Local freeze only, no Engine.time_scale changes or audio interruption.
		player.hitstop=maxf(player.hitstop,0.050 if kind in ["charged","finisher","light5"] else (0.033 if special else 0.016))
		_shake(2.8 if special else 1.0,0.19 if special else 0.09)
	elif guarded:
		if enhanced_combat:player.recoil_on_guard()
		audio.cue("block",origin)
		_shake(0.8,0.08)

func _status(message: String) -> void:
	status.text=message
	status_timer=2.3

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("reset"):
		reset()
	player.position.x=clampf(player.position.x,10,world_width-10)
	camera.position.x=clampf(player.position.x,160,world_width-160)
	_update_feedback(delta)
	fx_time=maxf(0.0,fx_time-delta)
	status_timer=maxf(0,status_timer-delta)
	if status_timer==0 and player.hp>0:
		status.text = ""
	if kills==enemies.size() and player.position.x>finish_x and player.hp>0:
		status.text="FORTRESS CLEARED — R to replay"
	hud.text="Sacred Oath    HP %d/5   STA %d%%   %d/5" %[player.hp,int(player.stamina),kills]
	queue_redraw()

func _draw() -> void:
	for rect in platforms:
		draw_rect(rect,Color("#49352E"))
		var cols = int(ceil(rect.size.x/16))
		var rows = int(ceil(rect.size.y/8))
		for y in range(rows):
			for x in range(cols):
				var shade = [Color("#7B5342"),Color("#87624A"),Color("#685046"),Color("#936A50")][(x*13+y*7)%4]
				var block = Rect2(rect.position+Vector2(x*16,y*8),Vector2(minf(15,rect.size.x-x*16),minf(7,rect.size.y-y*8)))
				draw_rect(block,shade)
		draw_rect(Rect2(rect.position,Vector2(rect.size.x,2)),Color("#B28A61"))
	draw_rect(Rect2(finish_x+11,108,4,36),Color("#45322C"))
	draw_rect(Rect2(finish_x+15,110,21,21),Color("#D2C09C"))
	draw_rect(Rect2(finish_x+23,112,3,17),Color("#9A3329"))
	draw_rect(Rect2(finish_x+17,118,15,3),Color("#9A3329"))

func _setup_input() -> void:
	_add("move_left",[KEY_A,KEY_LEFT],JOY_BUTTON_DPAD_LEFT)
	_add("move_right",[KEY_D,KEY_RIGHT],JOY_BUTTON_DPAD_RIGHT)
	_add("jump",[KEY_SPACE],JOY_BUTTON_A)
	_add("attack_up",[KEY_W,KEY_UP],JOY_BUTTON_DPAD_UP)
	_add("attack_down",[KEY_S,KEY_DOWN],JOY_BUTTON_DPAD_DOWN)
	_add("shield_bash",[KEY_U],JOY_BUTTON_LEFT_SHOULDER)
	_add("dodge",[KEY_SHIFT],JOY_BUTTON_RIGHT_SHOULDER)
	_add("charge",[KEY_Q],-1)
	_add("finisher",[KEY_E],-1)
	for pair in [["charge",JOY_AXIS_TRIGGER_RIGHT,1.0],["finisher",JOY_AXIS_TRIGGER_LEFT,1.0],["attack_up",JOY_AXIS_LEFT_Y,-1.0],["attack_down",JOY_AXIS_LEFT_Y,1.0]]:
		var axis_event=InputEventJoypadMotion.new()
		axis_event.axis=pair[1]
		axis_event.axis_value=pair[2]
		if not InputMap.action_has_event(pair[0],axis_event):InputMap.action_add_event(pair[0],axis_event)
	_add("light",[KEY_J,KEY_X],JOY_BUTTON_X)
	_add("heavy",[KEY_K,KEY_C],JOY_BUTTON_Y)
	_add("block",[KEY_L,KEY_V],JOY_BUTTON_B)
	_add("reset",[KEY_R],JOY_BUTTON_LEFT_STICK)
	_add("mute_audio",[KEY_M],JOY_BUTTON_BACK)
	_add("reduce_motion",[KEY_F],JOY_BUTTON_RIGHT_STICK)
	for pair in [["move_left",-1.0],["move_right",1.0]]:
		var axis = InputEventJoypadMotion.new()
		axis.axis=JOY_AXIS_LEFT_X
		axis.axis_value=pair[1]
		if not InputMap.action_has_event(pair[0],axis):InputMap.action_add_event(pair[0],axis)

func _add(action: String, keys: Array, joy: int) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event = InputEventKey.new()
		event.physical_keycode=key
		InputMap.action_add_event(action,event)
	if joy<0:return
	var button = InputEventJoypadButton.new()
	button.button_index=joy
	InputMap.action_add_event(action,button)
