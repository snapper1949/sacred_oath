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
	var scene=load("res://level.tscn").instantiate()
	root.add_child(scene)
	await ticks(4)
	var p=scene.player
	check(root.content_scale_size==Vector2i(640,360) and scene.camera.zoom==Vector2(2,2),"640x360 presentation preserves 320x180 world framing")
	var ok=p.sprite.scale==Vector2(0.5,0.5)
	for clip in p.clips.values():
		ok=ok and clip.texture.get_width()==clip.count*192 and clip.texture.get_height()==160
	check(ok and p.clips.idle.count==12,"all twenty-two hero HD atlas clips preserve frames and world scale")
	for enemy in scene.enemies:enemy.set_process(false)
	ok=true
	for enemy in scene.enemies:
		ok=ok and enemy.sprite.scale==Vector2(0.5,0.5) and enemy.textures.idle.get_width()==192*enemy.idle_frames and enemy.textures.attack.get_height()==160
	check(ok,"all enemy classes use 2x source artwork with original world scale")
	check(scene.far_layer.texture.get_width()==1280 and scene.mid_layer.texture.get_width()==1500 and scene.masonry.get_width()==288,"high-density background and foreground art")
	check(scene.background_layer.scale==Vector2(2,2) and scene.hud.get_parent().scale==Vector2(2,2),"background and HUD canvas scales match camera")
	var fx=scene.combat_fx
	fx.clear()
	fx.emit_slash("light1",Vector2(125,120),1,38)
	var light=fx.bursts.back()
	fx.emit_slash("heavy",Vector2(125,120),-1,45)
	var heavy=fx.bursts.back()
	fx.emit_slash("light2",Vector2(125,120),1,38)
	var combo=fx.bursts.back()
	fx.emit_slash("air_attack",Vector2(125,120),1,38)
	var air=fx.bursts.back()
	check(light.kind=="sword_arc" and heavy.thickness>light.thickness and heavy.radius>light.radius and heavy.life>light.life,"heavy slash has larger thicker longer ribbon")
	check(heavy.dir==-1 and combo.reverse and air.tilt>0,"slash effect mirrors and distinguishes combo and air direction")
	check(fx._arc_point(Vector2(125,120),1,0,30).x==155 and fx._arc_point(Vector2(125,120),-1,0,30).x==95,"slash geometry mirrors around hero")
	fx.emit_burst("heavy",Vector2(125,120),1)
	check(fx.bursts.back().particles.size()==24,"stronger heavy impact spark count")
	await ticks(40)
	check(fx.bursts.is_empty(),"slash trails and sparks expire")
	scene.reset()
	check(scene.player.hd_visuals and scene.player.sprite.scale==Vector2(0.5,0.5),"checkpoint retry preserves high density settings")
	print("Sacred Oath VISUAL TEST: ","PASS" if failures==0 else "FAIL "+str(failures))
	quit(0 if failures==0 else 1)
