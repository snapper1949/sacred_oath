extends Control
var level:Node
var touch_active=false
var gold=Color("#c3a16c")
var ivory=Color("#f3dcba")
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(_delta):
	queue_redraw()
func _draw_meter(track:Rect2,fraction:float,tint:Color)->void:
	draw_rect(track.grow(0.5),Color("#171319db"))
	var fill_width=roundf(track.size.x*clampf(fraction,0.0,1.0))
	if fill_width>0:
		draw_rect(Rect2(track.position,Vector2(fill_width,track.size.y)),tint)
func _draw():
	if not is_instance_valid(level) or not is_instance_valid(level.player):return
	var player=level.player
	_draw_duel_title()
	var f=ThemeDB.fallback_font
	# Two unlabelled, continuous meters, with dark tracks for contrast
	# against the brighter fortress sky and masonry.
	_draw_meter(Rect2(7,8,110,4),float(player.hp)/float(player.MAX_HP),Color("#ca4744"))
	_draw_meter(Rect2(7,16,110,3),player.stamina/100.0,Color("#d5b66c"))
	var alive=0
	for enemy in level.enemies:
		if enemy.hp>0:alive+=1
	draw_rect(Rect2(184,4,131,27),Color("#201b20e6"))
	draw_rect(Rect2(184,4,131,27),Color("#9a7345"),false,1)
	draw_string(f,Vector2(190,13),"01 / "+level.STAGE_NAMES[level.area_index],HORIZONTAL_ALIGNMENT_LEFT,120,8,ivory)
	draw_string(f,Vector2(190,24),"FOES %d/%d   SECTOR %d/%d" %[level.TOTAL_DEFENDERS-alive,level.TOTAL_DEFENDERS,level.area_index+1,level.STAGE_NAMES.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,7,gold)

	# Contextual prompt only when the action can be used.
	if touch_active:return
	if player.held_attack!="":
		var ratio=player.charge_ratio()
		draw_rect(Rect2(131,8,47,14),Color("#201b20e6"))
		draw_rect(Rect2(131,8,47,14),gold,false,1)
		draw_string(f,Vector2(134,16),"READY" if ratio>=1 else "CHARGE",HORIZONTAL_ALIGNMENT_LEFT,-1,6,ivory)
		draw_rect(Rect2(134,18,41*ratio,2),Color("#f3d58a"))

func _draw_duel_title()->void:
	if level.banner_time<=0 or level.player.hp<=0 or level.finished:return
	var weight=clampf(minf(1.25-level.banner_time,level.banner_time)*6,0,1)
	var half=roundf(81*weight)
	var tint=Color("#ff9464") if level.banner_title=="LAST STAND" else ivory
	draw_rect(Rect2(160-half,33,half*2,16),Color("#1b1419eb"))
	for y in [33,48]:
		draw_rect(Rect2(160-half,y,half*2,1),gold)
	if weight>0.85:
		draw_string(ThemeDB.fallback_font,Vector2(79,44),level.banner_title,HORIZONTAL_ALIGNMENT_CENTER,162,9,tint)
