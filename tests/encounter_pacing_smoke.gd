extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func ticks(n:int):
	for i in n:
		await physics_frame
		await process_frame
func check(ok:bool,label:String):
	if ok:print("PASS ",label)
	else:
		push_error("FAIL "+label)
		failures+=1
func place(p,where:Vector2):
	p.position=where
	p.velocity=Vector2.ZERO
	p.invulnerable=100
	p.begin("idle")
func ready_enemy(e,x:float):
	e.position.x=x
	e.windup=0
	e.recovery=0
	e.stagger=0
	e.cooldown=0
	e.hits=0
	e.hitstop=0
func run():
	var s=load("res://level.tscn").instantiate()
	root.add_child(s)
	await ticks(5)
	var p=s.player
	for e in s.enemies:e.set_process(false)
	check(s.sector_rosters.size()==8 and s.sector_rosters[0].size()==3 and s.sector_rosters[7].size()==1,"sector rosters contain actual defenders")
	# The next sector cannot launch attacks through the gate.
	var next=s.sector_rosters[1][0]
	place(p,Vector2(686,144))
	ready_enemy(next,735)
	next.windup=0.04
	var old_x:float=next.position.x
	next._process(0.06)
	check(next.hits==0 and next.windup==0 and next.position.x==old_x,"inactive adjacent defender cancels windup without pursuing through gate")
	place(p,Vector2(775,144))
	check(s._encounter_active(next),"defender activates on entering its sector")
	# Two real enemies on opposite sides in sector one: one windup at a
	# time, both get repeated chances to attack rather than being starved.
	var a=s.sector_rosters[0][0]
	var b=s.sector_rosters[0][1]
	place(p,Vector2(220,144))
	ready_enemy(a,194)
	ready_enemy(b,246)
	a.set_process(true)
	b.set_process(true)
	var peak=0
	for i in 150:
		await ticks(1)
		peak=maxi(peak,int(a.windup>0)+int(b.windup>0))
	a.set_process(false)
	b.set_process(false)
	check(peak==1 and a.hits>0 and b.hits>0,"early encounter serializes real windups and both defenders attack")
	# Physical pursuit spacing: rear guard cannot walk through front guard.
	place(p,Vector2(170,144))
	ready_enemy(a,210)
	ready_enemy(b,233)
	var proposed:float=s._space_approach(b,196)
	check(proposed>=a.position.x+s.DEFENDER_GAP,"rear guard respects minimum spacing")
	var original_x:float=b.position.x
	b.set_process(true)
	await ticks(12)
	b.set_process(false)
	check(b.position.x>=a.position.x+s.DEFENDER_GAP-0.01 and b.position.x<=original_x,"actual pursuit cannot stack onto front guard")
	# Later encounters can have two threats with deliberately separated
	# impact times. Test normal enemy request path, not direct attack start.
	var late=s.sector_rosters[2]
	var shield=late[0]
	var sword=late[1]
	var archer=late[2]
	place(p,Vector2(1715,144))
	ready_enemy(shield,1690)
	ready_enemy(sword,1740)
	ready_enemy(archer,1875)
	shield._request_attack()
	check(shield.windup>0,"later sector starts primary attack")
	sword._request_attack()
	check(sword.windup==0,"next windup cannot start on the same frame")
	await ticks(13)
	shield.windup=0.13
	sword._request_attack()
	check(sword.windup>0 and shield.windup>0 and absf(shield.windup-sword.windup)>=s.MIN_CONTACT_GAP,"opposite flank can attack with separated contact timing")
	await ticks(13)
	archer._request_attack()
	check(archer.windup==0,"at most two active enemy windups")
	shield.windup=0.0
	sword.windup=0.10
	archer._request_attack()
	check(archer.windup>0,"ranged threat can combine with a staggered melee threat")
	# Same flank cannot coordinate two melee attacks concurrently.
	archer.windup=0
	shield.windup=0
	sword.position.x=1740
	shield.position.x=1750
	await ticks(13)
	shield._request_attack()
	check(shield.windup==0,"same-flank melee pileup is denied")
	# Death/reset frees reservations, gates and old references.
	s.checkpoint=2
	s.reset()
	await ticks(3)
	check(s.sector_rosters.size()==6 and not s.sector_rosters.has(0) and s.sector_rosters[2].size()==4 and s.next_attack_at.is_empty(),"checkpoint rebuilds live encounter rosters and clears attack reservations")
	check(s.enemies.back().max_hp==28,"boss remains toughest defender")
	print("Sacred Oath ENCOUNTER PACING TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
