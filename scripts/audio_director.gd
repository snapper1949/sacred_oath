extends Node
# Persistent loop players and a bounded positional voice pool.
const ROOT="res://assets/audio/"
const CUES=["step0","step1","step2","step3","land","jump","slash","heavy_swing","hit","heavy_hit","block","parry","guard_break","hurt","fall","arrow","arrow_stone","gate","checkpoint","victory","wood_hit","wood_break"]
const BUSES=["Sacred Oath Music","Sacred Oath Ambience","Sacred Oath SFX"]
var streams:Dictionary={}
var voices:Array[Node]=[]
var web_audio=OS.has_feature("web")
var theme:AudioStreamPlayer
var commander:AudioStreamPlayer
var wind:AudioStreamPlayer
var boss_mix=0.0
var boss_target=0.0
var muted=false
var cursor=0
var cue_counts:Dictionary={}
var sequence=0
# A headless test runner has no output device. Load and route streams but skip playback.
var playback_enabled=DisplayServer.get_name()!="headless"
func _ready() -> void:
	for i in BUSES.size():
		var id=AudioServer.get_bus_index(BUSES[i])
		if id<0:
			AudioServer.add_bus()
			id=AudioServer.bus_count-1
			AudioServer.set_bus_name(id,BUSES[i])
		AudioServer.set_bus_volume_db(id,[-11.0,-20.0,-8.0][i])
		AudioServer.set_bus_mute(id,false)
	for cue in CUES:
		streams[cue]=load(ROOT+cue+".wav")
		if web_audio and not AudioServer.is_stream_registered_as_sample(streams[cue]):
			AudioServer.register_stream_as_sample(streams[cue])
	for i in 12:
		var voice:Node
		if web_audio:
			# Short, pre-registered samples bypass positional stream mixing
			# on single-threaded browsers. Preserve distance falloff in cue().
			voice=AudioStreamPlayer.new()
			voice.playback_type=AudioServer.PLAYBACK_TYPE_SAMPLE
		else:
			voice=AudioStreamPlayer2D.new()
			voice.max_distance=270
			voice.attenuation=0.8
		voice.bus=BUSES[2]
		add_child(voice)
		voices.append(voice)
	theme=_loop("fortress_theme",BUSES[0],-3)
	commander=_loop("commander_layer",BUSES[0],-80)
	wind=_loop("wind",BUSES[1],-3)
func _loop(key:String,bus_name:String,volume:float) -> AudioStreamPlayer:
	var sound:AudioStreamWAV=load(ROOT+key+".wav").duplicate()
	sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
	sound.loop_begin=0
	sound.loop_end=roundi(sound.get_length()*sound.mix_rate)
	var node=AudioStreamPlayer.new()
	node.stream=sound
	node.bus=bus_name
	node.volume_db=volume
	add_child(node)
	if playback_enabled:node.play()
	return node
func cue(key:String,where:Vector2,gain:float=0.0) -> void:
	if not streams.has(key):return
	cue_counts[key]=cue_counts.get(key,0)+1
	sequence+=1
	var voice=voices[cursor]
	for v in voices:
		if not v.playing:
			voice=v
			break
	cursor=(voices.find(voice)+1)%voices.size()
	voice.stop()
	if not web_audio:
		voice.global_position=where
	else:
		var camera=get_viewport().get_camera_2d()
		if is_instance_valid(camera):
			var distance=where.distance_to(camera.get_screen_center_position())
			gain+=linear_to_db(pow(clampf(1.0-distance/270.0,0.001,1.0),0.8))
	voice.stream=streams[key]
	voice.volume_db=gain
	# Restrained pitch variation for repeated contact without altering timing.
	voice.pitch_scale=0.96+float(sequence%5)*0.02 if key.begins_with("step") else 1.0
	if playback_enabled:voice.play()
func set_boss_active(active:bool) -> void:
	boss_target=1.0 if active else 0.0
func toggle_mute() -> void:
	muted=not muted
	for bus in BUSES:AudioServer.set_bus_mute(AudioServer.get_bus_index(bus),muted)
func clear_cues() -> void:
	for v in voices:v.stop()
	boss_target=0.0
func _process(delta:float) -> void:
	boss_mix=move_toward(boss_mix,boss_target,delta*0.70)
	commander.volume_db=linear_to_db(maxf(0.0001,boss_mix*0.66))
func _exit_tree() -> void:
	for v in voices:
		if is_instance_valid(v):
			v.stop()
			v.stream=null
	for node in [theme,commander,wind]:
		if is_instance_valid(node):
			node.stop()
			node.stream=null
	streams.clear()
