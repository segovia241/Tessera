class_name PSTags
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var Tags: Dictionary = {
	"physical": {"name": "Physical", "moveFilter": JSFunction.new(PSTags._physical_moveFilter_1, false)},
	"special": {"name": "Special", "moveFilter": JSFunction.new(PSTags._special_moveFilter_2, false)},
	"status": {"name": "Status", "moveFilter": JSFunction.new(PSTags._status_moveFilter_3, false)},
	"mega": {"name": "Mega", "speciesFilter": JSFunction.new(PSTags._mega_speciesFilter_4, false)},
	"gigantamax": {"name": "Gigantamax", "speciesFilter": JSFunction.new(PSTags._gigantamax_speciesFilter_5, false)},
	"mythical": {"name": "Mythical", "speciesFilter": JSFunction.new(PSTags._mythical_speciesFilter_6, false)},
	"sublegendary": {"name": "Sub-Legendary", "speciesFilter": JSFunction.new(PSTags._sublegendary_speciesFilter_7, false)},
	"restrictedlegendary": {"name": "Restricted Legendary", "speciesFilter": JSFunction.new(PSTags._restrictedlegendary_speciesFilter_8, false)},
	"ultrabeast": {"name": "Ultra Beast", "speciesFilter": JSFunction.new(PSTags._ultrabeast_speciesFilter_9, false)},
	"paradox": {"name": "Paradox", "speciesFilter": JSFunction.new(PSTags._paradox_speciesFilter_10, false)},
	"pokestar": {"name": "Pokestar", "speciesFilter": JSFunction.new(PSTags._pokestar_speciesFilter_11, false)},
	"zmove": {"name": "Z-Move", "moveFilter": JSFunction.new(PSTags._zmove_moveFilter_12, false)},
	"maxmove": {"name": "Max Move", "moveFilter": JSFunction.new(PSTags._maxmove_moveFilter_13, false)},
	"contact": {"name": "Contact", "moveFilter": JSFunction.new(PSTags._contact_moveFilter_14, false)},
	"sound": {"name": "Sound", "moveFilter": JSFunction.new(PSTags._sound_moveFilter_15, false)},
	"powder": {"name": "Powder", "moveFilter": JSFunction.new(PSTags._powder_moveFilter_16, false)},
	"fist": {"name": "Fist", "moveFilter": JSFunction.new(PSTags._fist_moveFilter_17, false)},
	"pulse": {"name": "Pulse", "moveFilter": JSFunction.new(PSTags._pulse_moveFilter_18, false)},
	"bite": {"name": "Bite", "moveFilter": JSFunction.new(PSTags._bite_moveFilter_19, false)},
	"bullet": {"name": "Bullet", "moveFilter": JSFunction.new(PSTags._bullet_moveFilter_20, false)},
	"dance": {"name": "Dance", "moveFilter": JSFunction.new(PSTags._dance_moveFilter_21, false)},
	"slicing": {"name": "Slicing", "moveFilter": JSFunction.new(PSTags._slicing_moveFilter_22, false)},
	"wind": {"name": "Wind", "moveFilter": JSFunction.new(PSTags._wind_moveFilter_23, false)},
	"twoturnmove": {"name": "Two-turn move", "moveFilter": JSFunction.new(PSTags._twoturnmove_moveFilter_24, false)},
	"recharge": {"name": "Recharge", "moveFilter": JSFunction.new(PSTags._recharge_moveFilter_25, false)},
	"suppressedbygravity": {"name": "Suppressed by Gravity", "moveFilter": JSFunction.new(PSTags._suppressedbygravity_moveFilter_26, false)},
	"boostedbysheerforce": {"name": "Boosted by Sheer Force", "moveFilter": JSFunction.new(PSTags._boostedbysheerforce_moveFilter_27, false)},
	"bypassprotect": {"name": "Bypasses Protect", "moveFilter": JSFunction.new(PSTags._bypassprotect_moveFilter_28, false)},
	"nonreflectable": {"name": "Nonreflectable", "moveFilter": JSFunction.new(PSTags._nonreflectable_moveFilter_29, false)},
	"nonmirror": {"name": "Nonmirror", "moveFilter": JSFunction.new(PSTags._nonmirror_moveFilter_30, false)},
	"nonsnatchable": {"name": "Nonsnatchable", "moveFilter": JSFunction.new(PSTags._nonsnatchable_moveFilter_31, false)},
	"bypasssubstitute": {"name": "Bypasses Substitutes", "moveFilter": JSFunction.new(PSTags._bypasssubstitute_moveFilter_32, false)},
	"gmaxmove": {"name": "G-Max Move", "moveFilter": JSFunction.new(PSTags._gmaxmove_moveFilter_33, false)},
	"uber": {"name": "Uber", "speciesFilter": JSFunction.new(PSTags._uber_speciesFilter_34, false)},
	"ou": {"name": "OU", "speciesFilter": JSFunction.new(PSTags._ou_speciesFilter_35, false)},
	"uubl": {"name": "UUBL", "speciesFilter": JSFunction.new(PSTags._uubl_speciesFilter_36, false)},
	"uu": {"name": "UU", "speciesFilter": JSFunction.new(PSTags._uu_speciesFilter_37, false)},
	"rubl": {"name": "RUBL", "speciesFilter": JSFunction.new(PSTags._rubl_speciesFilter_38, false)},
	"ru": {"name": "RU", "speciesFilter": JSFunction.new(PSTags._ru_speciesFilter_39, false)},
	"nubl": {"name": "NUBL", "speciesFilter": JSFunction.new(PSTags._nubl_speciesFilter_40, false)},
	"nu": {"name": "NU", "speciesFilter": JSFunction.new(PSTags._nu_speciesFilter_41, false)},
	"publ": {"name": "PUBL", "speciesFilter": JSFunction.new(PSTags._publ_speciesFilter_42, false)},
	"pu": {"name": "PU", "speciesFilter": JSFunction.new(PSTags._pu_speciesFilter_43, false)},
	"zubl": {"name": "ZUBL", "speciesFilter": JSFunction.new(PSTags._zubl_speciesFilter_44, false)},
	"zu": {"name": "ZU", "speciesFilter": JSFunction.new(PSTags._zu_speciesFilter_45, false)},
	"nfe": {"name": "NFE", "speciesFilter": JSFunction.new(PSTags._nfe_speciesFilter_46, false)},
	"lc": {"name": "LC", "speciesFilter": JSFunction.new(PSTags._lc_speciesFilter_47, false)},
	"captier": {"name": "CAP Tier", "speciesFilter": JSFunction.new(PSTags._captier_speciesFilter_48, false)},
	"caplc": {"name": "CAP LC", "speciesFilter": JSFunction.new(PSTags._caplc_speciesFilter_49, false)},
	"capnfe": {"name": "CAP NFE", "speciesFilter": JSFunction.new(PSTags._capnfe_speciesFilter_50, false)},
	"ag": {"name": "AG", "speciesFilter": JSFunction.new(PSTags._ag_speciesFilter_51, false)},
	"duber": {"name": "DUber", "speciesFilter": JSFunction.new(PSTags._duber_speciesFilter_52, false)},
	"dou": {"name": "DOU", "speciesFilter": JSFunction.new(PSTags._dou_speciesFilter_53, false)},
	"dbl": {"name": "DBL", "speciesFilter": JSFunction.new(PSTags._dbl_speciesFilter_54, false)},
	"duu": {"name": "DUU", "speciesFilter": JSFunction.new(PSTags._duu_speciesFilter_55, false)},
	"dnu": {"name": "DNU", "speciesFilter": JSFunction.new(PSTags._dnu_speciesFilter_56, false)},
	"ndag": {"name": "ND AG", "speciesFilter": JSFunction.new(PSTags._ndag_speciesFilter_57, false)},
	"nduber": {"name": "ND Uber", "speciesFilter": JSFunction.new(PSTags._nduber_speciesFilter_58, false)},
	"ndou": {"name": "ND OU", "speciesFilter": JSFunction.new(PSTags._ndou_speciesFilter_59, false)},
	"nduubl": {"name": "ND UUBL", "speciesFilter": JSFunction.new(PSTags._nduubl_speciesFilter_60, false)},
	"nduu": {"name": "ND UU", "speciesFilter": JSFunction.new(PSTags._nduu_speciesFilter_61, false)},
	"ndrubl": {"name": "ND RUBL", "speciesFilter": JSFunction.new(PSTags._ndrubl_speciesFilter_62, false)},
	"ndru": {"name": "ND RU", "speciesFilter": JSFunction.new(PSTags._ndru_speciesFilter_63, false)},
	"ndnfe": {"name": "ND NFE", "speciesFilter": JSFunction.new(PSTags._ndnfe_speciesFilter_64, false)},
	"ndlc": {"name": "ND LC", "speciesFilter": JSFunction.new(PSTags._ndlc_speciesFilter_65, false)},
	"past": {"name": "Past", "genericFilter": JSFunction.new(PSTags._past_genericFilter_66, false)},
	"truepast": {"name": "True Past", "genericFilter": JSFunction.new(PSTags._truepast_genericFilter_67, false)},
	"pastunobtainable": {"name": "Past Unobtainable", "genericFilter": JSFunction.new(PSTags._pastunobtainable_genericFilter_68, false)},
	"future": {"name": "Future", "genericFilter": JSFunction.new(PSTags._future_genericFilter_69, false)},
	"lgpe": {"name": "LGPE", "genericFilter": JSFunction.new(PSTags._lgpe_genericFilter_70, false)},
	"legends": {"name": "Legends", "genericFilter": JSFunction.new(PSTags._legends_genericFilter_71, false)},
	"unobtainable": {"name": "Unobtainable", "genericFilter": JSFunction.new(PSTags._unobtainable_genericFilter_72, false)},
	"cap": {"name": "CAP", "genericFilter": JSFunction.new(PSTags._cap_genericFilter_73, false)},
	"custom": {"name": "Custom", "genericFilter": JSFunction.new(PSTags._custom_genericFilter_74, false)},
	"nonexistent": {"name": "Nonexistent", "genericFilter": JSFunction.new(PSTags._nonexistent_genericFilter_75, false)},
	"introducedgen": {"name": "Introduced Gen", "genericNumCol": JSFunction.new(PSTags._introducedgen_genericNumCol_76, false)},
	"height": {"name": "Height", "speciesNumCol": JSFunction.new(PSTags._height_speciesNumCol_77, false)},
	"weight": {"name": "Weight", "speciesNumCol": JSFunction.new(PSTags._weight_speciesNumCol_78, false)},
	"hp": {"name": "HP", "speciesNumCol": JSFunction.new(PSTags._hp_speciesNumCol_79, false)},
	"atk": {"name": "Atk", "speciesNumCol": JSFunction.new(PSTags._atk_speciesNumCol_80, false)},
	"def": {"name": "Def", "speciesNumCol": JSFunction.new(PSTags._def_speciesNumCol_81, false)},
	"spa": {"name": "SpA", "speciesNumCol": JSFunction.new(PSTags._spa_speciesNumCol_82, false)},
	"spd": {"name": "SpD", "speciesNumCol": JSFunction.new(PSTags._spd_speciesNumCol_83, false)},
	"spe": {"name": "Spe", "speciesNumCol": JSFunction.new(PSTags._spe_speciesNumCol_84, false)},
	"bst": {"name": "BST", "speciesNumCol": JSFunction.new(PSTags._bst_speciesNumCol_85, false)},
	"basepower": {"name": "Base Power", "moveNumCol": JSFunction.new(PSTags._basepower_moveNumCol_86, false)},
	"priority": {"name": "Priority", "moveNumCol": JSFunction.new(PSTags._priority_moveNumCol_87, false)},
	"accuracy": {"name": "Accuracy", "moveNumCol": JSFunction.new(PSTags._accuracy_moveNumCol_88, false)},
	"maxpp": {"name": "Max PP", "moveNumCol": JSFunction.new(PSTags._maxpp_moveNumCol_89, false)},
}

static func _physical_moveFilter_1(move: Variant = null) -> Variant:
	return (JS.getp(move, "category") == "Physical")

static func _special_moveFilter_2(move: Variant = null) -> Variant:
	return (JS.getp(move, "category") == "Special")

static func _status_moveFilter_3(move: Variant = null) -> Variant:
	return (JS.getp(move, "category") == "Status")

static func _mega_speciesFilter_4(species: Variant = null) -> Variant:
	return (not not (JS.getp(species, "isMega")))

static func _gigantamax_speciesFilter_5(species: Variant = null) -> Variant:
	return (not not (JS.getp(species, "placeholderFor")))

static func _mythical_speciesFilter_6(species: Variant = null) -> Variant:
	return JS.includes(JS.getp(species, "tags"), "Mythical")

static func _sublegendary_speciesFilter_7(species: Variant = null) -> Variant:
	return JS.includes(JS.getp(species, "tags"), "Sub-Legendary")

static func _restrictedlegendary_speciesFilter_8(species: Variant = null) -> Variant:
	return JS.includes(JS.getp(species, "tags"), "Restricted Legendary")

static func _ultrabeast_speciesFilter_9(species: Variant = null) -> Variant:
	return JS.includes(JS.getp(species, "tags"), "Ultra Beast")

static func _paradox_speciesFilter_10(species: Variant = null) -> Variant:
	return JS.includes(JS.getp(species, "tags"), "Paradox")

static func _pokestar_speciesFilter_11(species: Variant = null) -> Variant:
	return JS.includes(JS.getp(species, "tags"), "Pokestar")

static func _zmove_moveFilter_12(move: Variant = null) -> Variant:
	return (not not (JS.getp(move, "isZ")))

static func _maxmove_moveFilter_13(move: Variant = null) -> Variant:
	return (not not (JS.getp(move, "isMax")))

static func _contact_moveFilter_14(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "contact")

static func _sound_moveFilter_15(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "sound")

static func _powder_moveFilter_16(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "powder")

static func _fist_moveFilter_17(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "punch")

static func _pulse_moveFilter_18(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "pulse")

static func _bite_moveFilter_19(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "bite")

static func _bullet_moveFilter_20(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "bullet")

static func _dance_moveFilter_21(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "dance")

static func _slicing_moveFilter_22(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "slicing")

static func _wind_moveFilter_23(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "wind")

static func _twoturnmove_moveFilter_24(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "charge")

static func _recharge_moveFilter_25(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "recharge")

static func _suppressedbygravity_moveFilter_26(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "gravity")

static func _boostedbysheerforce_moveFilter_27(move: Variant = null) -> Variant:
	return (not not (((((JS.truthy(JS.getp(move, "secondary"))) or (JS.truthy(JS.getp(move, "secondaries"))))) or (JS.getp(move, "hasSheerForceBoost")))))

static func _bypassprotect_moveFilter_28(move: Variant = null) -> Variant:
	return (((not (JS.getp(move, "target") == "self"))) and (not (JS.has_key(JS.getp(move, "flags"), "protect"))))

static func _nonreflectable_moveFilter_29(move: Variant = null) -> Variant:
	return (((((not (JS.getp(move, "target") == "self"))) and ((JS.getp(move, "category") == "Status")))) and (not (JS.has_key(JS.getp(move, "flags"), "reflectable"))))

static func _nonmirror_moveFilter_30(move: Variant = null) -> Variant:
	return (((not (JS.getp(move, "target") == "self"))) and (not (JS.has_key(JS.getp(move, "flags"), "mirror"))))

static func _nonsnatchable_moveFilter_31(move: Variant = null) -> Variant:
	return ((JS.includes(["allyTeam", "self", "adjacentAllyOrSelf"], JS.getp(move, "target"))) and (not (JS.has_key(JS.getp(move, "flags"), "snatch"))))

static func _bypasssubstitute_moveFilter_32(move: Variant = null) -> Variant:
	return JS.has_key(JS.getp(move, "flags"), "bypasssub")

static func _gmaxmove_moveFilter_33(move: Variant = null) -> Variant:
	return (JS.type_of(JS.getp(move, "isMax")) == "string")

static func _uber_speciesFilter_34(species: Variant = null) -> Variant:
	return (((((JS.getp(species, "tier") == "Uber")) or ((JS.getp(species, "tier") == "AG")))) or ((JS.getp(species, "tier") == "(AG)")))

static func _ou_speciesFilter_35(species: Variant = null) -> Variant:
	return (((JS.getp(species, "tier") == "OU")) or ((JS.getp(species, "tier") == "(OU)")))

static func _uubl_speciesFilter_36(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "UUBL")

static func _uu_speciesFilter_37(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "UU")

static func _rubl_speciesFilter_38(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "RUBL")

static func _ru_speciesFilter_39(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "RU")

static func _nubl_speciesFilter_40(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "NUBL")

static func _nu_speciesFilter_41(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "NU")

static func _publ_speciesFilter_42(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "PUBL")

static func _pu_speciesFilter_43(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "PU")

static func _zubl_speciesFilter_44(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "ZUBL")

static func _zu_speciesFilter_45(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "ZU")

static func _nfe_speciesFilter_46(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "NFE")

static func _lc_speciesFilter_47(species: Variant = null) -> Variant:
	return (JS.getp(species, "doublesTier") == "LC")

static func _captier_speciesFilter_48(species: Variant = null) -> Variant:
	return JS.seq(JS.getp(species, "isNonstandard"), "CAP")

static func _caplc_speciesFilter_49(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "CAP LC")

static func _capnfe_speciesFilter_50(species: Variant = null) -> Variant:
	return (JS.getp(species, "tier") == "CAP NFE")

static func _ag_speciesFilter_51(species: Variant = null) -> Variant:
	return (((JS.getp(species, "tier") == "AG")) or ((JS.getp(species, "tier") == "(AG)")))

static func _duber_speciesFilter_52(species: Variant = null) -> Variant:
	return (((JS.getp(species, "doublesTier") == "DUber")) or ((JS.getp(species, "doublesTier") == "(DUber)")))

static func _dou_speciesFilter_53(species: Variant = null) -> Variant:
	return (((JS.getp(species, "doublesTier") == "DOU")) or ((JS.getp(species, "doublesTier") == "(DOU)")))

static func _dbl_speciesFilter_54(species: Variant = null) -> Variant:
	return (JS.getp(species, "doublesTier") == "DBL")

static func _duu_speciesFilter_55(species: Variant = null) -> Variant:
	return (JS.getp(species, "doublesTier") == "DUU")

static func _dnu_speciesFilter_56(species: Variant = null) -> Variant:
	return (JS.getp(species, "doublesTier") == "(DUU)")

static func _ndag_speciesFilter_57(species: Variant = null) -> Variant:
	return (((JS.getp(species, "natDexTier") == "AG")) or ((JS.getp(species, "natDexTier") == "(AG)")))

static func _nduber_speciesFilter_58(species: Variant = null) -> Variant:
	return (JS.getp(species, "natDexTier") == "Uber")

static func _ndou_speciesFilter_59(species: Variant = null) -> Variant:
	return (((JS.getp(species, "natDexTier") == "OU")) or ((JS.getp(species, "natDexTier") == "(OU)")))

static func _nduubl_speciesFilter_60(species: Variant = null) -> Variant:
	return (JS.getp(species, "natDexTier") == "UUBL")

static func _nduu_speciesFilter_61(species: Variant = null) -> Variant:
	return (JS.getp(species, "natDexTier") == "UU")

static func _ndrubl_speciesFilter_62(species: Variant = null) -> Variant:
	return (JS.getp(species, "natDexTier") == "RUBL")

static func _ndru_speciesFilter_63(species: Variant = null) -> Variant:
	return (JS.getp(species, "natDexTier") == "RU")

static func _ndnfe_speciesFilter_64(species: Variant = null) -> Variant:
	return (JS.getp(species, "natDexTier") == "NFE")

static func _ndlc_speciesFilter_65(species: Variant = null) -> Variant:
	return (JS.getp(species, "natDexTier") == "LC")

static func _past_genericFilter_66(thing: Variant = null) -> Variant:
	return JS.seq(JS.getp(thing, "isNonstandard"), "Past")

static func _truepast_genericFilter_67(thing: Variant = null) -> Variant:
	return (not not ((null if JS.nullish(JS.getp(thing, "tags")) else JS.call_method(JS.getp(thing, "tags"), "includes", ["True Past"]))))

static func _pastunobtainable_genericFilter_68(thing: Variant = null) -> Variant:
	return (not not ((null if JS.nullish(JS.getp(thing, "tags")) else JS.call_method(JS.getp(thing, "tags"), "includes", ["Past Unobtainable"]))))

static func _future_genericFilter_69(thing: Variant = null) -> Variant:
	return JS.seq(JS.getp(thing, "isNonstandard"), "Future")

static func _lgpe_genericFilter_70(thing: Variant = null) -> Variant:
	return JS.seq(JS.getp(thing, "isNonstandard"), "LGPE")

static func _legends_genericFilter_71(thing: Variant = null) -> Variant:
	return JS.seq(JS.getp(thing, "isNonstandard"), "Legends")

static func _unobtainable_genericFilter_72(thing: Variant = null) -> Variant:
	return JS.seq(JS.getp(thing, "isNonstandard"), "Unobtainable")

static func _cap_genericFilter_73(thing: Variant = null) -> Variant:
	return JS.seq(JS.getp(thing, "isNonstandard"), "CAP")

static func _custom_genericFilter_74(thing: Variant = null) -> Variant:
	return JS.seq(JS.getp(thing, "isNonstandard"), "Custom")

static func _nonexistent_genericFilter_75(thing: Variant = null) -> Variant:
	return ((not (not (JS.getp(thing, "isNonstandard")))) and ((not (JS.getp(thing, "isNonstandard") == "Unobtainable"))))

static func _introducedgen_genericNumCol_76(thing: Variant = null) -> Variant:
	return JS.getp(thing, "gen")

static func _height_speciesNumCol_77(species: Variant = null) -> Variant:
	return JS.getp(species, "heightm")

static func _weight_speciesNumCol_78(species: Variant = null) -> Variant:
	return JS.getp(species, "weightkg")

static func _hp_speciesNumCol_79(species: Variant = null) -> Variant:
	return JS.getp(JS.getp(species, "baseStats"), "hp")

static func _atk_speciesNumCol_80(species: Variant = null) -> Variant:
	return JS.getp(JS.getp(species, "baseStats"), "atk")

static func _def_speciesNumCol_81(species: Variant = null) -> Variant:
	return JS.getp(JS.getp(species, "baseStats"), "def")

static func _spa_speciesNumCol_82(species: Variant = null) -> Variant:
	return JS.getp(JS.getp(species, "baseStats"), "spa")

static func _spd_speciesNumCol_83(species: Variant = null) -> Variant:
	return JS.getp(JS.getp(species, "baseStats"), "spd")

static func _spe_speciesNumCol_84(species: Variant = null) -> Variant:
	return JS.getp(JS.getp(species, "baseStats"), "spe")

static func _bst_speciesNumCol_85(species: Variant = null) -> Variant:
	return JS.getp(species, "bst")

static func _basepower_moveNumCol_86(move: Variant = null) -> Variant:
	return JS.getp(move, "basePower")

static func _priority_moveNumCol_87(move: Variant = null) -> Variant:
	return JS.getp(move, "priority")

static func _accuracy_moveNumCol_88(move: Variant = null) -> Variant:
	return (101 if JS.seq(JS.getp(move, "accuracy"), true) else JS.getp(move, "accuracy"))

static func _maxpp_moveNumCol_89(move: Variant = null) -> Variant:
	return JS.getp(move, "pp")
