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
func place(p,where:Vector2):
	p.position=where
	p.velocity=Vector2.ZERO
	p.hitstop=0
	p.invulnerable=0
	p.begin("idle")
func run():
	var s=load("res://level.tscn").instantiate()
	root.add_child(s)
	await ticks(5)
	for d in s.enemies:d.set_process(false)
	var p=s.player
	check(s.hazards.size()==14 and s.hazards.all(func(h):return h.kind=="trap" and h.section<7),"14 floor traps, no other hazard types or boss arena traps")
	var trap=s.hazards[0]
	place(p,trap.position)
	await ticks(10)
	check(trap.state=="warning" and p.hp==5,"trap gives visual warning before damage")
	Input.action_press("block")
	await ticks(45)
	check(p.hp==4 and trap.did_hit,"trap bypasses guard, deals one point")
	Input.action_release("block")
	await ticks(25)
	check(p.hp==4,"single activation cannot hit twice")
	place(p,Vector2(55,144))
	await ticks(120)
	check(trap.state=="ready","trap recovers")
	place(p,trap.position-Vector2(42,0))
	p.hp=5
	await ticks(6)
	Input.action_press("move_right")
	await ticks(25)
	Input.action_release("move_right")
	check(p.hp==5,"moving through during telegraph avoids trap")
	# Jump through a real elevated archer platform.
	var archer=null
	for d in s.enemies:
		if d.kind=="archer":archer=d;break
	place(p,Vector2(archer.position.x,144))
	await ticks(5)
	Input.action_press("jump")
	await ticks(42)
	Input.action_release("jump")
	check(p.is_on_floor() and absf(p.position.y-archer.position.y)<3,"real jump reaches archer ledge from below")
	s.reset()
	await ticks(4)
	check(s.hazards.all(func(h):return h.state=="ready"),"retry resets trap telegraphs")
	print("Sacred Oath TRAPS TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
