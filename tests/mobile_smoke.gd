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
	var charge=find_button(o,"charge")
	var start:float=p.position.x
	touch(0,pad+Vector2(50,0),true)
	await ticks(12)
	check(Input.is_action_pressed("move_right") and p.position.x>start+10,"touch direction moves actual knight")
	touch(1,jump,true)
	await ticks(4)
	check(Input.is_action_pressed("jump") and Input.is_action_pressed("move_right") and p.position.y<144,"independent movement and jump touches")
	touch(2,slash,true)
	await ticks(4)
	check(Input.is_action_pressed("light") and Input.is_action_pressed("jump") and Input.is_action_pressed("move_right") and p.state=="air_attack","three-finger jump, movement and air slash")
	touch(2,slash,false)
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
	touch(5,charge,true)
	await ticks(48)
	check(p.state=="charge" and p.state_time>=p.CHARGE_THRESHOLD,"hold charge reaches actual attack threshold")
	touch(5,charge,false)
	await ticks(3)
	check(p.state=="charged","releasing charge triggers charged strike")
	await ticks(48)
	for action in ["heavy","shield_bash","dodge","finisher"]:
		var center=find_button(o,action)
		touch(2,center,true)
		check(Input.is_action_pressed(action),"mapped touch action "+action)
		touch(2,center,false)
		check(not Input.is_action_pressed(action),"release "+action)
		await ticks(2)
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
