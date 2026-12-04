extends CharacterBody2D
class_name Enemigo
## Bloque enemigo. "trozo" es el enemigo normal y "jefe" el de la sala final.
## El tipo se asigna antes de entrar al árbol.

var tipo_enemigo := "trozo"
var vida := 3
var vida_max := 3
var velocidad := 72.0
var radio := 16.0
var vivo := true
var color_papel := Color("e07a3d")

var _flash := 0.0
var _golpe := Vector2.ZERO

signal derrotado


func _ready() -> void:
	add_to_group("enemigos")
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(3, true)
	z_index = 5
	_aplicar_tipo()
	var colision := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = radio
	colision.shape = forma
	add_child(colision)
	queue_redraw()


func _aplicar_tipo() -> void:
	if tipo_enemigo == "jefe":
		vida_max = 8
		velocidad = 50.0
		radio = 28.0
		color_papel = Color("9c3140")
	else:
		vida_max = 3
		velocidad = 72.0
		radio = 16.0
		color_papel = Color("e07a3d")
	vida = vida_max


func _process(delta: float) -> void:
	if _flash <= 0.0:
		return
	_flash = maxf(_flash - delta * 5.0, 0.0)
	modulate = Color.WHITE.lerp(Color(1.0, 0.72, 0.66), _flash)


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	var objetivo := get_tree().get_first_node_in_group("jugador")
	var direccion := Vector2.ZERO
	if objetivo != null and bool(objetivo.get("vivo")):
		var hacia: Vector2 = objetivo.global_position - global_position
		if hacia.length() > 6.0:
			direccion = hacia.normalized()
	var separacion := _separacion()
	_golpe = _golpe.move_toward(Vector2.ZERO, 520.0 * delta)
	velocity = direccion * velocidad + separacion + _golpe
	move_and_slide()


func recibir_dano(cantidad: int, desde: Vector2 = Vector2.ZERO) -> void:
	if not vivo:
		return
	vida -= cantidad
	_flash = 1.0
	var origen := desde
	if origen == Vector2.ZERO:
		var jugador = get_tree().get_first_node_in_group("jugador")
		if jugador:
			origen = jugador.global_position
	var alejarse := global_position - origen
	if alejarse.length_squared() > 0.01:
		_golpe = alejarse.normalized() * (220.0 if tipo_enemigo == "jefe" else 160.0)
	queue_redraw()
	if vida <= 0:
		_morir()


func congelar() -> void:
	vivo = false
	velocity = Vector2.ZERO
	set_physics_process(false)


func _morir() -> void:
	if not vivo:
		return
	vivo = false
	_soltar_recortes()
	derrotado.emit()
	queue_free()


func _separacion() -> Vector2:
	var empuje := Vector2.ZERO
	for nodo in get_tree().get_nodes_in_group("enemigos"):
		if nodo == self:
			continue
		var otro := nodo as Node2D
		if otro == null:
			continue
		var diff := global_position - otro.global_position
		var dist := diff.length()
		var minimo := radio + float(otro.get("radio")) * 0.85
		if dist > 0.1 and dist < minimo:
			empuje += diff.normalized() * (minimo - dist) * 6.0
	return empuje


func _soltar_recortes() -> void:
	var padre := get_parent()
	if padre == null:
		return
	for _i in 7:
		var tam := randf_range(5.0, 11.0)
		var poly := Polygon2D.new()
		poly.z_index = 8
		poly.polygon = PackedVector2Array([
			Vector2(-tam, -tam * 0.45),
			Vector2(tam * 0.8, -tam * 0.6),
			Vector2(tam * 0.35, tam * 0.55),
			Vector2(-tam * 0.55, tam * 0.4),
		])
		poly.color = color_papel.lightened(randf() * 0.18)
		padre.add_child(poly)
		poly.global_position = global_position
		poly.rotation = randf() * TAU
		var destino := poly.position + Vector2(randf_range(-48, 48), randf_range(-48, 48))
		var animacion := poly.create_tween()
		animacion.set_parallel(true)
		animacion.tween_property(poly, "position", destino, 0.34)
		animacion.tween_property(poly, "modulate:a", 0.0, 0.34)
		animacion.chain().tween_callback(poly.queue_free)


func _dibujar_vida(r: float) -> void:
	if tipo_enemigo == "jefe":
		var ratio := clampf(float(vida) / float(vida_max), 0.0, 1.0)
		draw_rect(Rect2(-r, -r - 14, r * 2.0, 7), Color("3a2a22"))
		draw_rect(Rect2(-r, -r - 14, r * 2.0 * ratio, 7), Color("e23b3b"))
		return
	for i in vida_max:
		var origen := Vector2(-r + float(i) * 11.0, -r - 14.0)
		draw_rect(Rect2(origen, Vector2(8, 8)), Color("3a2a22"))
		if i < vida:
			draw_rect(Rect2(origen + Vector2(1, 1), Vector2(6, 6)), Color("e23b3b"))


func _draw() -> void:
	var r := radio
	var cuerpo := PackedVector2Array([
		Vector2(-r, -r + 4),
		Vector2(-r + 4, -r),
		Vector2(r - 14, -r),
		Vector2(r, -r + 14),
		Vector2(r, r - 3),
		Vector2(r - 4, r),
		Vector2(-r + 3, r),
		Vector2(-r, r - 4),
	])
	draw_colored_polygon(cuerpo, color_papel.darkened(0.28))
	var relleno := PackedVector2Array()
	for punto in cuerpo:
		relleno.append(punto * 0.9)
	draw_colored_polygon(relleno, color_papel)
	draw_colored_polygon(PackedVector2Array([
		Vector2(r - 14, -r),
		Vector2(r, -r + 14),
		Vector2(r - 14, -r + 14),
	]), color_papel.darkened(0.22))
	var ojo := maxf(r * 0.16, 3.0)
	draw_circle(Vector2(-r * 0.28, -r * 0.08), ojo, Color("f7f3ea"))
	draw_circle(Vector2(r * 0.28, -r * 0.08), ojo, Color("f7f3ea"))
	draw_circle(Vector2(-r * 0.28, -r * 0.06), ojo * 0.45, Color("2a2420"))
	draw_circle(Vector2(r * 0.28, -r * 0.06), ojo * 0.45, Color("2a2420"))
	_dibujar_vida(r)
