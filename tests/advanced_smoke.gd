extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func ticks(n:int):
	for i in n:await physics_frame
func tap(action:String):
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)
	await ticks(2)
func check(ok:bool,label:String):
	if ok:print("PASS ",label)
	else:
		push_error("FAIL "+label)
		failures+=1
func run():
	var scene=load("res://level.tscn").instantiate()
	root.add_child(scene)
	await ticks(5)
	var p=scene.player
	for d in scene.enemies:d.set_process(false)
	var hits:Array[String]=[]
	p.attacked.connect(func(kind,damage,reach):hits.append(kind))
	# Away from enemy actors, test real input and full combo timing.
	await tap("light")
	for stage in range(1,5):
		await ticks(9)
		await tap("light")
		for i in range(50):
			if p.state=="light"+str(stage+1):break
			await ticks(1)
		check(p.state=="light"+str(stage+1),"combo reaches hit "+str(stage+1))
	await ticks(40)
	check(hits==["light1","light2","light3","light4","light5"],"five hits emitted once in order")
	p.stamina=100
	Input.action_press("light")
	await ticks(28)
	check(p.state=="charge" and p.charge_ratio()>=1,"quick charge holds past threshold")
	Input.action_release("light")
	await ticks(3)
	check(p.state=="charged_quick" and p.stamina<95,"charged quick releases and spends stamina")
	await ticks(35)
	check(hits.back()=="charged_quick","charged quick emitted")
	p.stamina=100
	Input.action_press("heavy")
	await ticks(45)
	check(p.state=="charge" and p.charge_ratio()>=1,"heavy charge holds past threshold")
	Input.action_release("heavy")
	await ticks(3)
	check(p.state=="charged" and p.stamina<=76,"charged heavy releases and spends stamina")
	await ticks(50)
	check(hits.back()=="charged","charged heavy emitted")
	Input.action_press("attack_up")
	await tap("light")
	Input.action_release("attack_up")
	check(p.state=="uppercut","up plus attack selects rising slash")
	await ticks(28)
	await tap("jump")
	await ticks(7)
	Input.action_press("attack_down")
	await tap("light")
	Input.action_release("attack_down")
	check(p.state=="plunge","air down plus attack selects plunge")
	await ticks(8)
	check(p.velocity.y>0 or p.is_on_floor(),"plunge accelerates downward")
	await ticks(35)
	var shield=scene.enemies[1]
	p.position=shield.position-Vector2(25,0)
	p.velocity=Vector2.ZERO
	p.facing=1
	p.stamina=100
	shield.direction=-1
	await ticks(4)
	await tap("heavy")
	await ticks(23)
	check(shield.hp==2 and shield.stagger>0,"heavy opens shield guard")
	check(shield.knockback_velocity>0,"heavy applies directional knockback")
	await ticks(40)
	var d=scene.enemies[0]
	d.hp=5
	d.strike("light5",3)
	d.react("light5",1)
	check(d.knockdown>0 and d.knockback_velocity>0,"combo finisher causes knockdown")
	var boss=scene.enemies.back()
	boss.strike("charged",5)
	boss.react("charged",1)
	check(boss.knockdown==0 and boss.knockback_velocity<d.knockback_velocity,"commander resists knockdown")
	d.position.x=d.platform_right-1
	d.set_process(true)
	await ticks(20)
	check(d.position.x<=d.platform_right,"knockback respects platform bounds")
	print("Sacred Oath ADVANCED TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
