extends CanvasLayer
class_name Menus
## Menú principal, pausa y opciones.
## La pausa usa los botones Resume, Options y Exit to Main Menu.

signal jugar_pulsado
signal reanudar_pulsado
signal menu_principal_pulsado

var _principal: Control
var _pausa: Control
var _opciones: Control
var _boton_pantalla: Button
var _origen_opciones := "menu"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_principal = _construir_principal()
	_pausa = _construir_pausa()
	_opciones = _construir_opciones()
	add_child(_principal)
	add_child(_pausa)
	add_child(_opciones)
	mostrar_principal()


func mostrar_principal() -> void:
	_principal.visible = true
	_pausa.visible = false
	_opciones.visible = false
	_boton("Play").grab_focus()


func mostrar_pausa() -> void:
	_principal.visible = false
	_pausa.visible = true
	_opciones.visible = false
	_boton("Resume").grab_focus()


func ocultar() -> void:
	_principal.visible = false
	_pausa.visible = false
	_opciones.visible = false


func pausa_visible() -> bool:
	return _pausa.visible


func opciones_abiertas() -> bool:
	return _opciones.visible


func cerrar_opciones() -> void:
	if _origen_opciones == "pausa":
		mostrar_pausa()
	else:
		mostrar_principal()


func _construir_principal() -> Control:
	var fondo := _fondo()
	var caja := _caja(fondo)
	caja.add_child(_titulo("Muñeco de papel"))
	caja.add_child(_boton_menu("Play", jugar_pulsado.emit, "Play"))
	caja.add_child(_boton_menu("Options", func() -> void: _abrir_opciones("menu"), "OptionsMenu"))
	caja.add_child(_boton_menu("Exit", func() -> void: get_tree().quit(), "Exit"))
	return fondo


func _construir_pausa() -> Control:
	var fondo := _fondo()
	var caja := _caja(fondo)
	caja.add_child(_titulo("Pause"))
	caja.add_child(_boton_menu("Resume", reanudar_pulsado.emit, "Resume"))
	caja.add_child(_boton_menu("Options", func() -> void: _abrir_opciones("pausa"), "Options"))
	caja.add_child(_boton_menu("Exit to Main Menu", menu_principal_pulsado.emit, "ExitToMenu"))
	return fondo


func _construir_opciones() -> Control:
	var fondo := _fondo()
	var caja := _caja(fondo)
	caja.add_child(_titulo("Options"))
	_boton_pantalla = _boton_menu("Fullscreen: Off", _alternar_pantalla, "Fullscreen")
	caja.add_child(_boton_pantalla)
	caja.add_child(_boton_menu("Back", cerrar_opciones, "Back"))
	_actualizar_pantalla()
	return fondo


func _abrir_opciones(origen: String) -> void:
	_origen_opciones = origen
	_principal.visible = false
	_pausa.visible = false
	_opciones.visible = true
	_actualizar_pantalla()
	_boton_pantalla.grab_focus()


func _alternar_pantalla() -> void:
	if _pantalla_completa():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_actualizar_pantalla()


func _actualizar_pantalla() -> void:
	if _boton_pantalla == null:
		return
	_boton_pantalla.text = "Fullscreen: On" if _pantalla_completa() else "Fullscreen: Off"


func _pantalla_completa() -> bool:
	var modo := DisplayServer.window_get_mode()
	return modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _fondo() -> Control:
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.12, 0.07, 0.04, 0.62)
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_child(centro)
	fondo.set_meta("centro", centro)
	return fondo


func _caja(fondo: Control) -> VBoxContainer:
	var centro: CenterContainer = fondo.get_meta("centro")
	var panel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("f4efe2")
	estilo.border_color = Color("4a3428")
	estilo.set_border_width_all(4)
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(caja)
	return caja


func _titulo(texto: String) -> Label:
	var titulo := Label.new()
	titulo.text = texto
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color("3a2a22"))
	return titulo


func _boton_menu(texto: String, al_pulsar: Callable, nombre: String) -> Button:
	var boton := Button.new()
	boton.name = nombre
	boton.text = texto
	boton.custom_minimum_size = Vector2(320, 52)
	boton.add_theme_font_size_override("font_size", 20)
	var tinta := Color("3a2a22")
	boton.add_theme_color_override("font_color", tinta)
	boton.add_theme_color_override("font_focus_color", tinta)
	boton.add_theme_color_override("font_hover_color", tinta)
	boton.add_theme_color_override("font_pressed_color", tinta)
	boton.add_theme_color_override("font_hover_pressed_color", tinta)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("f7f1e2")
	normal.border_color = Color("4a3428")
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(6)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("fff8ea")
	var pulsado := normal.duplicate() as StyleBoxFlat
	pulsado.bg_color = Color("e7d7b4")
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", hover)
	boton.add_theme_stylebox_override("pressed", pulsado)
	boton.add_theme_stylebox_override("focus", hover)
	boton.pressed.connect(al_pulsar)
	return boton


func _boton(nombre: String) -> Button:
	return find_child(nombre, true, false) as Button
