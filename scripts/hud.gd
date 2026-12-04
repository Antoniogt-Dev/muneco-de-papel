extends Node2D
class_name Hud
## Marcadores en pantalla: vida, sala, mapa y avisos.

const COLOR_TEXTO := Color("f3e6cf")
const COLOR_PAPEL := Color("f7f1e2")
const COLOR_TINTA := Color("3a2a22")

var mazmorra: Mazmorra
var mensaje_final := ""
var _aviso := ""
var _aviso_tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func mostrar_aviso(texto: String) -> void:
	_aviso = texto
	_aviso_tiempo = 1.8


func mostrar_final(texto: String) -> void:
	mensaje_final = texto
	_aviso = ""


func _process(delta: float) -> void:
	if _aviso_tiempo > 0.0:
		_aviso_tiempo = maxf(_aviso_tiempo - delta, 0.0)
		if _aviso_tiempo == 0.0:
			_aviso = ""
	queue_redraw()


func _draw() -> void:
	if mazmorra == null or mazmorra.jugador == null:
		return
	var fuente := ThemeDB.fallback_font
	if fuente == null:
		return
	var vista := get_viewport_rect().size
	_dibujar_titulo(fuente)
	_dibujar_corazones(Vector2(300, 34))
	_dibujar_mapa(vista, fuente)
	_dibujar_pie(vista, fuente)
	if _aviso != "":
		_dibujar_aviso(vista, fuente)
	if mensaje_final != "":
		_dibujar_final(vista, fuente)


func _forma_corazon(centro: Vector2, escala: float) -> PackedVector2Array:
	var base := PackedVector2Array([
		Vector2(0, 6), Vector2(-8, -1), Vector2(-6, -7), Vector2(-2, -4),
		Vector2(0, -1), Vector2(2, -4), Vector2(6, -7), Vector2(8, -1),
	])
	var puntos := PackedVector2Array()
	for p in base:
		puntos.append(centro + p * escala)
	return puntos


func _dibujar_titulo(fuente: Font) -> void:
	var titulo := "Nivel %d / %d" % [mazmorra.nivel, Mazmorra.NIVELES]
	draw_string(fuente, Vector2(36, 46), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, COLOR_TEXTO)


func _dibujar_corazones(origen: Vector2) -> void:
	var maximo: int = mazmorra.jugador.corazones_max
	var actual: int = mazmorra.jugador.corazones
	for i in maximo:
		var centro := origen + Vector2(i * 28, 0)
		if i < actual:
			draw_colored_polygon(_forma_corazon(centro, 1.0), Color("e23b3b"))
		else:
			var contorno := _forma_corazon(centro, 0.92)
			contorno.append(contorno[0])
			draw_polyline(contorno, COLOR_TEXTO, 1.6, true)


func _dibujar_pie(vista: Vector2, fuente: Font) -> void:
	draw_string(fuente, Vector2(36, vista.y - 40), mazmorra.nombre_sala(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, COLOR_TEXTO)
	draw_string(fuente, Vector2(36, vista.y - 16), mazmorra.texto_estado(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f3e6cf"))
	var ayuda := "WASD mover    Flechas disparar    Esc menú    R reiniciar"
	var ancho := fuente.get_string_size(ayuda, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(fuente, Vector2(vista.x - ancho - 36, vista.y - 28), ayuda, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COLOR_TEXTO)


func _dibujar_mapa(vista: Vector2, fuente: Font) -> void:
	var celdas: Array = mazmorra.datos.keys()
	if celdas.is_empty():
		return
	var min_x := 0
	var max_x := 0
	var min_y := 0
	var max_y := 0
	for celda in celdas:
		min_x = mini(min_x, celda.x)
		max_x = maxi(max_x, celda.x)
		min_y = mini(min_y, celda.y)
		max_y = maxi(max_y, celda.y)
	var paso := 22
	var tam := 16
	var columnas := max_x - min_x + 1
	var filas := max_y - min_y + 1
	var margen := 14
	var ancho := columnas * paso + margen
	var alto := filas * paso + margen
	var origen := Vector2(vista.x - ancho - 28, 28)
	draw_string(fuente, origen + Vector2(0, -6), "Mapa", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, COLOR_TEXTO)
	draw_rect(Rect2(origen, Vector2(ancho, alto)), Color(0.18, 0.1, 0.07, 0.45))
	for celda in celdas:
		var info: Dictionary = mazmorra.datos[celda]
		var p := origen + Vector2(margen * 0.5, margen * 0.5) + Vector2(celda.x - min_x, celda.y - min_y) * paso
		var color := Color("e6d3a8")
		if celda in mazmorra.despejadas:
			color = Color("8eae78")
		if info.get("es_jefe", false):
			color = Color("b5525a")
		draw_rect(Rect2(p, Vector2(tam, tam)), color)
		if celda == mazmorra.coord_actual:
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(tam + 4, tam + 4)), COLOR_PAPEL, false, 2.0)
		if info.get("corazon", false) and celda not in mazmorra.corazones_cogidos:
			draw_circle(p + Vector2(tam * 0.5, tam * 0.5), 3.0, Color("e23b3b"))


func _dibujar_aviso(_vista: Vector2, fuente: Font) -> void:
	var tam := fuente.get_string_size(_aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var rect := Rect2(460, 14, tam.x + 28.0, 32.0)
	draw_rect(rect, COLOR_PAPEL)
	draw_rect(rect, Color("4a3428"), false, 2.0)
	draw_string(fuente, rect.position + Vector2(14, 22), _aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COLOR_TINTA)


func _dibujar_final(vista: Vector2, fuente: Font) -> void:
	var rect := Rect2(vista.x * 0.5 - 290.0, vista.y * 0.5 - 78.0, 580.0, 156.0)
	draw_rect(rect.grow(8), Color("4a3428"))
	draw_rect(rect, COLOR_PAPEL)
	var y := rect.position.y + 62.0
	for linea in mensaje_final.split("\n"):
		var ancho := fuente.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		draw_string(
			fuente,
			Vector2(rect.position.x + (rect.size.x - ancho) * 0.5, y),
			linea,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			28,
			COLOR_TINTA
		)
		y += 40.0
