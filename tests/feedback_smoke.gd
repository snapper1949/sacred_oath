extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func ticks(n:int):
	for i in n:await physics_frame
func check(ok:bool,label:String):
	if ok:print("PASS ",label)
	else:
		push_error("FAIL "+label)
		failures+=1
func count(scene,key:String)->int:
	return scene.audio.cue_counts.get(key,0)
func run():
	var scene=load("res://level.tscn").instantiate()
	root.add_child(scene)
	await ticks(5)
	var p=scene.player
	for enemy in scene.enemies:enemy.set_process(false)
	check(scene.audio.streams.size()==22 and scene.audio.voices.size()==12,"22 SFX assigned and bounded 12 voice pool")
	var valid=true
	for stream in scene.audio.streams.values():
		valid=valid and stream is AudioStreamWAV and stream.get_length()>0.08
	check(valid,"every sound cue has playable PCM data")
	var theme=scene.audio.theme.stream
	var commander=scene.audio.commander.stream
	check(theme.loop_mode==AudioStreamWAV.LOOP_FORWARD and scene.audio.wind.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and theme.loop_end==commander.loop_end and theme.loop_end==roundi(theme.get_length()*theme.mix_rate) and theme.loop_end==921600,"music stems synchronized lengths and ambient loop configured")
	check(not scene.audio.muted,"sound enabled by default")
	scene.audio.toggle_mute()
	check(scene.audio.muted and AudioServer.is_bus_mute(AudioServer.get_bus_index("Sacred Oath SFX")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Sacred Oath Music")),"mute controls music and effects buses")
	scene.audio.toggle_mute()
	var before=count(scene,"step0")+count(scene,"step1")+count(scene,"step2")+count(scene,"step3")
	Input.action_press("move_right")
	await ticks(30)
	Input.action_release("move_right")
	await ticks(3)
	check(count(scene,"step0")+count(scene,"step1")+count(scene,"step2")+count(scene,"step3")>before,"running emits footstep")
	# Real attack timing: one swing before the authored damage frame.
	p.position=Vector2(55,144)
	p.velocity=Vector2.ZERO
	p.begin("idle")
	var events:Array=[]
	p.sound_event.connect(func(cue,_where):
		if cue in ["slash","heavy_swing"]:events.append([cue,p.state_time]))
	p.attacked.connect(func(kind,_damage,_reach):events.append([kind,p.state_time]))
	for spec in [["light","slash","light1"],["heavy","heavy_swing","heavy"]]:
		events.clear()
		Input.action_press(spec[0])
		await ticks(2)
		Input.action_release(spec[0])
		await ticks(55)
		check(events.size()==2 and events[0][0]==spec[1] and events[1][0]==spec[2] and events[0][1]<events[1][1],"swing audio precedes contact exactly once "+spec[2])
	# Both charge thresholds flash once; holding after completion cannot retrigger.
	for action in ["light","heavy"]:
		p.begin("idle")
		p.stamina=100
		Input.action_press(action)
		var saw_white=false
		var charge_sounds=count(scene,"parry")
		for i in 55:
			await ticks(1)
			saw_white=saw_white or float(p.flash_material.get_shader_parameter("flash_strength"))>0.8
		check(saw_white and count(scene,"parry")==charge_sounds+1 and p.charge_ratio()>=1,"charge completes with a single white flash and cue "+action)
		await ticks(20)
		check(float(p.flash_material.get_shader_parameter("flash_strength"))==0.0 and count(scene,"parry")==charge_sounds+1,"white flash fades while charge stays ready")
		p.cancel_attack_input()
		Input.action_release(action)
		await ticks(3)
	p.position=Vector2(124,144)
	p.facing=1
	p.begin("light1")
	var enemy=scene.enemies[0]
	before=count(scene,"hit")
	scene._attack("light1",1,38)
	check(enemy.hp==4 and count(scene,"hit")==before+1 and p.hitstop>0 and enemy.hitstop>0,"successful hit triggers local hitstop and impact sound")
	check(scene.combat_fx.bursts.size()>0 and scene.shake_strength>0,"successful hit creates particles and shake")
	var state_time:float=p.state_time
	p._physics_process(1.0/60.0)
	check(is_equal_approx(p.state_time,state_time) and Engine.time_scale==1.0,"hitstop freezes local state only")
	await ticks(6)
	check(p.hitstop==0,"hitstop automatically releases")
	var shield=scene.enemies[1]
	p.position=shield.position-Vector2(25,0)
	p.facing=1
	shield.direction=-1
	before=count(scene,"block")
	scene._attack("light1",1,38)
	check(count(scene,"block")==before+1 and shield.hp==5,"guarded attack distinct shield sound")
	before=count(scene,"heavy_hit")
	scene._attack("heavy",3,45)
	check(count(scene,"heavy_hit")==before+1 and shield.hp==2 and p.hitstop>=0.03,"heavy impact distinct cue and stronger freeze")
	# A fatal hit starts red immediately, even while the target hitstop is active.
	scene._attack("heavy",3,45)
	check(shield.hp==0 and shield.defeat_flash_remaining>0 and float(shield.flash_material.get_shader_parameter("flash_strength"))==1.0,"enemy defeat triggers full red flash at contact")
	check(shield.flash_material.get_shader_parameter("flash_color")==Color("#ff3030"),"defeat color is red")
	shield.set_process(true)
	await ticks(20)
	check(shield.defeat_flash_remaining==0.0 and float(shield.flash_material.get_shader_parameter("flash_strength"))==0.0,"death flash fades and restores normal defeated sprite")
	p.hitstop=0
	p.invulnerable=0
	p.begin("block")
	p.guard_time=0
	before=count(scene,"parry")
	check(p.receive_hit(1,p.position.x+20)=="parried" and count(scene,"parry")==before+1,"parry emits distinct cue")
	scene.reduced_motion=true
	scene._update_feedback(0.016)
	check(scene.camera.offset==Vector2.ZERO and scene.shake_time==0,"reduced motion disables camera shake")
	p.position=scene.enemies.back().position-Vector2(80,0)
	p.hp=5
	await ticks(60)
	check(scene.audio.boss_target==1.0 and scene.audio.boss_mix>0.5,"commander proximity fades in intensity layer")
	p.position=Vector2(55,144)
	await ticks(90)
	check(scene.audio.boss_target==0.0 and scene.audio.boss_mix<0.03,"intensity layer fades back out")
	scene.reset()
	check(scene.combat_fx.bursts.is_empty() and scene.shake_time==0 and scene.audio.boss_target==0,"retry clears transient effects")
	print("Sacred Oath FEEDBACK TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
