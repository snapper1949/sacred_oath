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
func quiet(scene):
	for d in scene.enemies:d.set_process(false)
func place(p,where:Vector2):
	p.position=where
	p.velocity=Vector2.ZERO
	p.hitstop=0
	p.begin("idle")
func clear_sector(scene,i:int):
	for e in scene.enemies:
		if int(e.home_x/720.0)==i and e.hp>0:
			place(scene.player,e.position-Vector2(20,0))
			scene.player.facing=1
			scene._attack("heavy",50,45)
	await process_frame
	await process_frame
	await ticks(5)
func run():
	var scene=load("res://level.tscn").instantiate()
	root.add_child(scene)
	await ticks(5)
	quiet(scene)
	var p=scene.player
	check(scene.world_width==5760 and scene.finish_x==5690,"route is exactly triple original width")
	check(scene.enemies.size()==25 and scene.TOTAL_DEFENDERS==25,"25 defenders across eight sectors")
	check(scene.CHECKPOINTS.size()==8 and scene.GATES.size()==7,"eight checkpoints and seven encounter gates")
	check(scene.platforms[0]==Rect2(0,144,5760,36),"continuous ground, no traversal gaps")
	var elevated=0
	var archers=0
	var all_supported=true
	for e in scene.enemies:
		if e.kind=="archer":
			archers+=1
			var supported=false
			for rect in scene.platforms:
				if rect.position.y==e.position.y and e.position.x>=rect.position.x and e.position.x<=rect.end.x:supported=true
			all_supported=all_supported and supported
	for rect in scene.platforms:
		if rect.position.y<144:elevated+=1
	check(elevated==archers and all_supported and archers==6,"only six archer ledges, each correctly positioned")
	check(scene.far_layer.texture!=null and scene.mid_layer.texture!=null,"parallax textures loaded")
	place(p,Vector2(672,144))
	Input.action_press("move_right")
	await ticks(30)
	Input.action_release("move_right")
	check(p.position.x<scene.GATES[0] and scene.gate_bodies[0].collision_layer==1,"locked encounter gate physically stops hero")
	await clear_sector(scene,0)
	check(scene.gate_open[0] and scene.gate_bodies[0].collision_layer==0,"all defenders open first gate")
	place(p,scene.CHECKPOINTS[1])
	await ticks(8)
	check(scene.checkpoint==1 and p.hp==5,"checkpoint one restores vitality")
	check(scene.camera.position.x>160 and scene.mid_layer.position.x<scene.far_layer.position.x,"differential parallax across expanded level")
	p.hp=0
	scene.reset()
	await ticks(5)
	quiet(scene)
	p=scene.player
	check(p.hp==5 and scene.checkpoint==1 and scene.enemies.size()==22 and scene.gate_open[0],"retry retains cleared sector and restores combat")
	for i in range(1,7):
		await clear_sector(scene,i)
		check(scene.gate_open[i],"sector "+str(i+1)+" gate opens")
		place(p,scene.CHECKPOINTS[i+1])
		await process_frame
		await ticks(6)
		check(scene.checkpoint==i+1,"checkpoint "+str(i+2)+" activates")
	var boss=scene.enemies.back()
	check(boss.kind=="commander" and boss.hp==28 and boss.textures.idle.get_width()==3072,"boss is toughest, with 28 HP and original sprite")
	place(p,Vector2(5705,144))
	await ticks(5)
	check(not scene.finished,"living commander blocks victory")
	place(p,boss.position-Vector2(20,0))
	p.facing=1
	scene._attack("heavy",50,45)
	check(boss.hp==0,"commander falls after final damaging strike")
	place(p,Vector2(5705,144))
	await process_frame
	await process_frame
	await ticks(6)
	check(scene.finished,"defeat commander then reach exit")
	scene.reset()
	await ticks(6)
	check(scene.checkpoint==0 and scene.enemies.size()==25 and not scene.finished and not scene.gate_open[0],"victory replay resets whole level")
	print("Sacred Oath EXPANDED LEVEL TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
