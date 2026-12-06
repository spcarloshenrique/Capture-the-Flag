extends CharacterBody3D

@export var bola_scene: PackedScene
@export var forca_arremesso: float = 15.0

const SPEED = 50.0
const RUNNING_SPEED = 70.0
const JUMP_VELOCITY = 8.0

const MOUSE_SENSITIVITY = 0.005

var monte_proximo: Area3D = null
var bola_na_mao: RigidBody3D = null

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var maquina_estado = animation_tree.get("parameters/playback")
@onready var pivot: Node3D = $pivot
@onready var camera: Camera3D = $pivot/Camera3D
@onready var mao: Marker3D = %Mao

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif Input.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rot_y: float = -event.relative.x * MOUSE_SENSITIVITY
		pivot.rotate_y(rot_y)
		
		# Limita o pescoço em 40 graus e gira o corpo com o excesso
		var limite_pescoco: float = deg_to_rad(40)
		if pivot.rotation.y > limite_pescoco:
			rotate_y(pivot.rotation.y - limite_pescoco)
			pivot.rotation.y = limite_pescoco
		elif pivot.rotation.y < -limite_pescoco:
			rotate_y(pivot.rotation.y + limite_pescoco)
			pivot.rotation.y = -limite_pescoco
			
		# Rotação vertical da câmera (cima e baixo)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-60), deg_to_rad(60))

func _physics_process(delta: float) -> void:
	# Aplica gravidade
	if not is_on_floor():
		velocity += get_gravity() * 2 * delta

	# Pulo
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		maquina_estado.travel("Jump")

	# Direção do movimento baseada na rotação global da câmera/pivot
	var input_dir := Input.get_vector("left", "right", "up", "down")
	var direction := (pivot.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	var current_speed = RUNNING_SPEED if Input.is_action_pressed("run") else SPEED
	
	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	
	if is_on_floor():
		if direction:
			if current_speed == RUNNING_SPEED:
				maquina_estado.travel("Running")
			else:
				maquina_estado.travel("Walking")
		else:
			maquina_estado.travel("Idle")

func _unhandled_input(event):
	if event.is_action_pressed("take") and monte_proximo and bola_na_mao == null:
		pegar_bola()
	elif event.is_action_pressed("throw") and bola_na_mao:
		arremessar_bola()

func pegar_bola():
	bola_na_mao = bola_scene.instantiate()
	mao.add_child(bola_na_mao)
	bola_na_mao.freeze = true
	bola_na_mao.position = Vector3.ZERO
	bola_na_mao.rotation = Vector3.ZERO

func arremessar_bola():
	var bola = bola_na_mao
	bola_na_mao = null

	var posicao_global = bola.global_position
	bola.get_parent().remove_child(bola)
	get_tree().current_scene.add_child(bola)
	bola.global_position = posicao_global

	var camera = get_viewport().get_camera_3d()
	var direcao = -camera.global_transform.basis.z
	bola.freeze = false
	bola.apply_central_impulse(direcao * forca_arremesso)
