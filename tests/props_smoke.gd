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
func run():
	var s=load("res://level.tscn").instantiate()
	root.add_child(s)
	await ticks(4)
	for d in s.enemies:d.set_process(false)
	var p=s.player
	check(s.props.size()==22 and s.props.all(func(prop):return prop.kind=="barrel" and not prop.solid),"only 22 non-solid barrels populated")
	var barrel=s.props[0]
	p.position=barrel.position-Vector2(25,0)
	p.facing=-1
	s._attack_environment("light1",1,38)
	check(barrel.hp==2,"strike facing away misses barrel")
	p.facing=1
	s._attack_environment("finisher",9,45)
	check(barrel.hp==2,"finisher ignores barrel")
	p.position=barrel.position-Vector2(25,85)
	s._attack_environment("light1",1,38)
	check(barrel.hp==2,"out-of-height swing misses")
	p.position=barrel.position-Vector2(25,0)
	p.velocity=Vector2.ZERO
	await ticks(5)
	Input.action_press("light")
	await ticks(2)
	Input.action_release("light")
	await ticks(31)
	check(barrel.hp==1 and barrel.sprite.frame==1,"actual light input cracks barrel")
	p.hitstop=0
	p.begin("idle")
	Input.action_press("heavy")
	await ticks(2)
	Input.action_release("heavy")
	await ticks(48)
	check(barrel.destroyed and not barrel.sprite.visible,"heavy destroys barrel with impact debris")
	check(s.kills==0 and not s.gate_open[0],"barrels do not affect defender count or gates")
	s.checkpoint=1
	s.reset()
	await ticks(5)
	check(s.props[0]==barrel and barrel.destroyed,"cleared-sector destruction persists")
	check(s.props.filter(func(b):return b.section==1).all(func(b):return b.hp==2),"current sector restores barrels")
	s.finished=true
	s.reset()
	await ticks(4)
	check(s.props.size()==22 and not s.props[0].destroyed,"new run restores all barrels")
	print("Sacred Oath BARRELS TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
