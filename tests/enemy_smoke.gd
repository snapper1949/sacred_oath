extends SceneTree
var failures=0
func _initialize():
	call_deferred("run")
func ticks(n:int):
	for i in n:
		await physics_frame
func check(ok:bool,name:String):
	if ok: print("PASS ",name)
	else:
		push_error("FAIL "+name)
		failures+=1
func run():
	var scene=load("res://arena.tscn").instantiate()
	root.add_child(scene)
	await ticks(5)
	var p=scene.player
	var s=scene.enemies[0]
	var g=scene.enemies[1]
	var a=scene.enemies[2]
	check(scene.enemies.size()==5 and s.kind=="swordsman" and g.kind=="shield" and a.kind=="archer","five encounters / three types")
	var art=true
	for enemy in scene.enemies:
		for clip in enemy.textures:
			var tex=enemy.textures[clip]
			art=art and tex!=null and tex.get_width()==96*(enemy.idle_frames if clip=="idle" else 4) and tex.get_height()==80
	check(art,"all enemy atlases registered")
	# All three enemies cycle through every frame with fixed positions.
	var subjects=[s,g,a]
	var stable=true
	for enemy in subjects:
		enemy.set_process(false)
		var origin:Vector2=enemy.position
		var old_target=enemy.target
		enemy.target=null
		var seen={}
		for i in range(enemy.idle_frames):
			enemy._process(0.125)
			seen[enemy.sprite.frame]=true
			stable=stable and enemy.position==origin and enemy.sprite.hframes==enemy.idle_frames
		stable=stable and seen.size()==enemy.idle_frames
		enemy.target=old_target
		enemy._show("attack",2)
		stable=stable and enemy.sprite.hframes==4 and enemy.sprite.frame==2
		enemy._show("idle",0)
		enemy.set_process(true)
	check(stable,"all enemy idle frames loop with fixed roots and combat clips switch correctly")
	var x:float=s.position.x
	await ticks(30)
	check(s.position.x<x-10,"swordsman pursues")
	for enemy in scene.enemies: enemy.set_process(false)
	p.position=Vector2(294,144)
	g.direction=-1
	check(not g.strike("light1",1) and g.hp==5,"shield guards frontal light attack")
	check(g.strike("heavy",3) and g.hp==2 and g.stagger>0,"heavy staggers shield bearer")
	check(g.strike("light1",1) and g.hp==1,"stagger exposes shield")
	p.position=Vector2(140,144)
	s.position=Vector2(165,144)
	s.direction=-1
	s.cooldown=0
	s.set_process(true)
	await ticks(43)
	check(p.hp==4,"telegraphed swordsman attack deals damage")
	s.set_process(false)
	p.hp=5
	p.invulnerable=0
	p.begin("idle")
	p.position=Vector2(350,144)
	a.cooldown=0
	a.set_process(true)
	await ticks(44)
	check(a.hits>0,"archer shoots")
	a.set_process(false)
	# Isolate straight projectile in a clear lane.
	for arrow in scene.projectiles.get_children(): arrow.queue_free()
	await ticks(2)
	p.position=Vector2(100,144)
	p.velocity=Vector2.ZERO
	p.hp=5
	p.invulnerable=0
	p.begin("idle")
	scene._spawn_arrow(Vector2(140,123),Vector2(100,123))
	await ticks(25)
	check(p.hp==4,"projectile collision deals damage")
	p.position=Vector2(100,144)
	p.velocity=Vector2.ZERO
	p.hp=5
	p.invulnerable=0
	p.facing=1
	p.begin("idle")
	Input.action_press("block")
	await ticks(20)
	var stamina:float=p.stamina
	scene._spawn_arrow(Vector2(140,123),Vector2(100,123))
	await ticks(25)
	check(p.hp==5 and p.stamina<stamina,"shield blocks arrow and consumes stamina")
	Input.action_release("block")
	# Exercise arena victory through the same attack signal path.
	for enemy in scene.enemies:
		p.position=enemy.position-Vector2(20,0)
		p.facing=1
		enemy.direction=-1
		scene._attack("heavy",9,45)
	p.position=Vector2(900,144)
	await ticks(5)
	check(scene.kills==5 and scene.status.text.contains("CLEARED"),"defeat all five and reach exit")
	scene._spawn_arrow(Vector2(120,120),Vector2(100,120))
	scene.reset()
	check(scene.kills==0 and scene.projectiles.get_child_count()==0 and scene.enemies.size()==5,"reset respawns enemies and removes projectiles")
	print("Sacred Oath ENEMY TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
