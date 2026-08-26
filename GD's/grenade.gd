extends Area2D

var velocity = Vector2.ZERO
var fall_gravity = 1200.0 
var damage = 0
var knockback = 0.0
var explosion_radius = 0.0
var floor_y = 0.0

var has_exploded = false # NEW: Stops it from exploding twice

@onready var sprite = $AnimatedSprite2D # NEW: Grabs your animated sprite

func setup(dir: Vector2, spd: float, dmg: int, kb: float, radius: float, target_floor_y: float):
	velocity = Vector2(dir.x * spd, -400.0) 
	damage = dmg
	knockback = kb
	explosion_radius = radius
	floor_y = target_floor_y 
	
	sprite.play("throw") # Play the flying animation

func _process(delta):
	# Don't keep falling if we are already exploding!
	if has_exploded:
		return 
		
	velocity.y += fall_gravity * delta
	global_position += velocity * delta
	
	if global_position.y >= floor_y:
		global_position.y = floor_y 
		explode()

func explode():
	has_exploded = true
	velocity = Vector2.ZERO 
	
	# NEW: Play the explosion animation!
	sprite.play("explode") 
	
	var player = get_tree().get_first_node_in_group("player")
	if player and global_position.distance_to(player.global_position) <= explosion_radius:
		if player.has_method("take_damage"):
			# FIXED: Pass damage AND the direction from the explosion to the player!
			var hit_dir = sign(player.global_position.x - global_position.x)
			if hit_dir == 0: hit_dir = 1.0 # Failsafe if they are exactly on top of each other
			player.take_damage(damage, hit_dir)
			
		if player.has_method("apply_knockback"):
			var kb_dir = (player.global_position - global_position).normalized()
			kb_dir.y -= 0.5 
			player.apply_knockback(kb_dir.normalized() * knockback)
			
	# NEW: Wait for the explosion animation to finish, THEN delete the grenade
	await sprite.animation_finished
	queue_free()
