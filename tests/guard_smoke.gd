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
	for scene_path in ["res://arena.tscn","res://level.tscn"]:
		var scene=load(scene_path).instantiate()
		root.add_child(scene)
		await ticks(5)
		var p=scene.player
		for d in scene.enemies:d.set_process(false)
		var origin:Vector2=p.position
		var texture=p.clips.block.texture
		Input.action_press("block")
		await ticks(2)
		check(p.state=="block" and p.sprite.frame<=1,"guard begins with raise pose")
		var visited={}
		for i in 150:
			await ticks(1)
			visited[p.sprite.frame]=true
		check(p.state=="block" and p.sprite.texture==texture and p.sprite.frame==3 and not visited.has(4) and not visited.has(5),"holding block never plays recoil poses")
		check(p.position.is_equal_approx(origin),"guard root remains fixed")
		var stamina:float=p.stamina
		check(p.receive_hit(1,p.position.x+20)=="blocked" and p.sprite.frame==4 and p.stamina<stamina,"real block displays impact frame")
		await ticks(6)
		check(p.sprite.frame==5,"impact recovers through recoil recovery")
		await ticks(9)
		check(p.state=="block" and p.sprite.frame==3,"impact returns to held guard")
		Input.action_release("block")
		await ticks(2)
		check(p.state=="guard_release" and p.sprite.frame<=3,"release reverses raise without recoil")
		await ticks(14)
		check(p.state=="idle" and p.sprite.texture==p.clips.idle.texture,"release returns to idle")
		p.facing=-1
		Input.action_press("block")
		await ticks(3)
		var first=p.receive_hit(1,p.position.x-20)
		check(first=="parried" and p.sprite.frame==2 and p.sprite.flip_h,"perfect parry begins on contact pose and mirrors")
		await ticks(22)
		check(p.state=="block" and p.sprite.frame==3 and p.guard_time>0.15,"held guard after parry skips raise and does not reset parry window")
		check(p.receive_hit(1,p.position.x-20)=="blocked","continuously held guard does not repeat perfect parry")
		Input.action_release("block")
		await ticks(2)
		Input.action_press("block")
		await ticks(2)
		check(p.receive_hit(1,p.position.x-20)=="parried","fresh re-press during release opens new parry")
		Input.action_release("block")
		await ticks(24)
		p.begin("idle")
		p.stamina=100
		Input.action_press("block")
		await ticks(10)
		Input.action_release("block")
		await ticks(2)
		Input.action_press("light")
		await ticks(2)
		Input.action_release("light")
		await ticks(2)
		check(p.state=="light1" or p.state=="counter","release animation does not delay attack")
		await ticks(40)
		scene.queue_free()
		await process_frame
	print("Sacred Oath GUARD TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
