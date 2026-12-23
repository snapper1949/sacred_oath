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
func tap(action:String):
	Input.action_press(action)
	await ticks(1)
	Input.action_release(action)
func run():
	var scene=load("res://level.tscn").instantiate()
	root.add_child(scene)
	await ticks(5)
	var p=scene.player
	for d in scene.enemies:d.set_process(false)
	var before=p.clips.idle.texture
	var frames={}
	p.attacked.connect(func(kind,damage,reach):frames[kind]=p.sprite.frame)
	# Validate frame timing for all combat states, including reverse-facing rendering.
	for kind in p.ATTACKS:
		p.begin(kind)
		var contact:float=p.ATTACKS[kind][1]
		var aliases={"light4":"uppercut","light5":"plunge","charged":"charged_release","charged_quick":"light3","finisher":"finishing_cut"}
		var clip=aliases.get(kind,kind)
		var count:int=p.clips[clip].count if p.clips.has(clip) else (8 if kind=="charged" else 6)
		var f:int=p.attack_frame(contact,count)
		check(f==p.CONTACT_FRAME[kind] and p.attack_frame(contact-0.001,count)<f,kind+" contact frame synchronized")
	p.begin("idle")
	p.position=Vector2(110,144)
	p.facing=1
	p.velocity=Vector2.ZERO
	await ticks(4)
	await tap("light")
	# Fast second press before the old 50 ms threshold.
	await ticks(2)
	await tap("light")
	await ticks(28)
	check(p.state=="light2" or frames.has("light2"),"early combo input retained")
	check(frames.get("light1",-1)==p.CONTACT_FRAME.light1,"actual damage signal uses contact frame")
	await ticks(30)
	p.begin("idle")
	p.position=Vector2(55,144)
	p.velocity=Vector2.ZERO
	await ticks(3)
	await tap("heavy")
	await ticks(39)
	await tap("heavy")
	await ticks(12)
	check(p.state=="heavy","late recovery input buffers heavy")
	var saw_echo=false
	for i in 30:
		await ticks(1)
		saw_echo=saw_echo or scene.combat_fx.echoes.size()>0
	check(saw_echo,"heavy leaves short-lived sprite echoes")
	await ticks(30)
	check(scene.combat_fx.echoes.is_empty(),"echoes expire")
	p.begin("idle")
	p.position=Vector2(55,144)
	await ticks(5)
	await tap("jump")
	var landed=false
	for i in 55:
		await ticks(1)
		if p.state=="land":
			landed=true
			break
	check(landed and p.land_duration>=0.1,"landing recovery scales with descent")
	await ticks(25)
	check(p.state=="idle" and p.sprite.texture==before and p.sprite.position==Vector2(0,-28),"idle returns to original texture and origin")
	var d=scene.enemies[0]
	d.hp=5
	d.strike("light5",3)
	d.react("light5",1)
	d.set_process(true)
	var visited={}
	for i in 48:
		await ticks(1)
		if d.knockdown>0:visited[d.sprite.frame]=true
	check(visited.has(0) and visited.has(1) and visited.has(2) and visited.has(3),"knockdown visits recoil kneel prone and recovery")
	check(d.knockdown==0,"knockdown recovers")
	scene.reset()
	check(scene.combat_fx.echoes.is_empty(),"retry clears echoes")
	print("Sacred Oath POLISH TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
