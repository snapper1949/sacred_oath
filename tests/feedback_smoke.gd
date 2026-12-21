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
