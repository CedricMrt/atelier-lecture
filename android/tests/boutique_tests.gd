extends RefCounted
## Tests de la boutique, des personnages (gratuits et pirates), des prix et des profils.
## Sans interface et sans jamais écrire de sauvegarde : seules les fonctions qui n'écrivent rien sont appelées
## (voir _test_profiles). Appelés par tests/run_tests.gd : BoutiqueTests.run(self)

const Avatars = preload("res://scripts/data/avatars.gd")
const Weapons = preload("res://scripts/data/weapons.gd")
const Shop = preload("res://scripts/logic/shop.gd")
const Outfit = preload("res://scripts/logic/avatar_outfit.gd")
const ProfilesScript = preload("res://scripts/autoload/profiles.gd")

const SLOTS := ["head", "back", "hand_r", "hand_l"]


## `t` : le lanceur de tests, qui fournit check(condition, libellé).
static func run(t) -> void:
	_test_avatars(t)
	_test_prices(t)
	_test_outfit(t)
	_test_equipping(t)
	_test_catalogue(t)
	_test_weapons(t)
	_test_profiles(t)


static func _test_avatars(t) -> void:
	var ids := {}
	var unique := true
	var valid := true

	for avatar in Avatars.LIST:
		unique = unique and not ids.has(avatar["id"])
		ids[avatar["id"]] = true
		valid = valid and not avatar.has("price") and avatar["rig"] == "medium"
		valid = valid and FileAccess.file_exists(String(avatar["model"]))

	for avatar in Avatars.PAID:
		unique = unique and not ids.has(avatar["id"])
		ids[avatar["id"]] = true
		valid = valid and int(avatar["price"]) > 0 and avatar["rig"] == "pirate"
		valid = valid and FileAccess.file_exists(String(avatar["model"]))

	t.check(unique, "avatars : tous les identifiants sont différents (gratuits et pirates)")
	t.check(valid, "avatars : gratuits en rig medium sans prix, pirates en rig pirate avec un prix, fichiers présents")
	t.check(Avatars.PAID.size() == 4, "avatars : 4 pirates à acheter")
	t.check(Avatars.is_paid("anne") and Avatars.is_paid("henry") and Avatars.is_paid("mako") and Avatars.is_paid("barbarossa"), "avatars : Anne, Henry, Mako et Barbarossa sont payants")
	t.check(not Avatars.is_paid("mage") and not Avatars.is_paid("inconnu"), "avatars : un KayKit ou un inconnu n'est pas payant")
	t.check(Avatars.get_avatar("henry")["id"] == "henry", "avatars : un pirate est retrouvé par son identifiant")
	t.check(Avatars.get_avatar("inconnu")["id"] == Avatars.LIST[0]["id"], "avatars : un identifiant inconnu donne le premier personnage gratuit")
	t.check(Avatars.owned_id("anne") == "avatar:anne", "avatars : Anne achetée est notée « avatar:anne »")


## Si PRICE_FACTOR change dans shop.gd, mettre à jour les valeurs attendues ci-dessous (ici : x 3).
static func _test_prices(t) -> void:
	var expected := {100: 300, 150: 450, 200: 600, 250: 750, 300: 900, 350: 1050, 400: 1200, 600: 1800, 800: 2400}
	var all_ok := true

	for base in expected:
		all_ok = all_ok and Shop.price_of(int(base)) == expected[base]

	t.check(all_ok, "prix : prix de base x 3, arrondis à 50 étoiles")
	t.check(Shop.price_of(0) == 0, "prix : 0 reste 0")
	t.check(Shop.price_of(25) == 100 and Shop.price_of(75) == 250 and Shop.price_of(125) == 400, "prix : les demi-valeurs (75, 225, 375) sont arrondies vers le haut")

	var pirates_ok := true
	var by_avatar := {}

	for item in Shop.avatar_items():
		var base_price := int(Avatars.get_avatar(String(item["avatar_id"]))["price"])
		pirates_ok = pirates_ok and item["price"] == Shop.price_of(base_price)
		pirates_ok = pirates_ok and item["slot"] == "avatar"
		pirates_ok = pirates_ok and String(item["id"]) == Avatars.owned_id(String(item["avatar_id"]))
		by_avatar[item["avatar_id"]] = item["price"]

	t.check(pirates_ok, "prix : chaque pirate vendu a son prix de base x 3, son emplacement « avatar » et son identifiant « avatar:… »")
	t.check(by_avatar.get("anne", 1800) == 1800 and by_avatar.get("barbarossa", 2400) == 2400, "prix : Anne 1800 étoiles, Barbarossa 2400")


static func _test_outfit(t) -> void:
	t.check(Outfit.is_accessory("Knight_Cape") and Outfit.is_accessory("Barbarian_BearHat") and Outfit.is_accessory("Skeleton_Mage_Hat"), "accessoires : cape, bonnet et chapeau KayKit reconnus")
	t.check(not Outfit.is_accessory("Knight_Body") and not Outfit.is_accessory("Mage_Head"), "accessoires : le corps et la tête ne sont pas des accessoires")
	t.check(not Outfit.is_accessory("Characters_Anne_Cube_305") and not Outfit.is_accessory("Characters_Captain_Barbarossa_Hat"), "accessoires : les pièces des pirates (« Characters_… ») ne sont jamais masquées")

	Outfit.set_worn(["Knight_Cape", "weapon_dagger"])
	t.check(not Outfit.is_hidden("Knight_Cape"), "accessoires : la cape équipée reste visible")
	t.check(Outfit.is_hidden("Knight_Helmet"), "accessoires : le casque non équipé est masqué")
	t.check(Outfit.weapon_ids == ["weapon_dagger"], "accessoires : la dague équipée est notée comme objet tenu en main")
	t.check(not Outfit.is_hidden("Characters_Anne_Cube_305"), "accessoires : Anne n'est jamais masquée")

	Outfit.set_worn([])
	t.check(Outfit.is_hidden("Knight_Cape") and Outfit.weapon_ids.is_empty(), "accessoires : sans rien équipé, tout est masqué")


static func _test_equipping(t) -> void:
	var anne := {"id": "avatar:anne", "avatar_id": "anne", "slot": "avatar", "nodes": ["avatar:anne"], "price": 1500}
	var profile := {"avatar_id": "mage", "base_avatar_id": "mage", "owned": ["avatar:anne"], "equipped": []}

	t.check(Shop.is_owned(profile, anne), "équiper : Anne achetée est possédée")
	t.check(not Shop.is_equipped(profile, anne), "équiper : Anne achetée mais pas équipée tant que l'avatar est le Mage")
	t.check(not Shop.is_owned({"owned": []}, anne), "équiper : sans achat, Anne n'est pas possédée")

	profile["avatar_id"] = "anne"
	t.check(Shop.is_equipped(profile, anne), "équiper : Anne est équipée quand c'est l'avatar du profil")

	var hat := {"id": "Mage_Hat", "slot": "head", "nodes": ["Mage_Hat"]}
	var mask := {"id": "Mage_Mask", "slot": "head", "nodes": ["Mage_Mask"]}
	var cape := {"id": "Mage_Cape", "slot": "back", "nodes": ["Mage_Cape"]}
	var helmet := {"id": "Knight_Helmet", "slot": "head", "nodes": ["Knight_Helmet", "Knight_HelmetVisor"]}
	var items := [hat, mask, cape, helmet]

	var bare := {"equipped": []}
	t.check(Shop.after_toggle(bare, items, hat) == ["Mage_Hat"], "pièces : un chapeau acheté est mis")

	var wearing := {"equipped": ["Mage_Hat"]}
	t.check(Shop.after_toggle(wearing, items, hat) == [], "pièces : toucher un chapeau porté l'enlève")
	t.check(Shop.after_toggle(wearing, items, mask) == ["Mage_Mask"], "pièces : un masque remplace le chapeau (même emplacement)")

	var both := {"equipped": ["Mage_Hat", "Mage_Cape"]}
	t.check(Shop.after_toggle(both, items, mask) == ["Mage_Cape", "Mage_Mask"], "pièces : changer de coiffe garde la cape")
	t.check(Shop.after_toggle(bare, items, helmet) == ["Knight_Helmet", "Knight_HelmetVisor"], "pièces : le casque est mis avec sa visière")


static func _test_catalogue(t) -> void:
	var knight_path := String(Avatars.get_avatar("knight")["model"])

	if not ResourceLoader.exists(knight_path):
		print("ignoré : catalogue du Chevalier (modèle non importé : ouvrir le projet dans Godot une fois)")
		return

	var items: Array = Shop.items_for("knight")
	var ids := {}
	var unique := true
	var valid := true
	var has_head := false
	var has_weapon := false

	for item in items:
		unique = unique and not ids.has(item["id"])
		ids[item["id"]] = true
		valid = valid and SLOTS.has(item["slot"]) and int(item["price"]) > 0 and int(item["price"]) % 50 == 0
		has_head = has_head or item["slot"] == "head"
		has_weapon = has_weapon or String(item["id"]).begins_with(Weapons.ID_PREFIX)

	t.check(not items.is_empty() and unique, "catalogue : le Chevalier a des objets, tous avec un identifiant différent")
	t.check(valid, "catalogue : emplacements valides, prix positifs multiples de 50")
	t.check(has_head and has_weapon, "catalogue : le Chevalier a au moins une pièce de tête et une arme")

	var no_avatar_item := true

	for item in items:
		no_avatar_item = no_avatar_item and item["slot"] != "avatar"

	t.check(no_avatar_item, "catalogue : les pirates n'apparaissent pas dans les pièces du personnage")

	var anne_path := String(Avatars.get_avatar("anne")["model"])

	if ResourceLoader.exists(anne_path):
		t.check(Shop.items_for("anne").is_empty(), "catalogue : un pirate n'a ni pièce ni arme à acheter en plus")
	else:
		print("ignoré : catalogue d'Anne (modèle non importé)")


static func _test_weapons(t) -> void:
	var avatar_ids := {}

	for avatar in Avatars.LIST:
		avatar_ids[avatar["id"]] = true

	var ids := {}
	var unique := true
	var valid := true
	var safe := true
	var forbidden := ["pistol", "rifle", "shotgun", "bomb", "gun"]

	for weapon in Weapons.LIST:
		unique = unique and not ids.has(weapon["id"])
		ids[weapon["id"]] = true
		valid = valid and ["r", "l"].has(weapon["hand"]) and int(weapon["price"]) > 0
		valid = valid and Shop.price_of(int(weapon["price"])) % 50 == 0
		valid = valid and FileAccess.file_exists(String(weapon["scene"]))

		for avatar_id in weapon["avatars"]:
			valid = valid and avatar_ids.has(avatar_id)

		for word in forbidden:
			safe = safe and not String(weapon["id"]).contains(word)

	t.check(unique, "armes : tous les identifiants sont différents")
	t.check(valid, "armes : main r ou l, prix positif, fichier présent, personnages gratuits existants")
	t.check(safe, "armes : aucune arme à feu ni bombe (public de 5 à 8 ans)")
	t.check(Weapons.is_weapon_id("weapon_dagger") and not Weapons.is_weapon_id("Knight_Cape") and not Weapons.is_weapon_id("avatar:anne"), "armes : seuls les identifiants « weapon_… » sont des armes")
	t.check(Weapons.get_weapon("weapon_dagger")["id"] == "dagger" and Weapons.get_weapon("weapon_inconnue").is_empty(), "armes : une arme est retrouvée par son identifiant, une inconnue donne un vide")


## N'appelle que ce qui n'écrit pas de sauvegarde : _sanitize, get_worn, et les refus de set_avatar,
## buy_item et mark_shop_seen (qui s'arrêtent avant d'écrire).
static func _test_profiles(t) -> void:
	var profiles = ProfilesScript.new()

	var old: Dictionary = profiles._sanitize({"id": "1", "name": "Léa", "avatar_id": "knight"})
	t.check(old["base_avatar_id"] == "knight", "profils : un ancien profil garde son personnage comme personnage d'origine")
	t.check(old["shop_seen"] == false, "profils : un ancien profil n'a pas encore vu la boutique")
	t.check(not old.has("shop-seen"), "profils : la clé s'appelle shop_seen (tiret bas), jamais shop-seen")

	var seen: Dictionary = profiles._sanitize({"id": "2", "name": "Tom", "avatar_id": "mage", "shop_seen": true})
	t.check(seen["shop_seen"] == true, "profils : shop_seen enregistré est bien relu (le badge Nouveau ne revient pas)")

	var unowned: Dictionary = profiles._sanitize({"id": "3", "name": "Zoé", "avatar_id": "anne", "base_avatar_id": "rogue", "owned": []})
	t.check(unowned["avatar_id"] == "rogue", "profils : un pirate non acheté est remplacé par le personnage d'origine")

	var owned: Dictionary = profiles._sanitize({"id": "4", "name": "Max", "avatar_id": "anne", "base_avatar_id": "rogue", "owned": ["avatar:anne"]})
	t.check(owned["avatar_id"] == "anne" and owned["base_avatar_id"] == "rogue", "profils : un pirate acheté reste équipé, le personnage d'origine est gardé")

	var paid_base: Dictionary = profiles._sanitize({"id": "5", "name": "Ali", "avatar_id": "mage", "base_avatar_id": "anne"})
	t.check(not Avatars.is_paid(String(paid_base["base_avatar_id"])), "profils : le personnage d'origine n'est jamais un pirate")

	var long_name: Dictionary = profiles._sanitize({"id": "6", "name": "Un prénom beaucoup trop long", "avatar_id": "mage", "stars": 12.0})
	t.check(String(long_name["name"]).length() == ProfilesScript.MAX_NAME_LENGTH, "profils : le prénom est coupé à la longueur maximale")
	t.check(typeof(long_name["stars"]) == TYPE_INT and long_name["stars"] == 12, "profils : les étoiles relues du JSON sont des entiers")

	profiles.profiles = [
		{"id": "a", "avatar_id": "anne", "equipped": ["Knight_Cape"], "owned": ["avatar:anne"], "stars": 10},
		{"id": "b", "avatar_id": "knight", "equipped": ["Knight_Cape"], "owned": ["Knight_Cape"], "stars": 10},
		{"id": "c", "avatar_id": "mage", "equipped": [], "owned": [], "stars": 10, "shop_seen": true},
	]

	t.check(profiles.get_worn("a").is_empty(), "profils : un pirate équipé ne porte aucun accessoire")
	t.check(profiles.get_worn("b") == ["Knight_Cape"], "profils : un personnage KayKit porte ses accessoires équipés")
	t.check(profiles.get_worn("inconnu").is_empty(), "profils : un profil inconnu ne porte rien")

	t.check(not profiles.set_avatar("c", "anne") and profiles.get_profile("c")["avatar_id"] == "mage", "profils : on ne peut pas équiper un pirate non acheté")
	t.check(not profiles.set_avatar("inconnu", "mage"), "profils : changer l'avatar d'un profil inconnu est refusé")
	t.check(not profiles.buy_item("c", "avatar:anne", 1500) and profiles.get_profile("c")["stars"] == 10, "profils : achat refusé sans assez d'étoiles, étoiles inchangées")
	t.check(not profiles.buy_item("a", "avatar:anne", 0), "profils : un pirate déjà acheté ne se rachète pas")
	t.check(not profiles.buy_item("inconnu", "x", 0), "profils : achat d'un profil inconnu refusé")

	profiles.mark_shop_seen("c")
	profiles.mark_shop_seen("inconnu")
	t.check(profiles.get_profile("c")["shop_seen"] == true, "profils : mark_shop_seen sur un joueur qui a déjà vu la boutique ne change rien")

	profiles.free()
