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
func touch(index:int,pos:Vector2,pressed:bool,canceled:bool=false):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.position=pos
	e.pressed=pressed
	e.canceled=canceled
	root.push_input(e,true)
func drag(index:int,pos:Vector2):
	var e=InputEventScreenDrag.new()
	e.index=index
	e.position=pos
	root.push_input(e,true)
func find_button(overlay,action:String)->Vector2:
	for b in overlay.BUTTONS:
		if b.action==action:return b.center
	return Vector2.ZERO
func place(p,where:Vector2):
	p.position=where
	p.velocity=Vector2.ZERO
	p.hitstop=0
	p.invulnerable=0
	p.begin("idle")
func run():
	var app=load("res://presentation.tscn").instantiate()
	root.add_child(app)
	await ticks(4)
	app.set_touch_mode(1)
	check(not app.touch_controls.visible,"touch overlay hidden on title and menus")
	app.start_game()
	await ticks(6)
	var o=app.touch_controls
	var p=app.level.player
	for e in app.level.enemies:e.set_process(false)
	check(o.visible and not app.level.help.visible and app.level.vitality_hud.touch_active,"touch overlay replaces keyboard help and overlapping context prompt")
	check(root.content_scale_stretch==Window.CONTENT_SCALE_STRETCH_FRACTIONAL,"fractional mobile viewport scaling")
	var pad:Vector2=o.PAD_CENTER
	var jump=find_button(o,"jump")
	var slash=find_button(o,"light")
	var guard=find_button(o,"block")
	var heavy=find_button(o,"heavy")
	check(o.BUTTONS.size()==4 and not InputMap.has_action("dodge") and not InputMap.has_action("shield_bash") and not InputMap.has_action("finisher") and not InputMap.has_action("charge"),"only quick heavy jump guard; removed actions unmapped")
	var start:float=p.position.x
	touch(0,pad+Vector2(50,0),true)
	await ticks(12)
	check(Input.is_action_pressed("move_right") and p.position.x>start+10,"touch direction moves actual knight")
	touch(1,jump,true)
	await ticks(4)
	check(Input.is_action_pressed("jump") and Input.is_action_pressed("move_right") and p.position.y<144,"independent movement and jump touches")
	touch(2,slash,true)
	await ticks(4)
	check(Input.is_action_pressed("light") and Input.is_action_pressed("jump") and Input.is_action_pressed("move_right") and p.held_attack=="light","three-finger jump, movement and held quick")
	touch(2,slash,false)
	await ticks(2)
	check(p.state=="air_attack","quick tap releases aerial slash")
	touch(1,jump,false)
	check(Input.is_action_pressed("move_right") and not Input.is_action_pressed("light") and not Input.is_action_pressed("jump"),"releasing combat touches does not release movement")
	drag(0,pad+Vector2(-48,-45))
	check(Input.is_action_pressed("move_left") and Input.is_action_pressed("attack_up") and not Input.is_action_pressed("move_right"),"sliding d-pad reverses movement and selects rising attack")
	drag(0,pad)
	check(not Input.is_action_pressed("move_left") and not Input.is_action_pressed("attack_up"),"pad dead zone releases directional actions")
	drag(0,pad+Vector2(0,55))
	check(Input.is_action_pressed("attack_down"),"down direction supports downward strike")
	touch(0,pad,false)
	await ticks(45)
	place(p,Vector2(55,144))
	await ticks(6)
	p.stamina=100
	touch(3,guard,true)
	await ticks(5)
	check(p.state=="block" and Input.is_action_pressed("block"),"touch guard raises shield and holds")
	touch(4,guard,true)
	touch(3,guard,false)
	check(Input.is_action_pressed("block"),"two fingers on one button retain guard until final release")
	touch(4,guard,false)
	await ticks(16)
	check(not Input.is_action_pressed("block") and p.state=="idle","guard releases naturally")
	var strikes:Array=[]
	p.attacked.connect(func(kind,damage,reach):strikes.append([kind,damage]))
	for spec in [[slash,"light1",1,2],[heavy,"heavy",3,2],[slash,"charged_quick",3,28],[heavy,"charged",5,45]]:
		touch(5,spec[0],true)
		await ticks(spec[3])
		if spec[3]>2:check(p.state=="charge" and p.charge_ratio()>=1,"charge ring ready "+spec[1])
		var before=strikes.size()
		touch(5,spec[0],false)
		await ticks(55)
		check(strikes.size()==before+1 and strikes.back()==[spec[1],spec[2]],"one release deals expected damage "+spec[1])
		p.stamina=100
	# A touch pair arriving in the same frame must not be lost.
	var short_before=strikes.size()
	touch(5,slash,true)
	touch(5,slash,false)
	await ticks(40)
	check(strikes.size()==short_before+1 and strikes.back()==["light1",1],"sub-frame quick tap not lost")
	# Cancel instead of delivering a charged attack when OS interrupts the gesture.
	touch(5,heavy,true)
	await ticks(46)
	var prior=strikes.size()
	touch(5,heavy,false,true)
	await ticks(50)
	check(strikes.size()==prior and p.state=="idle","cancelled charge does not fire")
	touch(5,slash,true)
	await ticks(28)
	o._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await ticks(40)
	check(strikes.size()==prior,"focus loss cancels charge without firing")
	touch(0,pad+Vector2(55,0),true)
	touch(1,guard,true)
	touch(7,o.PAUSE_RECT.get_center(),true)
	await ticks(3)
	check(app.screen=="pause" and paused and not o.visible and not Input.is_action_pressed("move_right") and not Input.is_action_pressed("block"),"touch pause clears all held actions")
	app.resume_game()
	await ticks(3)
	check(o.visible and not paused and o.fingers.is_empty(),"resume restores controls without stale fingers")
	touch(0,pad+Vector2(-55,0),true)
	touch(0,pad,false,true)
	check(not Input.is_action_pressed("move_left"),"cancelled touch releases action")
	touch(0,pad+Vector2(55,0),true)
	o._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(o.fingers.is_empty() and not Input.is_action_pressed("move_right"),"focus loss clears touch input")
	touch(0,pad+Vector2(55,0),true)
	app.set_touch_mode(2)
	check(not o.visible and not Input.is_action_pressed("move_right") and app.level.help.visible,"turning off touch restores desktop HUD and clears actions")
	Input.action_press("move_right")
	start=p.position.x
	await ticks(10)
	Input.action_release("move_right")
	check(p.position.x>start,"keyboard action still moves with touch overlay disabled")
	app.set_touch_mode(1)
	touch(0,pad+Vector2(55,0),true)
	app.show_result(false)
	check(not o.visible and not Input.is_action_pressed("move_right"),"death menu clears touch state")
	app.retry_checkpoint()
	await ticks(4)
	check(o.visible and o.fingers.is_empty() and app.level.player.hp==5,"retry restores fresh touch control")
	touch(0,pad+Vector2(55,0),true)
	app.level.reset()
	await process_frame
	await process_frame
	check(o.fingers.is_empty() and not Input.is_action_pressed("move_right"),"external checkpoint reset clears old hero's touches")
	app.show_title()
	check(not o.visible and o.fingers.is_empty(),"return to title hides overlay")
	print("Sacred Oath MOBILE TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
