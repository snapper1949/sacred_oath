extends SceneTree
func _initialize():call_deferred("run")
func tick():
	await physics_frame
	await process_frame
func tap(action:String):
	Input.action_press(action)
	await tick()
	Input.action_release(action)
func run():
	var s=load("res://level.tscn").instantiate()
	root.add_child(s)
	await tick()
	s.checkpoint=7
	s.reset()
	await tick()
	var p=s.player
	var b=s.enemies.back()
	p.position=b.position-Vector2(36,0)
	p.invulnerable=0
	p.stamina=100
	var held=false
	var strikes=0
	var evasions=0
	var parries=0
	var prev_hp=p.hp
	var last_action=""
	for i in range(4800):
		await tick()
		if b.hp<=0 or p.hp<=0:break
		var dx:float=b.position.x-p.position.x
		var facing=1 if dx>=0 else -1
		# Actual input only: maintain safe range, parry normal blows, jump away from
		# telegraphed power blows, counter, and use heavy in recovery.
		var free=p.state in ["idle","run","land","guard_release","block","parry"]
		var move=""
		if free and p.state!="parry":
			if b.windup>0 and b.windup<0.30 and absf(dx)<65 and b.power_attack:
				if held:Input.action_release("block");held=false
				move="move_left" if facing>0 else "move_right"
				Input.action_press(move)
				Input.action_press("jump")
				for j in 22:await tick()
				Input.action_release("jump")
				Input.action_release(move)
				evasions+=1
				last_action="jump retreat"
			elif b.windup>0 and b.windup<0.10 and absf(dx)<55 and not b.power_attack and not held:
				if p.facing!=facing:
					move="move_right" if facing>0 else "move_left"
					await tap(move)
				Input.action_press("block")
				held=true
				last_action="guard"
			elif b.windup<=0 and p.state!="block":
				if absf(dx)>43 or p.facing!=facing:
					move="move_right" if facing>0 else "move_left"
					await tap(move)
				elif parries>0 and (b.interrupt_lockout<=0 or b.recovery>0.19):
					await tap("heavy")
					strikes+=1
					last_action="heavy"
		if p.state=="parry":
			if held:Input.action_release("block");held=false
			await tap("light")
			parries+=1
		elif held and b.windup<=0:
			Input.action_release("block")
			held=false
		if p.hp!=prev_hp:
			print("Hero HP ",p.hp," boss HP ",b.hp," action ",last_action," state ",p.state)
			prev_hp=p.hp
	print("DUEL HP ",p.hp," boss ",b.hp," heavy ",strikes," jump retreats ",evasions," parry ",parries)
	var won=b.hp<=0 and p.hp>0
	var tactics=evasions>0 and parries>0 and strikes>0
	if won:print("PASS actual input defeats commander")
	else:push_error("FAIL commander duel")
	if tactics:print("PASS duel used jump retreat, parry and heavy strikes")
	else:push_error("FAIL combat variety")
	print("Sacred Oath BOSS DUEL TEST: ","PASS" if won and tactics else "FAIL")
	quit(0 if won and tactics else 1)
