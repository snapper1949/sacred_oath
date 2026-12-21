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
	var p=s.player
	for d in s.enemies:d.set_process(false)
	var enemy=s.enemies[0]
	var shield=s.enemies[1]
	var boss=s.enemies.back()
	check(p.enhanced_combat and enemy.enhanced_combat and enemy.attack_length<0.4 and enemy.patrol_radius>100,"expanded level uses aggressive pursuit and quicker windup")
	place(p,Vector2(enemy.position.x-120,144))
	var start:float=enemy.position.x
	enemy.set_process(true)
	await ticks(24)
	enemy.set_process(false)
	check(start-enemy.position.x>25,"swordsman actively pursues at extended detection distance")
	enemy.direction=-1
	place(p,enemy.position-Vector2(22,0))
	p.facing=1
	s._attack("light1",1,38)
	check(enemy.knockback_velocity>=45 and enemy.stagger>0,"light creates directional enemy recoil")
	enemy.hitstop=0
	enemy.set_process(true)
	start=enemy.position.x
	await ticks(9)
	enemy.set_process(false)
	check(enemy.position.x>start and enemy.sprite.texture==enemy.textures.hurt,"enemy displacement and authored hurt pose")
	place(p,shield.position-Vector2(23,0))
	p.facing=1
	shield.direction=-1
	p.begin("light1")
	s._attack("light1",1,38)
	check(shield.hp==5 and shield.knockback_velocity>0 and p.contact_recoil_velocity<0,"shield deflection recoils both fighters")
	place(p,Vector2(55,144))
	p.hp=5
	p.receive_hit(1,p.position.x+20)
	check(p.velocity.x<=-140 and p.hurt_duration>=0.34 and p.state=="hurt","hero light damage knocks back and animates hurt")
	place(p,Vector2(55,144))
	p.hp=5
	p.receive_hit(2,p.position.x-20,true)
	check(p.hp==3 and p.velocity.x>=210 and p.hurt_duration>=0.45,"heavy damage is stronger and longer")
	place(p,Vector2(55,144))
	p.hp=5
	p.stamina=100
	p.facing=1
	p.begin("block")
	p.guard_time=0.3
	check(p.receive_hit(1,p.position.x+20)=="blocked" and p.contact_recoil_velocity<0 and p.sprite.frame==4,"confirmed shield block uses recoil pose and body impulse")
	check(boss.max_hp==28 and not boss.finishable() and not boss.is_enraged(),"commander has highest HP and resists contextual finishers")
	place(p,boss.position-Vector2(35,0))
	p.hp=5
	p.facing=1
	boss.direction=-1
	boss._begin_attack()
	var phase_one:float=boss.attack_length
	boss.hp=14
	boss._begin_attack()
	check(boss.is_enraged() and boss.power_attack,"half vitality activates aggressive boss phase and power telegraph")
	var power_time:float=boss.windup
	boss.strike("light1",1)
	check(boss.windup==power_time and boss.stagger==0,"power swing resists light interruption")
	boss.strike("heavy",3)
	check(boss.windup==0 and boss.stagger>0 and boss.interrupt_lockout>0,"heavy cuts interrupt telegraphed power attack")
	boss._begin_attack()
	var protected_windup:float=boss.windup
	boss.strike("heavy",3)
	check(boss.windup==protected_windup and boss.stagger==0,"boss poise prevents repeated heavy attacks from stun-locking")
	boss.interrupt_lockout=0
	boss._begin_attack()
	boss._begin_attack()
	check(boss.attack_length<phase_one+0.12,"enraged boss winds up faster")
	boss.attack_serial=1
	boss._begin_attack()
	boss.stagger=0
	boss.recovery=0
	boss.hitstop=0
	boss.set_process(true)
	await ticks(46)
	boss.set_process(false)
	check(p.hp==3,"commander power strike inflicts two vitality and recoil")
	boss.hp=8
	boss.react("charged",1)
	check(boss.knockdown==0 and boss.knockback_velocity<45,"commander resists knockdown and large recoil")
	print("Sacred Oath INTENSITY TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
