extends Node2D

signal stone_impact(where: Vector2)
var target: CharacterBody2D
var velocity=Vector2.ZERO
var lifetime=2.0

func configure(origin:Vector2,aim:Vector2,player:CharacterBody2D) -> void:
	position=origin
	velocity=(aim-origin).normalized()*148
	target=player

func _physics_process(delta:float) -> void:
	lifetime-=delta
	if lifetime<=0 or not is_instance_valid(target):
		queue_free()
		return
	var next=position+velocity*delta
	var query=PhysicsRayQueryParameters2D.create(position,next)
	var hit=get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if hit.collider==target and target.hp>0:
			target.receive_hit(1,target.position.x-signf(velocity.x)*20)
		else:
			stone_impact.emit(hit.position)
		queue_free()
		return
	position=next
	queue_redraw()

func _draw() -> void:
	var n=velocity.normalized()
	draw_line(-n*8,n*2,Color("#BDA47D"),1,false)
	draw_line(n,n*3,Color("#E5D7B4"),1,false)
