extends CharacterBody2D
class_name Jugador
## El jugador mueve y dispara. No dibuja al personaje.
## El aspecto vive en el hijo MunecoPapel (o en el Spine que lo sustituya).

const ESCENA_PROYECTIL := preload("res://scripts/proyectil.gd")

@export var velocidad := 250.0
@export var cadencia := 0.30
@export var corazones_max := 4

var corazones := 3
var vivo := true
var caido := false
var invulnerable := 0.0
var golpe := Vector2.ZERO

var _cadencia := 0.0

@onready var muneco: PersonajeVisible = $MunecoPapel

signal herido
signal murio


func _ready() -> void:
	add_to_group("jugador")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)
	motion_mode = MOTION_MODE_FLOATING
	z_index = 5
	corazones = maxi(corazones_max - 1, 1)


func _process(_delta: float) -> void:
	if muneco:
		muneco.establecer_parpadeo(vivo and invulnerable > 0.0)


func _physics_process(delta: float) -> void:
	invulnerable = maxf(invulnerable - delta, 0.0)
	_cadencia = maxf(_cadencia - delta, 0.0)
	if caido or not vivo:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var movimiento := _vector_teclas(KEY_A, KEY_D, KEY_W, KEY_S)
	var disparo := _vector_teclas(KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN)
	if movimiento != Vector2.ZERO:
		movimiento = movimiento.normalized()
		muneco.reproducir(PersonajeVisible.ANIM_WALK)
		if disparo == Vector2.ZERO:
			muneco.mirar(movimiento.x)
	else:
		muneco.reproducir(PersonajeVisible.ANIM_IDLE)

	golpe = golpe.move_toward(Vector2.ZERO, 900.0 * delta)
	velocity = movimiento * velocidad + golpe
	move_and_slide()

	if disparo != Vector2.ZERO and _cadencia <= 0.0:
		_disparar(disparo.normalized())
		_cadencia = cadencia

	if invulnerable <= 0.0:
		var enemigo := _enemigo_que_toca()
		if enemigo:
			recibir_dano(enemigo.global_position)


func puede_curarse() -> bool:
	return vivo and corazones < corazones_max


func curar(cantidad: int) -> void:
	if not puede_curarse():
		return
	corazones = mini(corazones_max, corazones + cantidad)


func recibir_dano(desde: Vector2) -> void:
	if not vivo or invulnerable > 0.0:
		return
	corazones -= 1
	invulnerable = 1.0
	var alejarse := global_position - desde
	if alejarse.length_squared() > 0.01:
		golpe = alejarse.normalized() * 280.0
	muneco.reproducir(PersonajeVisible.ANIM_HURT)
	herido.emit()
	if corazones <= 0:
		caer_muneco()
		murio.emit()


func caer_muneco() -> void:
	vivo = false
	caido = true
	velocity = Vector2.ZERO
	if muneco:
		muneco.caer()


func congelar() -> void:
	vivo = false
	velocity = Vector2.ZERO
	if muneco and not caido:
		muneco.reproducir(PersonajeVisible.ANIM_IDLE)


func revivir() -> void:
	vivo = true
	caido = false
	corazones = maxi(corazones_max - 1, 1)
	invulnerable = 0.0
	golpe = Vector2.ZERO
	velocity = Vector2.ZERO
	if muneco:
		muneco.reiniciar()


func preparar_entrada() -> void:
	velocity = Vector2.ZERO
	golpe = Vector2.ZERO


func _disparar(direccion: Vector2) -> void:
	var tiro: Area2D = ESCENA_PROYECTIL.new()
	var sala := get_parent()
	if sala == null:
		return
	sala.add_child(tiro)
	tiro.global_position = global_position + direccion * 28.0
	tiro.call("lanzar", direccion)
	muneco.apuntar(direccion)
	if direccion.x != 0.0:
		muneco.mirar(direccion.x)
	muneco.reproducir(PersonajeVisible.ANIM_SHOOT)


func _enemigo_que_toca() -> Node2D:
	var mejor: Node2D = null
	var mejor_dist := 99999.0
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		var enemigo := nodo as Node2D
		if enemigo == null or not bool(enemigo.get("vivo")):
			continue
		var alcance := 16.0 + float(enemigo.get("radio"))
		var dist := global_position.distance_to(enemigo.global_position)
		if dist < alcance and dist < mejor_dist:
			mejor = enemigo
			mejor_dist = dist
	return mejor


func _vector_teclas(neg_x: Key, pos_x: Key, neg_y: Key, pos_y: Key) -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(pos_x)) - float(Input.is_physical_key_pressed(neg_x)),
		float(Input.is_physical_key_pressed(pos_y)) - float(Input.is_physical_key_pressed(neg_y))
	)
