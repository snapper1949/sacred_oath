extends SceneTree
var failures = 0

func _initialize() -> void:
	call_deferred("run")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ",label)
	else:
		push_error("FAIL "+label)
		failures += 1

func run() -> void:
	var scene = load("res://arena.tscn").instantiate()
	root.add_child(scene)
	await ticks(5)
	var p = scene.player
	for d in scene.enemies:
		d.set_process(false)
	check(p.clips.size()==22,"all sprite atlases loaded")
	check(p.clips.idle.count==12,"refined idle frame count")
	await ticks(5)
	var planted: Vector2=p.position
	var visited: Dictionary={}
	var stable = true
	for i in range(180):
		await ticks(1)
		visited[p.sprite.frame]=true
		stable=stable and p.position.is_equal_approx(planted) and p.state=="idle"
	check(stable and visited.size()==12,"idle loops twice without root drift")
	p.facing=-1
	await ticks(90)
	check(p.position.is_equal_approx(planted) and p.sprite.flip_h,"left-facing idle remains planted")
	p.facing=1
	var x: float=p.position.x
	Input.action_press("move_right")
	await ticks(20)
	Input.action_release("move_right")
	await ticks(4)
	check(p.position.x>x+25,"movement")
	var y: float=p.position.y
	Input.action_press("jump")
	await ticks(12)
	check(p.position.y<y-15,"jump ascent")
	Input.action_press("light")
	await ticks(2)
	Input.action_release("light")
	await ticks(2)
	check(p.state=="air_attack","aerial attack")
	Input.action_release("jump")
	await ticks(45)
	check(p.is_on_floor(),"landing")
	p.position=Vector2(123,144)
	p.velocity=Vector2.ZERO
	p.facing=1
	p.begin("idle")
	await ticks(3)
	Input.action_press("light")
	await ticks(2)
	Input.action_release("light")
	await ticks(12)
	check(scene.enemies[0].hp==4,"light attack hit")
	Input.action_press("light")
	await ticks(2)
	Input.action_release("light")
	await ticks(17)
	check(p.state=="light2","combo chaining")
	await ticks(30)
	p.position=Vector2(294,144)
	p.velocity=Vector2.ZERO
	p.begin("idle")
	await ticks(3)
	Input.action_press("heavy")
	await ticks(2)
	Input.action_release("heavy")
	await ticks(22)
	check(scene.enemies[1].hp==2,"heavy attack breaks enemy guard")
	await ticks(30)
	p.begin("idle")
	Input.action_press("block")
	await ticks(3)
	check(p.receive_hit(1,p.position.x+20)=="parried","perfect parry")
	check(p.counter_window>0,"counter window")
	Input.action_press("light")
	await ticks(2)
	Input.action_release("light")
	Input.action_release("block")
	await ticks(2)
	check(p.state=="counter","counterattack")
	await ticks(24)
	p.begin("block")
	p.guard_time=0.3
	var stamina: float=p.stamina
	check(p.receive_hit(1,p.position.x+20)=="blocked" and p.stamina<stamina,"normal block and stamina")
	check(p.receive_hit(1,p.position.x+20,true)=="guard_break","heavy breaks player guard")
	p.begin("idle")
	p.invulnerable=0
	check(p.receive_hit(1,p.position.x+20)=="hurt" and p.hp==4,"damage")
	check(p.receive_hit(1,p.position.x+20)=="ignored" and p.hp==4,"invulnerability")
	p.invulnerable=0
	check(p.receive_hit(4,p.position.x+20)=="defeated" and p.state=="death","defeat")
	scene.reset()
	await ticks(4)
	check(scene.player.hp==5 and scene.kills==0,"restart")
	print("Sacred Oath SMOKE TEST: ", "PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
