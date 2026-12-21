extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func ticks(n:int):
	for i in n:await physics_frame
func tap(action:String):
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)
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
	var x:float=p.position.x
	p.stamina=100
	await tap("dodge")
	await ticks(6)
	check(p.state=="dodge" and p.stamina<=81 and p.position.x>x+10,"dodge spends stamina and moves")
	check(p.receive_hit(1,p.position.x+20)=="ignored","dodge active frames avoid damage")
	await ticks(20)
	check(p.state=="idle","dodge returns to idle")
	p.stamina=5
	await tap("dodge")
	check(p.state!="dodge","low stamina prevents dodge")
	p.stamina=100
	await ticks(3)
	Input.action_press("charge")
	await ticks(48)
	check(p.state=="charge" and p.stamina>=99,"charge holds past threshold")
	Input.action_release("charge")
	await ticks(3)
	check(p.state=="charged" and p.stamina<=76,"charged attack releases and spends stamina")
	await ticks(50)
	check(hits.back()=="charged","charged strike emitted")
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
	await tap("shield_bash")
	await ticks(15)
	check(shield.hp==4 and shield.stagger>0.7 and p.stamina<90,"bash opens shield guard")
	check(shield.knockback_velocity>0,"bash applies directional knockback")
	await ticks(30)
	shield.hp=2
	shield.stagger=0.9
	p.hitstop=0
	var prior_kills:int=scene.kills
	await tap("finisher")
	await ticks(13)
	check(shield.hp==0 and scene.kills==prior_kills+1,"finisher defeats staggered weak target")
	await ticks(40)
	await tap("finisher")
	check(p.state!="finisher","finisher unavailable without qualifying target")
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
