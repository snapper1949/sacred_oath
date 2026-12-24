extends SceneTree

var failures=0

func _initialize():
	call_deferred("run")

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)
	else:print("PASS ",message)

func run():
	var level=load("res://level.tscn").instantiate()
	root.add_child(level)
	await process_frame
	level.checkpoint=7
	for fps in [30,60,120]:
		level.reset()
		var boss=level.enemies.back()
		var hero=level.player
		hero.position=boss.position-Vector2(118,0)
		level._process(0.01)
		boss._process(0.01)
		check(level.duel_started and boss.sprite.frame==1 and boss.windup==0,"salute on approach")
		boss.strike("heavy",14)
		check(level.banner_title=="LAST STAND","phase transition")
		hero.position=boss.position-Vector2(64,0)
		hero.invulnerable=0
		boss.stagger=0
		boss.cooldown=0
		boss._process(0.01)
		check(boss.lunging and boss.windup>0,"long attack from outside melee range")
		var start:float=boss.position.x
		for i in range(fps):
			boss._process(1.0/fps)
			if boss.windup<=0:break
		check(absf(start-boss.position.x-30)<0.05 and hero.hp==4 and boss.hits==1,"one hit over 30 units at %d FPS"%fps)
		boss.strike("heavy",14)
		boss._process(0.45)
		check(boss.sprite.frame==2,"commander kneels")
		boss._process(0.35)
		check(level.banner_title=="COMMANDER FALLEN" and boss.sprite.frame==3,"collapse")
	level.reset()
	check(not level.duel_started and level.banner_time==0 and level.combat_fx.bursts.is_empty(),"clean retry")
	quit(1 if failures else 0)
