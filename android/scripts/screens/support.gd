extends Control
## Écran « Soutenir le projet » : un pourboire facultatif, via Google Play.
##
## On n'y arrive qu'après la question de calcul (ui/adult_gate.gd) : un enfant ne peut pas y
## tomber par hasard, et le prix n'est jamais montré dans le jeu. Le pourboire ne débloque rien.

signal closed

const Ui = preload("res://scripts/ui/ui.gd")
const Modal = preload("res://scripts/ui/modal.gd")

const CARD_MAX_WIDTH := 900.0

var _donate: Button
var _price: Label
var _status: Label
var _thanks: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	margin.add_theme_constant_override("margin_top", 26)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(column)

	column.add_child(Ui.label("Soutenir le projet", 54))

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.flat(Ui.CREAM, 32, 0, Color.WHITE, true))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(card)

	var inner := MarginContainer.new()
	for side in ["left", "right"]:
		inner.add_theme_constant_override("margin_" + side, 40)
	inner.add_theme_constant_override("margin_top", 30)
	inner.add_theme_constant_override("margin_bottom", 30)
	card.add_child(inner)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.custom_minimum_size = Vector2(CARD_MAX_WIDTH, 0)
	inner.add_child(box)

	box.add_child(_paragraph("Lettres en Quête est gratuite : pas de compte, pas d'abonnement, rien à débloquer pour jouer. Les décors, les voix et les mises à jour sont financés par les familles qui le souhaitent."))
	box.add_child(_paragraph("Votre geste ne change rien dans le jeu : il sert uniquement à financer la suite du projet."))

	_price = Ui.label("", 34, Color(0.85, 0.30, 0.10))
	box.add_child(_price)

	_donate = Ui.button("Faire un don", 36)
	_donate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_donate.pressed.connect(_on_donate)
	box.add_child(_donate)

	_status = Ui.label("", 24, Color(0.55, 0.17, 0.10))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)

	box.add_child(_paragraph("Le paiement est géré par Google Play : l'application ne reçoit aucune information bancaire, seulement une confirmation une fois le don terminé.", 20))

	var back := Ui.button("Retour", 28, Ui.NEUTRAL_BUTTON)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: closed.emit())
	column.add_child(back)

	Billing.state_changed.connect(_refresh)
	Billing.donated.connect(_on_donated)
	Billing.failed.connect(_on_failed)
	Billing.start()
	_refresh()


func on_back() -> void:
	if is_instance_valid(_thanks):
		_thanks.queue_free()
		_thanks = null
		return

	closed.emit()


func _paragraph(text: String, font_size: int = 26) -> Label:
	var label := Ui.label(text, font_size, Ui.DARK_TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _refresh() -> void:
	if not is_instance_valid(_donate):
		return

	if Billing.is_ready():
		_donate.disabled = false
		_donate.text = "Faire un don" if Billing.price.is_empty() else "Faire un don de %s" % Billing.price
		_price.text = "" if Billing.price.is_empty() else "Don proposé : %s" % Billing.price
		_status.text = ""
	elif Billing.is_connecting():
		_donate.disabled = true
		_donate.text = "Connexion à la boutique…"
		_price.text = ""
		_status.text = ""
	else:
		_donate.disabled = true
		_donate.text = "Faire un don"
		_price.text = ""
		_status.text = Billing.last_error


func _on_donate() -> void:
	_status.text = ""
	_donate.disabled = true
	Billing.buy()


func _on_donated() -> void:
	_donate.disabled = false
	_status.text = ""
	_refresh()

	if is_instance_valid(_thanks):
		return

	_thanks = Modal.new()
	add_child(_thanks)
	_thanks.setup("Merci beaucoup !")
	_thanks.box.add_child(_paragraph("Votre geste finance les prochains décors, les enregistrements des mots et les mises à jour.", 28))
	var close := Ui.button("Fermer", 30)
	close.pressed.connect(func() -> void:
		if is_instance_valid(_thanks):
			_thanks.queue_free()
		_thanks = null
	)
	_thanks.box.add_child(close)


func _on_failed(message: String) -> void:
	if is_instance_valid(_donate):
		_donate.disabled = not Billing.is_ready()
	if is_instance_valid(_status):
		_status.text = message
