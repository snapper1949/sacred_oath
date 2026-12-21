extends Control
var elapsed=0.0
var motion=true
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(delta):
	if motion:
		elapsed+=delta
		queue_redraw()
func _draw():
	for i in 24:
		var x=fposmod(350.0+i*71.0+elapsed*(5.0+i%4),290.0)+350.0
		if x>638:continue
		var y=360.0-fposmod(i*43.0+elapsed*(8.0+i%7),260.0)
		var alpha=0.2+0.35*(sin(i*2.4+elapsed*1.8)+1.0)*0.5
		draw_rect(Rect2(roundf(x),roundf(y),2 if i%6==0 else 1,1),Color(1.0,0.56,0.20,alpha))
