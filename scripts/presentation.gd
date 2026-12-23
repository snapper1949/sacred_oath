extends Control
# Front-end flow owns pause, settings, intro, and result screens. The combat
# level remains a separate scene and uses its original 320x180 logical canvas.
const LEVEL=preload("res://level.tscn")
const TouchControls=preload("res://scripts/touch_controls.gd")
const Embers=preload("res://scripts/title_embers.gd")
const ROOT="res://assets/presentation/"
const GOLD=Color("#e9c78e")
const IVORY=Color("#f3dfbd")
const RED=Color("#f15248")
const DARK=Color("#1b161c")
const SETTINGS_FILE="user://sacred_oath_settings.cfg"
var font:Font
var ui_layer:CanvasLayer
var ui:Control
var level:Node
var screen="title"
var previous_screen="title"
var music=1.0
var effects=1.0
var reduced_motion=false
# 0: auto (phone/tablet or touchscreen), 1: always, 2: off.
var touch_mode=0
var touch_controls:Control
var touch_layer:CanvasLayer
var menu_music:AudioStreamPlayer
var intro_time=0.0
var intro_index=0
var intro_plate:TextureRect
var intro_caption:Label
var intro_fade:ColorRect
var title_embers:Control
var run_time=0.0
var death_time=0.0
var in_transition=false
var title_buttons:Array[Button]=[]
var overlay_buttons:Array[Button]=[]
var logical=Vector2(640,360)
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	font=load(ROOT+"menu_serif.ttf")
	_load_settings()
	ui_layer=CanvasLayer.new()
	ui_layer.layer=20
	add_child(ui_layer)
	touch_layer=CanvasLayer.new()
	touch_layer.layer=15
	add_child(touch_layer)
	touch_controls=TouchControls.new()
	touch_controls.pause_requested.connect(pause_game)
	touch_layer.add_child(touch_controls)
	_setup_pause_input()
	_create_music()
	show_title()

func _setup_pause_input():
	if not InputMap.has_action("pause_menu"):
		InputMap.add_action("pause_menu")
		var key=InputEventKey.new()
		key.physical_keycode=KEY_ESCAPE
		InputMap.action_add_event("pause_menu",key)
		var joy=InputEventJoypadButton.new()
		joy.button_index=JOY_BUTTON_START
		InputMap.action_add_event("pause_menu",joy)
func _load_settings():
	if DisplayServer.get_name()=="headless":return
	var c=ConfigFile.new()
	if c.load(SETTINGS_FILE)==OK:
		music=clampf(float(c.get_value("audio","music",1.0)),0,1)
		effects=clampf(float(c.get_value("audio","effects",1.0)),0,1)
		reduced_motion=bool(c.get_value("accessibility","reduced_motion",false))
		touch_mode=clampi(int(c.get_value("controls","touch_mode",0)),0,2)
func _save_settings():
	if DisplayServer.get_name()=="headless":return
	var c=ConfigFile.new()
	c.set_value("audio","music",music)
	c.set_value("audio","effects",effects)
	c.set_value("accessibility","reduced_motion",reduced_motion)
	c.set_value("controls","touch_mode",touch_mode)
	c.save(SETTINGS_FILE)
func _db(value:float)->float:
	return linear_to_db(maxf(0.0001,value))
func set_music(value:float):
	music=clampf(value,0,1)
	_apply_settings()
	_save_settings()
func set_effects(value:float):
	effects=clampf(value,0,1)
	_apply_settings()
	_save_settings()
func set_motion(value:bool):
	reduced_motion=value
	_apply_settings()
	_save_settings()
func _touch_device()->bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
func _touch_active()->bool:
	return touch_mode==1 or (touch_mode==0 and _touch_device())
func set_touch_mode(mode:int):
	touch_mode=clampi(mode,0,2)
	_sync_touch()
	_save_settings()
func _sync_touch():
	if not is_instance_valid(touch_controls):return
	var active=screen=="playing" and _touch_active() and is_instance_valid(level)
	touch_controls.level=level
	touch_controls.set_enabled(active)
	if is_instance_valid(level):
		level.help.visible=not _touch_active()
		level.vitality_hud.touch_active=_touch_active()
	# On mobile, fractional viewport scaling uses the available screen
	# rather than losing space to large integer-scale letterbox borders.
	get_tree().root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL if _touch_device() or _touch_active() else Window.CONTENT_SCALE_STRETCH_INTEGER
func _apply_settings():
	_sync_touch()
	if is_instance_valid(menu_music):menu_music.volume_db=-14.0+_db(music)
	if is_instance_valid(title_embers):title_embers.motion=not reduced_motion
	if is_instance_valid(level):
		level.reduced_motion=reduced_motion
		for pair in [["Sacred Oath Music",-11.0+_db(music)],["Sacred Oath SFX",-8.0+_db(effects)],["Sacred Oath Ambience",-20.0+_db(effects)]]:
			var id=AudioServer.get_bus_index(pair[0])
			if id>=0:AudioServer.set_bus_volume_db(id,pair[1])
func _create_music():
	menu_music=AudioStreamPlayer.new()
	var stream:AudioStreamWAV=load("res://assets/audio/fortress_theme.wav").duplicate()
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
	menu_music.stream=stream
	add_child(menu_music)
	_apply_settings()
func _start_menu_music():
	if not menu_music.playing and DisplayServer.get_name()!="headless":menu_music.play()
func _canvas(size_px:Vector2):
	logical=size_px
	get_tree().root.content_scale_size=Vector2i(640,360)
	ui_layer.scale=Vector2(2,2) if size_px.x==320 else Vector2.ONE
func _clear_ui():
	if is_instance_valid(ui):
		ui_layer.remove_child(ui)
		ui.queue_free()
	ui=Control.new()
	ui.size=logical
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui)
	title_buttons.clear()
	overlay_buttons.clear()
	title_embers=null
func _rect(pos:Vector2,wh:Vector2,color:Color,parent:Control)->ColorRect:
	var r=ColorRect.new()
	r.color=color
	r.position=pos
	r.size=wh
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r
func _plate(path:String,parent:Control,wh:Vector2)->TextureRect:
	var t=TextureRect.new()
	t.texture=load(path)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_SCALE
	t.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	t.size=wh
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t
func _label(text:String,pos:Vector2,wh:Vector2,fs:int,parent:Control,color:Color=IVORY)->Label:
	var l=Label.new()
	l.text=text
	l.position=pos
	l.size=wh
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
func _style(active:bool)->StyleBoxFlat:
	var box=StyleBoxFlat.new()
	box.bg_color=Color(0.07,0.05,0.07,0.0)
	box.border_color=GOLD if active else Color.TRANSPARENT
	box.border_width_bottom=1 if active else 0
	box.content_margin_left=2
	box.content_margin_right=2
	return box
func _button(text:String,pos:Vector2,wh:Vector2,fs:int,action:Callable,parent:Control)->Button:
	var b=Button.new()
	b.text=text
	b.position=pos
	b.custom_minimum_size=wh
	b.size=wh
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",fs)
	b.add_theme_color_override("font_color",IVORY)
	b.add_theme_color_override("font_hover_color",RED)
	b.add_theme_color_override("font_focus_color",RED)
	b.add_theme_color_override("font_pressed_color",RED)
	for s in ["normal","hover","pressed","focus"]:
		b.add_theme_stylebox_override(s,_style(s!="normal"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b
func _focus(buttons:Array[Button]):
	if buttons.is_empty():return
	for i in buttons.size():
		buttons[i].focus_neighbor_top=buttons[i].get_path_to(buttons[posmod(i-1,buttons.size())])
		buttons[i].focus_neighbor_bottom=buttons[i].get_path_to(buttons[(i+1)%buttons.size()])
	buttons[0].grab_focus()
func show_title():
	screen="title"
	_sync_touch()
	get_tree().paused=false
	if is_instance_valid(level):
		level.audio.clear_cues()
		remove_child(level)
		level.queue_free()
		level=null
	screen="title"
	_canvas(Vector2(640,360))
	_clear_ui()
	_plate(ROOT+"title_plate.png",ui,logical)
	title_embers=Embers.new()
	title_embers.size=logical
	title_embers.motion=not reduced_motion
	ui.add_child(title_embers)
	title_buttons.append(_button("NEW GAME",Vector2(64,214),Vector2(150,25),14,start_intro,ui))
	title_buttons.append(_button("SETTINGS",Vector2(64,246),Vector2(150,25),14,show_settings,ui))
	title_buttons.append(_button("QUIT",Vector2(64,274),Vector2(150,25),14,func():get_tree().quit(),ui))
	_focus(title_buttons)
	_start_menu_music()
func start_intro():
	screen="intro"
	_sync_touch()
	intro_time=0
	intro_index=-1
	_canvas(Vector2(640,360))
	_clear_ui()
	intro_plate=_plate(ROOT+"intro_chapel.png",ui,logical)
	_rect(Vector2(0,284),Vector2(640,76),Color(0.06,0.04,0.05,0.86),ui)
	intro_caption=_label("",Vector2(36,293),Vector2(568,44),15,ui)
	intro_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var skip=_button("SKIP",Vector2(564,337),Vector2(64,18),10,start_game,ui)
	skip.grab_focus()
	intro_fade=_rect(Vector2.ZERO,logical,Color.BLACK,ui)
	_advance_panel(0)
func _advance_panel(index:int):
	intro_index=index
	if index==0:
		intro_plate.texture=load(ROOT+"intro_chapel.png")
		intro_caption.text="A knight's oath is sworn not in triumph,\nbut in the quiet before the road."
	else:
		intro_plate.texture=load(ROOT+"intro_fortress.png")
		intro_caption.text="Beyond the valley stands the fallen fortress.\nThe road begins at its gates."
func start_game():
	if in_transition:return
	in_transition=true
	touch_controls.release_all()
	get_tree().paused=false
	screen="playing"
	_canvas(Vector2(320,180))
	_clear_ui()
	menu_music.stop()
	if is_instance_valid(level):
		remove_child(level)
		level.queue_free()
	level=LEVEL.instantiate()
	level.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	run_time=0
	death_time=0
	_apply_settings()
	in_transition=false
func _panel(title:String,subtitle:String="")->Control:
	_clear_ui()
	if screen=="settings" and previous_screen=="title":_plate(ROOT+"title_plate.png",ui,logical)
	_rect(Vector2.ZERO,logical,Color(0.06,0.045,0.055,0.80),ui)
	var wide=logical.x>400
	var size_px=Vector2(300,248) if wide else Vector2(194,144)
	var pos=(logical-size_px)*0.5
	var panel=Control.new()
	panel.position=pos
	panel.size=size_px
	ui.add_child(panel)
	_rect(Vector2.ZERO,size_px,DARK,panel)
	_rect(Vector2.ZERO,Vector2(size_px.x,1),GOLD,panel)
	_rect(Vector2(0,size_px.y-1),Vector2(size_px.x,1),GOLD,panel)
	_label(title,Vector2(4,8),Vector2(size_px.x-8,23 if wide else 17),20 if wide else 12,panel,GOLD)
	if not subtitle.is_empty():
		_label(subtitle,Vector2(4,32 if wide else 25),Vector2(size_px.x-8,17 if wide else 12),12 if wide else 8,panel)
	return panel
func pause_game():
	if screen!="playing":return
	screen="pause"
	_sync_touch()
	get_tree().paused=true
	var panel=_panel("PAUSED","THE FALLEN FORTRESS")
	var labels=["RESUME","SETTINGS","RETRY CHECKPOINT","MAIN MENU"]
	var callbacks=[resume_game,show_settings,retry_checkpoint,show_title]
	for i in labels.size():
		overlay_buttons.append(_button(labels[i],Vector2(28,43+i*22),Vector2(138,19),10,callbacks[i],panel))
	_focus(overlay_buttons)
func resume_game():
	screen="playing"
	_clear_ui()
	get_tree().paused=false
	_sync_touch()
func retry_checkpoint():
	if not is_instance_valid(level):return
	touch_controls.release_all()
	level.reset()
	death_time=0
	_apply_settings()
	resume_game()
func show_settings():
	previous_screen=screen
	screen="settings"
	_sync_touch()
	var panel=_panel("SETTINGS")
	var wide=logical.x>400
	var row=34 if wide else 21
	var y=42 if wide else 28
	_slider(panel,"MUSIC",music,y,set_music,wide)
	_slider(panel,"EFFECTS",effects,y+row,set_effects,wide)
	var motion_button=_button("CAMERA SHAKE: "+("OFF" if reduced_motion else "ON"),Vector2(12,y+row*2),Vector2(panel.size.x-24,row-3),12 if wide else 8,func():pass,panel)
	motion_button.pressed.connect(func():
		set_motion(not reduced_motion)
		motion_button.text="CAMERA SHAKE: "+("OFF" if reduced_motion else "ON"))
	var touch_button=_button("TOUCH CONTROLS: "+["AUTO","ON","OFF"][touch_mode],Vector2(12,y+row*3),Vector2(panel.size.x-24,row-3),12 if wide else 8,func():pass,panel)
	touch_button.pressed.connect(func():
		set_touch_mode((touch_mode+1)%3)
		touch_button.text="TOUCH CONTROLS: "+["AUTO","ON","OFF"][touch_mode])
	if wide:
		var lines="A/D move • SPACE jump • J quick • K heavy • L guard\nHold J/K then release for charged attacks"
		_label(lines,Vector2(8,y+row*4),Vector2(panel.size.x-16,30),9,panel)
	var back=_button("BACK",Vector2(40,panel.size.y-(34 if wide else 20)),Vector2(panel.size.x-80,24 if wide else 16),13 if wide else 9,back_settings,panel)
	var first=panel.get_children().filter(func(node):return node is HSlider)
	if not first.is_empty():first[0].grab_focus()
	else:back.grab_focus()
func _slider(panel:Control,name:String,value:float,y:float,callback:Callable,wide:bool):
	var fs=12 if wide else 8
	var l=_label(name,Vector2(10,y),Vector2(74 if wide else 45,18 if wide else 13),fs,panel)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var sl=HSlider.new()
	sl.min_value=0
	sl.max_value=1
	sl.step=0.1
	sl.value=value
	sl.position=Vector2(85 if wide else 56,y)
	sl.size=Vector2(panel.size.x-(145 if wide else 94),18 if wide else 13)
	panel.add_child(sl)
	var pct=_label("%d%%" % roundi(value*100),Vector2(panel.size.x-(53 if wide else 35),y),Vector2(43 if wide else 30,18 if wide else 13),fs,panel,GOLD)
	sl.value_changed.connect(func(v):
		callback.call(v)
		pct.text="%d%%" % roundi(v*100))
func back_settings():
	if previous_screen=="pause":
		screen="playing"
		pause_game()
	else:show_title()
func show_result(won:bool):
	screen="victory" if won else "death"
	_sync_touch()
	get_tree().paused=true
	var panel=_panel("FORTRESS CLEARED" if won else "FALLEN","THE FALLEN FORTRESS")
	if won:
		_label("DEFENDERS  %d / %d    TIME  %02d:%02d" %[level.TOTAL_DEFENDERS,level.TOTAL_DEFENDERS,floori(run_time/60),int(run_time)%60],Vector2(4,42),Vector2(186,26),8,panel,GOLD)
	else:
		_label("Return to the last checkpoint.",Vector2(4,42),Vector2(186,20),8,panel)
	overlay_buttons.append(_button("REPLAY LEVEL" if won else "RETRY CHECKPOINT",Vector2(28,73),Vector2(138,21),10,start_game if won else retry_checkpoint,panel))
	overlay_buttons.append(_button("MAIN MENU",Vector2(28,101),Vector2(138,21),10,show_title,panel))
	_focus(overlay_buttons)
func _unhandled_input(event):
	if event.is_action_pressed("pause_menu") and not event.is_echo():
		match screen:
			"playing":pause_game()
			"pause":resume_game()
			"settings":back_settings()
			"intro":start_game()
		get_viewport().set_input_as_handled()
func _process(delta):
	if screen=="intro":
		intro_time+=delta
		if intro_time>=9.0:
			start_game()
			return
		var panel_index=0 if intro_time<4.5 else 1
		if intro_index!=panel_index:_advance_panel(panel_index)
		var local=fposmod(intro_time,4.5)
		intro_fade.color.a=0 if reduced_motion else maxf(clampf(1.0-local/.5,0,1),clampf((local-4.0)/.5,0,1))
		if not reduced_motion:
			var zoom=1.0+0.024*(local/4.5)
			intro_plate.size=logical*zoom
			intro_plate.position=(logical-intro_plate.size)*0.5
	elif screen=="playing" and is_instance_valid(level):
		run_time+=delta
		# Keep the F shortcut and settings checkbox synchronized.
		if reduced_motion!=level.reduced_motion:
			reduced_motion=level.reduced_motion
			_save_settings()
		if level.finished:
			show_result(true)
		elif level.player.hp<=0:
			death_time+=delta
			if death_time>=0.45:show_result(false)
		else:death_time=0
