extends Area2D
## Recorte de papel que lanza el muñeco. Viaja en línea recta.

var velocidad := Vector2.ZERO
var vida := 1.15
var _gastado := false


func _ready() -> void:
	add_to_group("proyectiles")
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(1, true)
	set_collision_mask_value(3, true)
	monitoring = true
	monitorable = false
	z_index = 6
	var colision := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 6.0
	colision.shape = forma
	add_child(colision)
	body_entered.connect(_al_chocar)
	call_deferred("_comprobar_solape")


func lanzar(direccion: Vector2) -> void:
	var dir := direccion.normalized()
	velocidad = dir * 520.0
	rotation = dir.angle() + PI * 0.5


func _physics_process(delta: float) -> void:
	position += velocidad * delta
	vida -= delta
	if not Rect2(0, 0, Sala.ANCHO, Sala.ALTO).has_point(position):
		queue_free()
		return
	if vida <= 0.0:
		queue_free()


func _comprobar_solape() -> void:
	if not is_inside_tree():
		return
	for cuerpo in get_overlapping_bodies():
		_al_chocar(cuerpo)


func _al_chocar(cuerpo: Node) -> void:
	if _gastado or cuerpo == null:
		return
	if cuerpo.is_in_group("enemigos") and cuerpo.has_method("recibir_dano"):
		_gastado = true
		cuerpo.call("recibir_dano", 1, global_position)
		queue_free()
	elif cuerpo.is_in_group("muros"):
		_gastado = true
		queue_free()


func _draw() -> void:
	var puntos := PackedVector2Array([
		Vector2(-5, 9), Vector2(-3, -8), Vector2(2, -10),
		Vector2(6, -3), Vector2(4, 8), Vector2(-1, 11),
	])
	draw_colored_polygon(puntos, Color("f7f3ea"))
	var linea := puntos.duplicate()
	linea.append(puntos[0])
	draw_polyline(linea, Color("d64545"), 1.6, true)
