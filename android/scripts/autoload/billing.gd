extends Node
## Pourboire facultatif (« Soutenir le projet ») via Google Play Billing.
##
## Le produit est **consommable** : un parent peut donner plusieurs fois. Après un achat, on
## « consomme » le jeton, ce qui vaut acquittement (sans cela, Google rembourse au bout de 3 jours).
## L'application ne reçoit aucune donnée bancaire : Google Play gère le paiement et ne rend qu'un jeton.
##
## Les classes du plugin (BillingClient) sont cherchées par leur nom, jamais citées dans le code :
## le projet se lance sans erreur sur PC, où la facturation n'existe pas.

signal state_changed
signal donated
signal failed(message: String)

const PRODUCT_ID := "soutenir"

## Valeurs du plugin : ProductType.INAPP, BillingResponseCode.OK, PurchaseState.
const PRODUCT_TYPE_INAPP := 0
const OK := 0
const PURCHASED := 1
const PENDING := 2

enum State {IDLE, CONNECTING, READY, UNAVAILABLE}

var state: State = State.IDLE
## Prix formaté par Google (« 1,99 € »), vide tant que la boutique n'a pas répondu.
var price := ""
var last_error := ""

var _client: Node = null
var _connecting := false
var _buying := false
## Achats retrouvés au démarrage (déjà payés mais non consommés) : on les solde sans remercier.
var _silent_consumes := 0


## À appeler à l'ouverture de l'écran « Soutenir » (pas au lancement : inutile d'ouvrir la
## connexion pour une fonction que l'enfant ne verra jamais).
func start() -> void:
	if state == State.CONNECTING or state == State.READY:
		return

	if _client != null and not is_instance_valid(_client):
		_client = null

	_client = _make_client()

	if _client == null:
		_set_state(State.UNAVAILABLE, "La boutique Google Play n'est pas disponible sur cet appareil.")
		return

	add_child(_client)
	_client.connect("connected", _on_connected)
	_client.connect("connect_error", _on_connect_error)
	_client.connect("query_product_details_response", _on_product_details)
	_client.connect("query_purchases_response", _on_purchases)
	_client.connect("on_purchase_updated", _on_purchases)
	_client.connect("consume_purchase_response", _on_consumed)

	_connecting = true
	_set_state(State.CONNECTING, "")
	_client.start_connection()


func is_ready() -> bool:
	return state == State.READY


func is_connecting() -> bool:
	return state == State.CONNECTING


## Lance l'achat. Le résultat arrive par les signaux (donated / failed).
func buy() -> void:
	if state != State.READY or _buying or _client == null:
		return

	_buying = true
	var result: Variant = _client.purchase(PRODUCT_ID)

	if result is Dictionary and int((result as Dictionary).get("response_code", OK)) != OK:
		_buying = false
		failed.emit("Le paiement n'a pas pu démarrer. Réessayez plus tard.")


## Prix lisible dans un « product_details ». Les clés varient selon la version du plugin :
## on essaie les noms connus, puis le bloc « one_time_purchase_offer_details ».
static func price_from(details: Dictionary) -> String:
	for key in ["price", "formatted_price", "price_string"]:
		var value: Variant = details.get(key)
		if value != null and str(value) != "":
			return str(value)

	var offer: Variant = details.get("one_time_purchase_offer_details")
	if offer is Dictionary:
		var formatted: Variant = (offer as Dictionary).get("formatted_price")
		if formatted != null and str(formatted) != "":
			return str(formatted)

	return ""


func _on_connected() -> void:
	_connecting = false
	_client.query_product_details(PackedStringArray([PRODUCT_ID]), PRODUCT_TYPE_INAPP)
	# Au cas où un achat aurait été payé sans être consommé (appli fermée trop tôt).
	_client.query_purchases(PRODUCT_TYPE_INAPP)


func _on_connect_error(code: int, message: String) -> void:
	_connecting = false
	_set_state(State.UNAVAILABLE, "La boutique Google Play ne répond pas.")
	print("Soutenir : connexion impossible (code ", code, " — ", message, ")")


func _on_product_details(response: Dictionary) -> void:
	if int(response.get("response_code", -1)) != OK:
		_set_state(State.UNAVAILABLE, "Ce pourboire n'est pas disponible pour le moment.")
		print("Soutenir : produit indisponible (", response.get("debug_message", ""), ")")
		return

	var details := {}

	for item in response.get("product_details", []):
		if item is Dictionary and str((item as Dictionary).get("product_id", "")) == PRODUCT_ID:
			details = item

	price = price_from(details)
	_set_state(State.READY, "")


## Signal commun à « on_purchase_updated » et « query_purchases_response » : ils portent tous
## deux une liste de « purchases ». Un achat lancé par l'écran se termine par un remerciement ;
## un achat retrouvé au démarrage (payé, jamais consommé) est simplement soldé.
func _on_purchases(response: Dictionary) -> void:
	var from_restore := not _buying
	_buying = false

	if int(response.get("response_code", -1)) != OK:
		if not from_restore:
			failed.emit("Le paiement n'a pas abouti. Réessayez plus tard.")
		return

	for purchase in response.get("purchases", []):
		if not (purchase is Dictionary):
			continue

		var item: Dictionary = purchase

		if not _concerns_tip(item):
			continue

		if int(item.get("purchase_state", PURCHASED)) != PURCHASED:
			continue

		var token := str(item.get("purchase_token", ""))

		if token.is_empty():
			continue

		if from_restore:
			_silent_consumes += 1

		_client.consume_purchase(token)


## L'achat porte-t-il sur le pourboire ? (« product_ids » arrive en PackedStringArray ou en Array.)
func _concerns_tip(purchase: Dictionary) -> bool:
	var ids: Variant = purchase.get("product_ids", [])

	if ids is PackedStringArray:
		return (ids as PackedStringArray).has(PRODUCT_ID)

	if ids is Array:
		return (ids as Array).has(PRODUCT_ID)

	return false


func _on_consumed(response: Dictionary) -> void:
	if _silent_consumes > 0:
		_silent_consumes -= 1
		return

	if int(response.get("response_code", -1)) == OK:
		donated.emit()
	else:
		failed.emit("Le don n'a pas pu être validé. Réessayez plus tard.")


func _set_state(new_state: State, message: String) -> void:
	state = new_state
	last_error = message

	if not message.is_empty():
		print("Soutenir : ", message)

	state_changed.emit()


## Retrouve la classe « BillingClient » du plugin par son nom (comme pour AdMob).
func _make_client() -> Node:
	for entry in ProjectSettings.get_global_class_list():
		if entry.get("class", "") == "BillingClient":
			var script: Script = load(entry.get("path", "")) as Script
			if script != null and script.can_instantiate():
				return script.new()

	return null
