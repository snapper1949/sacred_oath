extends Control
# Independent screen-touch ownership. A movement finger can slide across
# the directional pad while other fingers hold or tap combat actions.
signal pause_requested
const PAD_CENTER=Vector2(92,282)
const PAD_RADIUS=70.0
const DEAD_ZONE=17.0
const PAUSE_RECT=Rect2(296,7,48,43)
const BUTTONS=[
	{"action":"charge","label":"CHARGE","center":Vector2(508,205),"radius":24.0},
	{"action":"finisher","label":"FINISH","center":Vector2(578,205),"radius":24.0},
	{"action":"shield_bash","label":"BASH","center":Vector2(440,266),"radius":26.0},
	{"action":"heavy","label":"HEAVY","center":Vector2(508,266),"radius":27.0},
	{"action":"light","label":"SLASH","center":Vector2(578,266),"radius":30.0},
	{"action":"dodge","label":"DODGE","center":Vector2(440,327),"radius":26.0},
	{"action":"jump","label":"JUMP","center":Vector2(508,327),"radius":27.0},
	{"action":"block","label":"GUARD","center":Vector2(578,327),"radius":28.0}
]
const GOLD=Color("#c6a36c")
const IVORY=Color("#f1dfba")
var enabled=false
var level:Node
var fingers:Dictionary={}
var action_counts:Dictionary={}
var pad_owner=-1
var pad_offset=Vector2.ZERO
var player_instance=0
var pause_style:StyleBoxFlat

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	pause_style=_make_pause_style()
	size=Vector2(640,360)
	visible=false
	set_process(false)
	set_process_input(false)

func _current_player()->int:
	if is_instance_valid(level) and is_instance_valid(level.player):
		return level.player.get_instance_id()
	return 0

func set_enabled(value:bool):
	var next_player=_current_player() if value else 0
	if not value or next_player!=player_instance:release_all()
	player_instance=next_player
	enabled=value
	visible=value
	set_process_input(value)
	set_process(value)
	queue_redraw()

func release_all():
	for action in action_counts.keys():
		Input.action_release(action)
	action_counts.clear()
	fingers.clear()
	pad_owner=-1
	pad_offset=Vector2.ZERO
	queue_redraw()

func _notification(what:int):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		release_all()

func _exit_tree():
	release_all()

func _process(_delta:float):
	var next_player=_current_player()
	if next_player!=player_instance:
		release_all()
		player_instance=next_player
	# The HUD can show a charged strike or contextual finisher without
	# stealing the pause button's space.
	queue_redraw()

func _hold(action:String):
	var n=int(action_counts.get(action,0))
	if n==0:Input.action_press(action)
	action_counts[action]=n+1

func _drop(action:String):
	var n=int(action_counts.get(action,0))
	if n<=1:
		if n>0:Input.action_release(action)
		action_counts.erase(action)
	else:action_counts[action]=n-1

func _release_finger(index:int):
	if not fingers.has(index):return
	for action in fingers[index].actions:_drop(action)
	if index==pad_owner:
		pad_owner=-1
		pad_offset=Vector2.ZERO
	fingers.erase(index)

func _pad_actions(offset:Vector2)->Array[String]:
	var result:Array[String]=[]
	if offset.length()<DEAD_ZONE:return result
	var dir=offset.normalized()
	if absf(dir.x)>=0.42:
		result.append("move_right" if dir.x>0 else "move_left")
	if absf(dir.y)>=0.48:
		result.append("attack_down" if dir.y>0 else "attack_up")
	return result

func _update_pad(index:int,point:Vector2):
	pad_offset=(point-PAD_CENTER).limit_length(PAD_RADIUS-17)
	var next=_pad_actions(point-PAD_CENTER)
	var previous:Array=fingers[index].actions
	for action in previous:
		if not next.has(action):_drop(action)
	for action in next:
		if not previous.has(action):_hold(action)
	fingers[index].actions=next

func _input(event:InputEvent):
	if not enabled:return
	if event is InputEventScreenTouch:
		var index:int=event.index
		var point=get_global_transform_with_canvas().affine_inverse()*event.position
		if not event.pressed or event.canceled:
			if fingers.has(index):
				_release_finger(index)
				get_viewport().set_input_as_handled()
			return
		if fingers.has(index):_release_finger(index)
		if PAUSE_RECT.has_point(point):
			get_viewport().set_input_as_handled()
			pause_requested.emit()
			return
		if point.distance_to(PAD_CENTER)<=PAD_RADIUS and pad_owner==-1:
			pad_owner=index
			fingers[index]={"actions":[],"pad":true}
			_update_pad(index,point)
			get_viewport().set_input_as_handled()
			return
		for button in BUTTONS:
			if point.distance_to(button.center)<=button.radius:
				fingers[index]={"actions":[button.action],"pad":false}
				_hold(button.action)
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventScreenDrag and fingers.has(event.index):
		if event.index==pad_owner:
			_update_pad(event.index,get_global_transform_with_canvas().affine_inverse()*event.position)
		# The original button owns this finger until release, so slides
		# cannot accidentally trigger neighboring attacks.
		get_viewport().set_input_as_handled()

func _caption(label:String,center:Vector2,fs:int,color:Color):
	var font=ThemeDB.fallback_font
	var extent=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	draw_string(font,Vector2(center.x-extent.x/2,center.y+font.get_ascent(fs)/2-1),label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func _arrow(center:Vector2,dir:Vector2,active:bool):
	var cross=dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([center+dir*10,center-dir*7+cross*8,center-dir*7-cross*8]),IVORY if active else Color(0.9,0.81,0.65,0.70))

func _draw():
	if not enabled:return
	draw_circle(PAD_CENTER,PAD_RADIUS,Color(0.10,0.08,0.10,0.52),true,-1,true)
	draw_arc(PAD_CENTER,PAD_RADIUS-1,0,TAU,64,Color(GOLD,0.72),1.5,true)
	for entry in [[Vector2.LEFT,"move_left"],[Vector2.RIGHT,"move_right"],[Vector2.UP,"attack_up"],[Vector2.DOWN,"attack_down"]]:
		_arrow(PAD_CENTER+entry[0]*45,entry[0],action_counts.has(entry[1]))
	draw_circle(PAD_CENTER+pad_offset,19,Color(0.18,0.13,0.16,0.82) if pad_owner>=0 else Color(0.21,0.17,0.18,0.62),true,-1,true)
	draw_arc(PAD_CENTER+pad_offset,19,0,TAU,32,Color(GOLD,0.8),1.2,true)
	for b in BUTTONS:
		var held=action_counts.has(b.action)
		var emphasized=b.action in ["light","jump","block"]
		var ready=b.action=="finisher" and is_instance_valid(level) and level._can_finish()
		var bg=Color(0.43,0.16,0.15,0.83) if held else Color(0.14,0.10,0.12,0.58)
		draw_circle(b.center,b.radius,bg,true,-1,true)
		draw_arc(b.center,b.radius-1,0,TAU,40,Color(GOLD,0.98 if held or ready else (0.81 if emphasized else 0.62)),2 if emphasized else 1.3,true)
		_caption(b.label,b.center,12 if emphasized else 11,IVORY if held or emphasized or ready else Color(IVORY,0.82))
		if b.action=="charge" and is_instance_valid(level) and is_instance_valid(level.player) and level.player.state=="charge":
			var ratio=clampf(level.player.state_time/level.player.CHARGE_THRESHOLD,0,1)
			draw_arc(b.center,b.radius-4,-PI/2,-PI/2+TAU*ratio,32,IVORY,2.0,true)
	draw_style_box(pause_style,PAUSE_RECT)
	draw_rect(Rect2(311,19,5,19),IVORY)
	draw_rect(Rect2(324,19,5,19),IVORY)

func _make_pause_style()->StyleBoxFlat:
	var box=StyleBoxFlat.new()
	box.bg_color=Color(0.10,0.08,0.10,0.62)
	box.border_color=Color(GOLD,0.7)
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	return box
