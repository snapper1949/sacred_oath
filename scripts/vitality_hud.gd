extends Control
var level:Node
var touch_active=false
var gold=Color("#c3a16c")
var ivory=Color("#f3dcba")
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(_delta):
	queue_redraw()
func _draw():
	if not is_instance_valid(level) or not is_instance_valid(level.player):return
	var player=level.player
	var f=ThemeDB.fallback_font
	draw_rect(Rect2(5,4,120,27),Color("#201b20e6"))
	draw_rect(Rect2(5,4,120,27),Color("#9a7345"),false,1)
	draw_string(f,Vector2(9,13),"VITALITY",HORIZONTAL_ALIGNMENT_LEFT,-1,7,ivory)
	for i in 5:
		var x=49+i*14
		draw_rect(Rect2(x,8,12,7),Color("#38282b"))
		draw_rect(Rect2(x,8,12,7),gold,false,1)
		if i<player.hp:
			draw_rect(Rect2(x+1,9,10,5),Color("#bb3c3c"))
			draw_rect(Rect2(x+1,9,10,1),Color("#e77b61"))
	draw_string(f,Vector2(9,24),"STAMINA",HORIZONTAL_ALIGNMENT_LEFT,-1,7,ivory)
	draw_rect(Rect2(49,18,68,6),Color("#35292c"))
	draw_rect(Rect2(49,18,68,6),gold,false,1)
	draw_rect(Rect2(50,19,66*clampf(player.stamina/100.0,0,1),4),Color("#c8ad68"))
	var alive=0
	for enemy in level.enemies:
		if enemy.hp>0:alive+=1
	draw_rect(Rect2(184,4,131,27),Color("#201b20e6"))
	draw_rect(Rect2(184,4,131,27),Color("#9a7345"),false,1)
	draw_string(f,Vector2(190,13),"01 / "+level.STAGE_NAMES[level.area_index],HORIZONTAL_ALIGNMENT_LEFT,120,8,ivory)
	draw_string(f,Vector2(190,24),"FOES %d/%d   SECTOR %d/%d" %[level.TOTAL_DEFENDERS-alive,level.TOTAL_DEFENDERS,level.area_index+1,level.STAGE_NAMES.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,7,gold)

	# Contextual prompt only when the action can be used.
	if touch_active:return
	if player.state=="charge":
		var ratio=clampf(player.state_time/player.CHARGE_THRESHOLD,0,1)
		draw_rect(Rect2(131,8,47,14),Color("#201b20e6"))
		draw_rect(Rect2(131,8,47,14),gold,false,1)
		draw_string(f,Vector2(134,16),"READY" if ratio>=1 else "CHARGE",HORIZONTAL_ALIGNMENT_LEFT,-1,6,ivory)
		draw_rect(Rect2(134,18,41*ratio,2),Color("#f3d58a"))
	elif level._can_finish():
		draw_rect(Rect2(131,8,47,14),Color("#201b20e6"))
		draw_rect(Rect2(131,8,47,14),gold,false,1)
		draw_string(f,Vector2(134,17),"FINISH",HORIZONTAL_ALIGNMENT_LEFT,-1,7,ivory)
