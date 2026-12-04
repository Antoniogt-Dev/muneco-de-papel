extends Node2D
## Punto de entrada.
##
## Esc abre la pausa: Resume, Options, Exit to Main Menu.
## Hay 5 niveles. Al limpiar la sala final se pasa al siguiente.

const COLOR_MESA := Color("6e4b32")

var mazmorra: Mazmorra
var hud: Hud
var menus: Menus
var mundo: Node2D
var finalizado := false
var en_juego := false
var sacudida := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mundo = Node2D.new()
	mundo.name = "Mundo"
	add_child(mundo)
	var capa := CanvasLayer.new()
	capa.name = "Interfaz"
	capa.layer = 20
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa)
	hud = Hud.new()
	hud.visible = false
	capa.add_child(hud)
	menus = Menus.new()
	add_child(menus)
	menus.jugar_pulsado.connect(empezar_partida)
	menus.reanudar_pulsado.connect(reanudar)
	menus.menu_principal_pulsado.connect(volver_al_menu)


func _process(delta: float) -> void:
	if get_tree().paused or sacudida <= 0.0:
		mundo.position = Vector2.ZERO
		return
	mundo.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * sacudida * 6.0
	sacudida = move_toward(sacudida, 0.0, delta * 2.4)


func _input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_al_pulsar_escape()
		elif evento.physical_keycode == KEY_R and en_juego and not get_tree().paused and not menus.opciones_abiertas():
			finalizado = false
			hud.mostrar_final("")
			mazmorra.reiniciar_nivel()


func _draw() -> void:
	draw_rect(Rect2(-2000, -2000, 6000, 6000), COLOR_MESA)
	if mazmorra == null:
		return
	var vista := get_viewport_rect().size
	if vista.x < 200.0:
		vista = Vector2(1280, 720)
	var origen := Sala.origen_en(vista)
	draw_rect(Rect2(origen + Vector2(12, 14), Vector2(Sala.ANCHO, Sala.ALTO)), Color(0, 0, 0, 0.28))


func empezar_partida() -> void:
	finalizado = false
	hud.mostrar_final("")
	_crear_partida()
	en_juego = true
	hud.visible = true
	menus.ocultar()
	get_tree().paused = false


func reanudar() -> void:
	if not en_juego:
		return
	menus.ocultar()
	get_tree().paused = false


func volver_al_menu() -> void:
	get_tree().paused = false
	en_juego = false
	finalizado = false
	hud.mostrar_final("")
	hud.visible = false
	if mazmorra:
		mazmorra.queue_free()
		mazmorra = null
	hud.mazmorra = null
	menus.mostrar_principal()


func _al_pulsar_escape() -> void:
	if menus.opciones_abiertas():
		menus.cerrar_opciones()
		return
	if not en_juego:
		return
	if menus.pausa_visible():
		reanudar()
	else:
		menus.mostrar_pausa()
		get_tree().paused = true


func _crear_partida() -> void:
	if mazmorra:
		mazmorra.queue_free()
	mazmorra = Mazmorra.new()
	mundo.add_child(mazmorra)
	hud.mazmorra = mazmorra
	mazmorra.jugador.herido.connect(func() -> void: sacudida = 1.0)
	mazmorra.jugador.murio.connect(_al_morir)
	mazmorra.victoria.connect(_al_ganar)
	mazmorra.aviso.connect(hud.mostrar_aviso)
	queue_redraw()


func _al_morir() -> void:
	_cerrar("El muñeco se ha roto.\nPulsa R para repetir o Esc para el menú.", true)


func _al_ganar() -> void:
	_cerrar("Has completado los 5 niveles.\nPulsa R para repetir o Esc para el menú.", false)


func _cerrar(texto: String, caida: bool) -> void:
	if finalizado:
		return
	finalizado = true
	if caida:
		mazmorra.jugador.caer_muneco()
	else:
		mazmorra.jugador.congelar()
	get_tree().call_group("enemigos", "congelar")
	get_tree().call_group("proyectiles", "queue_free")
	hud.mostrar_final(texto)
