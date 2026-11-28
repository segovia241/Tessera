class_name PSRulesets
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var Rulesets: Dictionary = {
	"standardag": {"effectType": "ValidatorRule", "name": "Standard AG", "desc": "The minimal ruleset for Anything Goes", "ruleset": ["Obtainable", "Team Preview", "HP Percentage Mod", "Cancel Mod", "Endless Battle Clause"]},
	"standard": {"effectType": "ValidatorRule", "name": "Standard", "desc": "The standard ruleset for all official Smogon singles tiers (Ubers, OU, etc.)", "ruleset": ["Standard AG", "Sleep Clause Mod", "Species Clause", "Nickname Clause", "OHKO Clause", "Evasion Items Clause", "Evasion Moves Clause"]},
	"standardnext": {"effectType": "ValidatorRule", "name": "Standard NEXT", "desc": "The standard ruleset for the NEXT mod", "ruleset": ["+Unreleased", "Sleep Clause Mod", "Species Clause", "Nickname Clause", "OHKO Clause", "HP Percentage Mod", "Cancel Mod"], "banlist": ["Soul Dew"]},
	"flatrules": {"effectType": "ValidatorRule", "name": "Flat Rules", "desc": "Enforces in-game Flat Rules: Adjust Level Down 50, Species Clause, Item Clause = 1, -Mythical, -Restricted Legendary, Bring 6 Pick 3-6 depending on game type", "ruleset": ["Obtainable", "Team Preview", "Species Clause", "Nickname Clause", "Item Clause = 1", "Adjust Level Down = 50", "Picked Team Size = Auto", "Cancel Mod"], "banlist": ["Mythical", "Restricted Legendary", "Greninja-Bond"]},
	"limittworestricted": {"effectType": "ValidatorRule", "name": "Limit Two Restricted", "desc": "Allows a team to have up to two Restricted Legendary Pokemon", "onValidateTeam": JSFunction.new(PSRulesets._limittworestricted_onValidateTeam_1, true)},
	"limitonerestricted": {"effectType": "ValidatorRule", "name": "Limit One Restricted", "desc": "Allows a team to have one Restricted Legendary Pokemon", "onValidateTeam": JSFunction.new(PSRulesets._limitonerestricted_onValidateTeam_2, true)},
	"standarddoubles": {"effectType": "ValidatorRule", "name": "Standard Doubles", "desc": "The standard ruleset for all official Smogon doubles tiers", "ruleset": ["Standard AG", "Species Clause", "Nickname Clause", "OHKO Clause", "Evasion Moves Clause", "Gravity Sleep Clause"]},
	"standardoms": {"effectType": "ValidatorRule", "name": "Standard OMs", "desc": "The standard ruleset for all Smogon OMs (Almost Any Ability, STABmons, etc.)", "ruleset": ["Standard AG", "Species Clause", "Nickname Clause", "OHKO Clause", "Evasion Moves Clause", "Overflow Stat Mod"]},
	"standardnatdex": {"effectType": "ValidatorRule", "name": "Standard NatDex", "desc": "The standard ruleset for all National Dex tiers", "ruleset": ["Standard AG", "NatDex Mod", "Species Clause", "Nickname Clause", "OHKO Clause", "Evasion Clause", "Sleep Clause Mod"]},
	"natdexmod": {"effectType": "ValidatorRule", "name": "NatDex Mod", "desc": "Mechanics for National Dex formats", "ruleset": ["+Unobtainable", "+Past", "Sketch Post-Gen 7 Moves"], "onValidateSet": JSFunction.new(PSRulesets._natdexmod_onValidateSet_3, true), "onBegin": JSFunction.new(PSRulesets._natdexmod_onBegin_4, true)},
	"standarddraft": {"effectType": "ValidatorRule", "name": "Standard Draft", "desc": "The custom Draft League ruleset", "ruleset": ["Obtainable", "Nickname Clause", "Beat Up Nicknames Mod", "+Unreleased", "+CAP", "Sketch Post-Gen 7 Moves", "Team Preview", "Sleep Clause Mod", "OHKO Clause", "Evasion Clause", "Endless Battle Clause", "HP Percentage Mod", "Cancel Mod"]},
	"obtainable": {"effectType": "ValidatorRule", "name": "Obtainable", "desc": "Makes sure the team is possible to obtain in-game", "ruleset": ["Obtainable Moves", "Obtainable Abilities", "Obtainable Formes", "EV Limit = Auto", "Obtainable Misc"], "banlist": ["Unreleased", "Unobtainable", "Nonexistent"], "onValidateTeam": JSFunction.new(PSRulesets._obtainable_onValidateTeam_5, true)},
	"obtainablemoves": {"effectType": "ValidatorRule", "name": "Obtainable Moves", "desc": "Makes sure moves are learnable by the species"},
	"obtainableabilities": {"effectType": "ValidatorRule", "name": "Obtainable Abilities", "desc": "Makes sure abilities match the species"},
	"obtainableformes": {"effectType": "ValidatorRule", "name": "Obtainable Formes", "desc": "Makes sure in-battle formes only appear in-battle"},
	"obtainablemisc": {"effectType": "ValidatorRule", "name": "Obtainable Misc", "desc": "Validate all obtainability things that aren't moves/abilities (Hidden Power type, gender, IVs, events, duplicate moves)", "onChangeSet": JSFunction.new(PSRulesets._obtainablemisc_onChangeSet_6, true)},
	"hoennpokedex": {"effectType": "ValidatorRule", "name": "Hoenn Pokedex", "desc": "Only allows Pokemon native to the Hoenn region (Omega Ruby/Alpha Sapphire)", "onValidateSet": JSFunction.new(PSRulesets._hoennpokedex_onValidateSet_7, true)},
	"sinnohpokedex": {"effectType": "ValidatorRule", "name": "Sinnoh Pokedex", "desc": "Only allows Pokemon native to the Sinnoh region (Platinum)", "onValidateSet": JSFunction.new(PSRulesets._sinnohpokedex_onValidateSet_8, true)},
	"oldunovapokedex": {"effectType": "ValidatorRule", "name": "Old Unova Pokedex", "desc": "Only allows Pokemon native to the Unova region (Black/White)", "onValidateSet": JSFunction.new(PSRulesets._oldunovapokedex_onValidateSet_9, true)},
	"newunovapokedex": {"effectType": "ValidatorRule", "name": "New Unova Pokedex", "desc": "Only allows Pokemon native to the Unova region (Black 2/White 2)", "onValidateSet": JSFunction.new(PSRulesets._newunovapokedex_onValidateSet_10, true)},
	"kalospokedex": {"effectType": "ValidatorRule", "name": "Kalos Pokedex", "desc": "Only allows Pokemon native to the Kalos region (X/Y)", "onValidateSet": JSFunction.new(PSRulesets._kalospokedex_onValidateSet_11, true)},
	"oldalolapokedex": {"effectType": "ValidatorRule", "name": "Old Alola Pokedex", "desc": "Only allows Pokemon native to the Alola region (Sun/Moon)", "banlist": ["Pikachu-Partner", "Marowak-Alola-Totem", "Ribombee-Totem", "Araquanid-Totem", "Lycanroc-Dusk", "Necrozma-Dusk-Mane", "Necrozma-Dawn-Wings"], "onValidateSet": JSFunction.new(PSRulesets._oldalolapokedex_onValidateSet_12, true)},
	"newalolapokedex": {"effectType": "ValidatorRule", "name": "New Alola Pokedex", "desc": "Only allows Pokemon native to the Alola region (Ultra Sun/Ultra Moon)", "onValidateSet": JSFunction.new(PSRulesets._newalolapokedex_onValidateSet_13, true)},
	"galarpokedex": {"effectType": "ValidatorRule", "name": "Galar Pokedex", "desc": "Only allows Pokemon native to the Galar region (Sword/Shield)", "banlist": ["Raichu-Alola", "Weezing-Base"], "onValidateSet": JSFunction.new(PSRulesets._galarpokedex_onValidateSet_14, true)},
	"isleofarmorpokedex": {"effectType": "ValidatorRule", "name": "Isle of Armor Pokedex", "desc": "Only allows Pokemon native to the Galar region's Isle of Armor (Sword/Shield DLC1)", "onValidateSet": JSFunction.new(PSRulesets._isleofarmorpokedex_onValidateSet_15, true)},
	"crowntundrapokedex": {"effectType": "ValidatorRule", "name": "Crown Tundra Pokedex", "desc": "Only allows Pokemon native to the Galar region's Crown Tundra (Sword/Shield DLC2)", "onValidateSet": JSFunction.new(PSRulesets._crowntundrapokedex_onValidateSet_16, true)},
	"galarexpansionpokedex": {"effectType": "ValidatorRule", "name": "Galar Expansion Pokedex", "desc": "Only allows Pokemon native to the Galar region, Isle of Armor, or Crown Tundra (Sword/Shield + Expansion Pass)", "onValidateSet": JSFunction.new(PSRulesets._galarexpansionpokedex_onValidateSet_17, true)},
	"paldeapokedex": {"effectType": "ValidatorRule", "name": "Paldea Pokedex", "desc": "Only allows Pokemon native to the Paldea region (Scarlet/Violet)", "banlist": ["Arcanine-Hisui", "Avalugg-Hisui", "Basculin-White-Striped", "Braviary-Hisui", "Diglett-Alola", "Dugtrio-Alola", "Electrode-Hisui", "Gimmighoul-Roaming", "Goodra-Hisui", "Grimer-Alola", "Growlithe-Hisui", "Lilligant-Hisui", "Meowth-Alola", "Meowth-Galar", "Muk-Alola", "Persian-Alola", "Qwilfish-Hisui", "Raichu-Alola", "Sliggoo-Hisui", "Slowbro-Galar", "Slowking-Galar", "Slowpoke-Galar", "Sneasel-Hisui", "Voltorb-Hisui", "Tauros-Base", "Wooper-Base", "Zorua-Hisui", "Zoroark-Hisui"], "onValidateSet": JSFunction.new(PSRulesets._paldeapokedex_onValidateSet_18, true)},
	"kitakamipokedex": {"effectType": "ValidatorRule", "name": "Kitakami Pokedex", "desc": "Only allows Pokemon native to the land of Kitakami (Scarlet/Violet DLC1)", "banlist": ["Wooper-Paldea", "Raichu-Alola", "Vulpix-Alola", "Ninetales-Alola", "Growlithe-Hisui", "Arcanine-Hisui", "Geodude-Alola", "Graveler-Alola", "Golem-Alola", "Sandshrew-Alola", "Sandslash-Alola", "Weezing-Galar", "Sneasel-Hisui", "Sliggoo-Hisui", "Goodra-Hisui", "Basculin-Red-Striped", "Basculin-Blue-Striped", "Ursaluna-Base"], "onValidateSet": JSFunction.new(PSRulesets._kitakamipokedex_onValidateSet_19, true)},
	"blueberrypokedex": {"effectType": "ValidatorRule", "name": "Blueberry Pokedex", "desc": "Only allows Pokemon native to the Blueberry Academy (Scarlet/Violet DLC2)", "banlist": ["Diglett-Base", "Dugtrio-Base", "Grimer-Base", "Muk-Base", "Slowpoke-Base", "Slowbro-Base", "Slowking-Base", "Geodude-Base", "Graveler-Base", "Golem-Base", "Qwilfish-Base", "Sandshrew-Base", "Sandslash-Base", "Vulpix-Base", "Ninetales-Base", "Typhlosion-Hisui", "Samurott-Hisui", "Greninja-Bond", "Decidueye-Hisui"], "onValidateSet": JSFunction.new(PSRulesets._blueberrypokedex_onValidateSet_20, true)},
	"potd": {"effectType": "Rule", "name": "PotD", "desc": "Forces the Pokemon of the Day onto every random team", "onBegin": JSFunction.new(PSRulesets._potd_onBegin_21, true)},
	"forcemonotype": {"effectType": "ValidatorRule", "name": "Force Monotype", "desc": "Forces all teams to have the same type. Usage: Force Monotype = [Type], e.g. \"Force Monotype = Water\"", "hasValue": true, "onValidateRule": JSFunction.new(PSRulesets._forcemonotype_onValidateRule_22, true), "onValidateSet": JSFunction.new(PSRulesets._forcemonotype_onValidateSet_23, true)},
	"forcemonocolor": {"effectType": "ValidatorRule", "name": "Force Monocolor", "desc": "Forces all teams to have Pokemon of the same color. Usage: Force Monocolor = [Color], e.g. \"Force Monocolor = Blue\"", "hasValue": true, "onValidateRule": JSFunction.new(PSRulesets._forcemonocolor_onValidateRule_24, true), "onValidateSet": JSFunction.new(PSRulesets._forcemonocolor_onValidateSet_25, true)},
	"forceteratype": {"effectType": "ValidatorRule", "name": "Force Tera Type", "desc": "Forces all Pokemon to have the same Tera Type. Usage: Force Tera Type = [Type], e.g. \"Force Tera Type = Dragon\"", "hasValue": true, "onValidateRule": JSFunction.new(PSRulesets._forceteratype_onValidateRule_26, true), "onValidateSet": JSFunction.new(PSRulesets._forceteratype_onValidateSet_27, true)},
	"forceselect": {"effectType": "ValidatorRule", "name": "Force Select", "desc": "Forces a Pokemon to be on the team and selected at Team Preview. Usage: Force Select = [Pokemon], e.g. \"Force Select = Magikarp\"", "hasValue": true, "onValidateRule": JSFunction.new(PSRulesets._forceselect_onValidateRule_28, true), "onValidateTeam": JSFunction.new(PSRulesets._forceselect_onValidateTeam_29, true), "onChooseTeam": JSFunction.new(PSRulesets._forceselect_onChooseTeam_30, true)},
	"evlimits": {"effectType": "ValidatorRule", "name": "EV Limits", "desc": "Requires EVs to be in specific ranges, such as: \"EV Limits = Atk 0-124 / Def 100-252\"", "hasValue": true, "onValidateRule": JSFunction.new(PSRulesets._evlimits_onValidateRule_31, true), "onValidateSet": JSFunction.new(PSRulesets._evlimits_onValidateSet_32, true)},
	"teampreview": {"effectType": "Rule", "name": "Team Preview", "desc": "Allows players to see the Pokemon on their opponent's team before selecting their lead Pokemon", "onBegin": JSFunction.new(PSRulesets._teampreview_onBegin_33, true), "onTeamPreview": JSFunction.new(PSRulesets._teampreview_onTeamPreview_34, true)},
	"teratypepreview": {"effectType": "Rule", "name": "Tera Type Preview", "desc": "Allows players to see the Tera Types of each Pokemon on their opponent's team before selecting their lead Pokemon", "onValidateRule": JSFunction.new(PSRulesets._teratypepreview_onValidateRule_35, true)},
	"onevsone": {"effectType": "Rule", "name": "One vs One", "desc": "Only allows one Pokemon in battle", "ruleset": ["Picked Team Size = 1"]},
	"twovstwo": {"effectType": "Rule", "name": "Two vs Two", "desc": "Only allows two Pokemon in battle", "ruleset": ["Picked Team Size = 2"]},
	"littlecup": {"effectType": "ValidatorRule", "name": "Little Cup", "desc": "Only allows Pokemon that can evolve and don't have any prior evolutions", "ruleset": ["Max Level = 5"], "onValidateSet": JSFunction.new(PSRulesets._littlecup_onValidateSet_36, true)},
	"timerstarting": {"effectType": "Rule", "name": "Timer Starting", "desc": "Amount of time given at the start of the battle in seconds", "hasValue": "positive-integer"},
	"dctimer": {"effectType": "Rule", "name": "DC Timer", "desc": "Enables or disables the disconnection timer"},
	"dctimerbank": {"effectType": "Rule", "name": "DC Timer Bank", "desc": "Enables or disables the disconnection timer bank"},
	"timergrace": {"effectType": "Rule", "name": "Timer Grace", "desc": "Grace period between timer activation and when total time starts ticking down", "hasValue": "positive-integer"},
	"timeraddperturn": {"effectType": "Rule", "name": "Timer Add Per Turn", "desc": "Amount of additional time given per turn in seconds", "hasValue": "integer"},
	"timermaxperturn": {"effectType": "Rule", "name": "Timer Max Per Turn", "desc": "Maximum amount of time allowed per turn in seconds", "hasValue": "positive-integer"},
	"timermaxfirstturn": {"effectType": "Rule", "name": "Timer Max First Turn", "desc": "Maximum amount of time allowed for the first turn in seconds", "hasValue": "positive-integer"},
	"timeoutautochoose": {"effectType": "Rule", "name": "Timeout Auto Choose", "desc": "Enables or disables automatic selection of moves when a player times out"},
	"timeraccelerate": {"effectType": "Rule", "name": "Timer Accelerate", "desc": "Enables or disables timer acceleration"},
	"blitz": {"effectType": "Rule", "name": "Blitz", "desc": "Super-fast 'Blitz' timer giving 30 second Team Preview and 10 seconds per turn", "onBegin": JSFunction.new(PSRulesets._blitz_onBegin_37, true), "ruleset": ["Timer Starting = 15", "Timer Grace = 30", "Timer Add Per Turn = 5", "Timer Max Per Turn = 15", "Timer Max First Turn = 40"]},
	"vgctimer": {"effectType": "Rule", "name": "VGC Timer", "desc": "VGC's timer: 90 second Team Preview, 7 minutes Your Time, 1 minute per turn", "ruleset": ["Timer Starting = 420", "Timer Grace = 90", "Timer Add Per Turn = 0", "Timer Max Per Turn = 55", "Timer Max First Turn = 90", "Timeout Auto Choose", "DC Timer Bank"]},
	"speciesclause": {"effectType": "ValidatorRule", "name": "Species Clause", "desc": "Prevents teams from having more than one Pokemon from the same species", "onBegin": JSFunction.new(PSRulesets._speciesclause_onBegin_38, true), "onValidateTeam": JSFunction.new(PSRulesets._speciesclause_onValidateTeam_39, true)},
	"nicknameclause": {"effectType": "ValidatorRule", "name": "Nickname Clause", "desc": "Prevents teams from having more than one Pokemon with the same nickname", "onValidateTeam": JSFunction.new(PSRulesets._nicknameclause_onValidateTeam_40, true)},
	"beatupnicknamesmod": {"effectType": "Rule", "name": "Beat Up Nicknames Mod", "desc": "Prevents Beat Up from revealing the names of party members", "onBegin": JSFunction.new(PSRulesets._beatupnicknamesmod_onBegin_41, true)},
	"itemclause": {"effectType": "ValidatorRule", "name": "Item Clause", "desc": "Prevents teams from having more than one Pokemon with the same item", "hasValue": "positive-integer", "onBegin": JSFunction.new(PSRulesets._itemclause_onBegin_42, true), "onValidateRule": JSFunction.new(PSRulesets._itemclause_onValidateRule_43, true), "onValidateTeam": JSFunction.new(PSRulesets._itemclause_onValidateTeam_44, true)},
	"abilityclause": {"effectType": "ValidatorRule", "name": "Ability Clause", "desc": "Prevents teams from having more Pokemon with the same Ability than allowed", "hasValue": "positive-integer", "onBegin": JSFunction.new(PSRulesets._abilityclause_onBegin_45, true), "onValidateRule": JSFunction.new(PSRulesets._abilityclause_onValidateRule_46, true), "onValidateTeam": JSFunction.new(PSRulesets._abilityclause_onValidateTeam_47, true)},
	"ohkoclause": {"effectType": "ValidatorRule", "name": "OHKO Clause", "desc": "Bans all OHKO moves", "banlist": ["Fissure", "Guillotine", "Horn Drill", "Sheer Cold"], "onBegin": JSFunction.new(PSRulesets._ohkoclause_onBegin_48, true)},
	"evasionclause": {"effectType": "ValidatorRule", "name": "Evasion Clause", "desc": "Bans Abilities, items, and moves that boost evasiveness", "ruleset": ["Evasion Abilities Clause", "Evasion Items Clause", "Evasion Moves Clause"], "onBegin": JSFunction.new(PSRulesets._evasionclause_onBegin_49, true)},
	"evasionabilitiesclause": {"effectType": "ValidatorRule", "name": "Evasion Abilities Clause", "desc": "Bans Abilities that boost evasiveness under certain weather conditions", "banlist": ["Sand Veil", "Snow Cloak"], "onBegin": JSFunction.new(PSRulesets._evasionabilitiesclause_onBegin_50, true)},
	"evasionitemsclause": {"effectType": "ValidatorRule", "name": "Evasion Items Clause", "desc": "Bans items that lower the accuracy of moves used against the holder", "banlist": ["Bright Powder", "Lax Incense"], "onBegin": JSFunction.new(PSRulesets._evasionitemsclause_onBegin_51, true)},
	"evasionmovesclause": {"effectType": "ValidatorRule", "name": "Evasion Moves Clause", "desc": "Bans moves that can raise the user's evasiveness", "banlist": ["Acupressure", "Minimize", "Double Team"], "onBegin": JSFunction.new(PSRulesets._evasionmovesclause_onBegin_52, true)},
	"accuracymovesclause": {"effectType": "ValidatorRule", "name": "Accuracy Moves Clause", "desc": "Bans moves that have a chance to lower the target's accuracy when used", "banlist": ["Flash", "Kinesis", "Leaf Tornado", "Mirror Shot", "Mud Bomb", "Mud-Slap", "Muddy Water", "Night Daze", "Octazooka", "Sand Attack", "Smokescreen"], "onBegin": JSFunction.new(PSRulesets._accuracymovesclause_onBegin_53, true)},
	"accuracytrapclause": {"effectType": "ValidatorRule", "name": "Accuracy Trap Clause", "desc": "Bans guaranteed accuracy-dropping moves on Pokemon that also have a trapping move or Ability", "onValidateSet": JSFunction.new(PSRulesets._accuracytrapclause_onValidateSet_54, true)},
	"sleepmovesclause": {"effectType": "ValidatorRule", "name": "Sleep Moves Clause", "desc": "Bans Status moves that induce drowsiness or sleep", "banlist": ["Dark Void", "Grass Whistle", "Hypnosis", "Lovely Kiss", "Sing", "Sleep Powder", "Spore", "Yawn"], "onBegin": JSFunction.new(PSRulesets._sleepmovesclause_onBegin_55, true)},
	"gravitysleepclause": {"effectType": "ValidatorRule", "name": "Gravity Sleep Clause", "desc": "Bans teams with any sleep move below 100% accuracy along with Gravity or Gigantamax Orbeetle", "banlist": ["Gravity ++ Dark Void", "Gravity ++ Grass Whistle", "Gravity ++ Hypnosis", "Gravity ++ Lovely Kiss", "Gravity ++ Sing", "Gravity ++ Sleep Powder"], "onValidateTeam": JSFunction.new(PSRulesets._gravitysleepclause_onValidateTeam_56, true), "onBegin": JSFunction.new(PSRulesets._gravitysleepclause_onBegin_57, true)},
	"endlessbattleclause": {"effectType": "Rule", "name": "Endless Battle Clause", "desc": "Prevents players from forcing a battle which their opponent cannot end except by forfeit", "onBegin": JSFunction.new(PSRulesets._endlessbattleclause_onBegin_58, true)},
	"drypassclause": {"effectType": "ValidatorRule", "name": "DryPass Clause", "desc": "Stops teams from bringing Pokemon with Baton Pass + any form of trapping, residual recovery, boosting, or Substitute", "ruleset": ["Baton Pass Stat Clause", "Baton Pass Stat Trap Clause"], "banlist": ["Baton Pass + Substitute", "Baton Pass + Ingrain", "Baton Pass + Aqua Ring", "Baton Pass + Block", "Baton Pass + Mean Look", "Baton Pass + Spider Web", "Baton Pass + Jaw Lock"]},
	"batonpassclause": {"effectType": "ValidatorRule", "name": "Baton Pass Clause", "desc": "Stops teams from having more than one Pokemon with Baton Pass, and no Pokemon may be capable of passing boosts to both Speed and another stat", "banlist": ["Baton Pass > 1"], "onBegin": JSFunction.new(PSRulesets._batonpassclause_onBegin_59, true), "onValidateSet": JSFunction.new(PSRulesets._batonpassclause_onValidateSet_60, true)},
	"onebatonpassclause": {"effectType": "ValidatorRule", "name": "One Baton Pass Clause", "desc": "Stops teams from having more than one Pokemon with Baton Pass", "banlist": ["Baton Pass > 1"], "onBegin": JSFunction.new(PSRulesets._onebatonpassclause_onBegin_61, true)},
	"oneboostpasserclause": {"effectType": "ValidatorRule", "name": "One Boost Passer Clause", "desc": "Stops teams from having a Pokemon with Baton Pass that has multiple ways to boost its stats, and no more than one Baton Passer may be able to boost its stats", "onBegin": JSFunction.new(PSRulesets._oneboostpasserclause_onBegin_62, true), "onValidateTeam": JSFunction.new(PSRulesets._oneboostpasserclause_onValidateTeam_63, true)},
	"batonpassstatclause": {"effectType": "ValidatorRule", "name": "Baton Pass Stat Clause", "desc": "Stops teams from having a Pokemon with Baton Pass that has any way to boost its stats", "onBegin": JSFunction.new(PSRulesets._batonpassstatclause_onBegin_64, true), "onValidateTeam": JSFunction.new(PSRulesets._batonpassstatclause_onValidateTeam_65, true)},
	"speedpassclause": {"effectType": "ValidatorRule", "name": "Speed Pass Clause", "desc": "Stops teams from having a Pokemon with Baton Pass that can boost its Speed", "onBegin": JSFunction.new(PSRulesets._speedpassclause_onBegin_66, true), "onValidateTeam": JSFunction.new(PSRulesets._speedpassclause_onValidateTeam_67, true)},
	"batonpasstrapclause": {"effectType": "ValidatorRule", "name": "Baton Pass Trap Clause", "desc": "Stops teams from having a Pokemon with Baton Pass that has any way to trap Pokemon", "onValidateTeam": JSFunction.new(PSRulesets._batonpasstrapclause_onValidateTeam_68, true)},
	"batonpassstattrapclause": {"effectType": "ValidatorRule", "name": "Baton Pass Stat Trap Clause", "desc": "Stops teams from having a Pokemon with Baton Pass that has any way to boost its stats or trap Pokemon", "onBegin": JSFunction.new(PSRulesets._batonpassstattrapclause_onBegin_69, true), "onValidateTeam": JSFunction.new(PSRulesets._batonpassstattrapclause_onValidateTeam_70, true)},
	"cfzclause": {"effectType": "ValidatorRule", "name": "CFZ Clause", "desc": "Bans the use of crystal-free Z-Moves", "banlist": ["10,000,000 Volt Thunderbolt", "Acid Downpour", "All-Out Pummeling", "Black Hole Eclipse", "Bloom Doom", "Breakneck Blitz", "Catastropika", "Clangorous Soulblaze", "Continental Crush", "Corkscrew Crash", "Devastating Drake", "Extreme Evoboost", "Genesis Supernova", "Gigavolt Havoc", "Guardian of Alola", "Hydro Vortex", "Inferno Overdrive", "Let's Snuggle Forever", "Light That Burns the Sky", "Malicious Moonsault", "Menacing Moonraze Maelstrom", "Never-Ending Nightmare", "Oceanic Operetta", "Pulverizing Pancake", "Savage Spin-Out", "Searing Sunraze Smash", "Shattered Psyche", "Sinister Arrow Raid", "Soul-Stealing 7-Star Strike", "Splintered Stormshards", "Stoked Sparksurfer", "Subzero Slammer", "Supersonic Skystrike", "Tectonic Rage", "Twinkle Tackle"], "onBegin": JSFunction.new(PSRulesets._cfzclause_onBegin_71, true)},
	"zmoveclause": {"effectType": "ValidatorRule", "name": "Z-Move Clause", "desc": "Bans Pokemon from holding Z-Crystals", "onValidateSet": JSFunction.new(PSRulesets._zmoveclause_onValidateSet_72, true), "onBegin": JSFunction.new(PSRulesets._zmoveclause_onBegin_73, true)},
	"notfullyevolved": {"effectType": "ValidatorRule", "name": "Not Fully Evolved", "desc": "Bans Pokemon that are fully evolved or can't evolve", "onValidateSet": JSFunction.new(PSRulesets._notfullyevolved_onValidateSet_74, true)},
	"hppercentagemod": {"effectType": "Rule", "name": "HP Percentage Mod", "desc": "Shows the HP of Pokemon in percentages", "onBegin": JSFunction.new(PSRulesets._hppercentagemod_onBegin_75, true)},
	"exacthpmod": {"effectType": "Rule", "name": "Exact HP Mod", "desc": "Shows the exact HP of all Pokemon", "onBegin": JSFunction.new(PSRulesets._exacthpmod_onBegin_76, true)},
	"cancelmod": {"effectType": "Rule", "name": "Cancel Mod", "desc": "Allows players to change their own choices before their opponents make one", "onBegin": JSFunction.new(PSRulesets._cancelmod_onBegin_77, true)},
	"sleepclausemod": {"effectType": "Rule", "name": "Sleep Clause Mod", "desc": "Prevents players from putting more than one of their opponent's Pokemon to sleep at a time", "onBegin": JSFunction.new(PSRulesets._sleepclausemod_onBegin_78, true), "onSetStatus": JSFunction.new(PSRulesets._sleepclausemod_onSetStatus_79, true)},
	"stadiumsleepclause": {"effectType": "Rule", "name": "Stadium Sleep Clause", "desc": "Prevents players from putting two of their opponent's Pokemon to sleep at a time, even if the first is asleep from Rest", "onBegin": JSFunction.new(PSRulesets._stadiumsleepclause_onBegin_80, true), "onSetStatus": JSFunction.new(PSRulesets._stadiumsleepclause_onSetStatus_81, true)},
	"switchpriorityclausemod": {"effectType": "Rule", "name": "Switch Priority Clause Mod", "desc": "Makes a faster Pokemon switch first when double-switching", "onBegin": JSFunction.new(PSRulesets._switchpriorityclausemod_onBegin_82, true)},
	"desyncclausemod": {"effectType": "Rule", "name": "Desync Clause Mod", "desc": "Causes moves to resolve to link battle behavior from the acting player's perspective if a desync would happen. This rule covers online desyncs related to move selection, and offline disparities related to Bide and Psywave", "onBegin": JSFunction.new(PSRulesets._desyncclausemod_onBegin_83, true)},
	"deoxyscamouflageclausemod": {"effectType": "Rule", "name": "Deoxys Camouflage Clause Mod", "desc": "Reveals the Deoxys forme when it is sent in battle", "onBegin": JSFunction.new(PSRulesets._deoxyscamouflageclausemod_onBegin_84, true)},
	"freezeclausemod": {"effectType": "Rule", "name": "Freeze Clause Mod", "desc": "Prevents players from freezing more than one of their opponent's Pokemon at a time", "onBegin": JSFunction.new(PSRulesets._freezeclausemod_onBegin_85, true), "onSetStatus": JSFunction.new(PSRulesets._freezeclausemod_onSetStatus_86, true)},
	"nofreezemod": {"effectType": "Rule", "name": "No Freeze Mod", "desc": "Prevents moves from freezing Pokemon", "onBegin": JSFunction.new(PSRulesets._nofreezemod_onBegin_87, true), "onSetStatus": JSFunction.new(PSRulesets._nofreezemod_onSetStatus_88, true)},
	"sametypeclause": {"effectType": "ValidatorRule", "name": "Same Type Clause", "desc": "Forces all Pokemon on a team to share a type with each other", "onBegin": JSFunction.new(PSRulesets._sametypeclause_onBegin_89, true), "onValidateTeam": JSFunction.new(PSRulesets._sametypeclause_onValidateTeam_90, true)},
	"enforcesameteratype": {"effectType": "ValidatorRule", "name": "Enforce Same Tera Type", "desc": "Forces Pokemon to have a Tera Type matching one of their original types"},
	"samecolorclause": {"effectType": "ValidatorRule", "name": "Same Color Clause", "desc": "Forces all Pokemon on a team to share a color", "onBegin": JSFunction.new(PSRulesets._samecolorclause_onBegin_91, true), "onValidateTeam": JSFunction.new(PSRulesets._samecolorclause_onValidateTeam_92, true)},
	"sameletterclause": {"effectType": "ValidatorRule", "name": "Same Letter Clause", "desc": "Forces all Pokemon species on a team to start with the same letter", "onValidateTeam": JSFunction.new(PSRulesets._sameletterclause_onValidateTeam_93, true)},
	"megarayquazaclause": {"effectType": "Rule", "name": "Mega Rayquaza Clause", "desc": "Prevents Rayquaza from Mega Evolving", "onBegin": JSFunction.new(PSRulesets._megarayquazaclause_onBegin_94, true)},
	"dynamaxclause": {"effectType": "Rule", "name": "Dynamax Clause", "desc": "Prevents Pokemon from Dynamaxing", "onValidateSet": JSFunction.new(PSRulesets._dynamaxclause_onValidateSet_95, true), "onBegin": JSFunction.new(PSRulesets._dynamaxclause_onBegin_96, true)},
	"terastalclause": {"effectType": "Rule", "name": "Terastal Clause", "desc": "Prevents Pokemon from Terastallizing", "onBegin": JSFunction.new(PSRulesets._terastalclause_onBegin_97, true)},
	"fullarceusclause": {"effectType": "ValidatorRule", "name": "Full Arceus Clause", "desc": "Allows Level 80 Arceus from Hall of Origin"},
	"inversemod": {"effectType": "Rule", "name": "Inverse Mod", "desc": "Inverts type effectiveness: weaknesses become resistances, while resistances and immunities become weaknesses", "onNegateImmunity": false, "onBegin": JSFunction.new(PSRulesets._inversemod_onBegin_98, true), "onEffectivenessPriority": 1, "onEffectiveness": JSFunction.new(PSRulesets._inversemod_onEffectiveness_99, true)},
	"minsourcegen": {"effectType": "ValidatorRule", "name": "Min Source Gen", "desc": "Pokemon must be obtained from this generation or later", "hasValue": "positive-integer", "onValidateRule": JSFunction.new(PSRulesets._minsourcegen_onValidateRule_100, true)},
	"omunobtainablemoves": {"effectType": "ValidatorRule", "name": "OM Unobtainable Moves", "desc": "Allows special move legality rules to allow moves which are otherwise unobtainable without hacking or glitches", "onValidateRule": JSFunction.new(PSRulesets._omunobtainablemoves_onValidateRule_101, true)},
	"stabmonsmovelegality": {"effectType": "ValidatorRule", "name": "STABmons Move Legality", "desc": "Allows Pokemon to use any move that they or a previous evolution/out-of-battle forme share a type with", "ruleset": ["OM Unobtainable Moves"], "checkCanLearn": JSFunction.new(PSRulesets._stabmonsmovelegality_checkCanLearn_102, true)},
	"alphabetcupmovelegality": {"effectType": "ValidatorRule", "name": "Alphabet Cup Move Legality", "desc": "Allows Pokemon to use any move that shares the same first letter as their name or a previous evolution's name", "ruleset": ["OM Unobtainable Moves"], "checkCanLearn": JSFunction.new(PSRulesets._alphabetcupmovelegality_checkCanLearn_103, true)},
	"sketchmonsmovelegality": {"effectType": "ValidatorRule", "name": "Sketchmons Move Legality", "desc": "Pokemon can learn one of any move they don't normally learn", "ruleset": ["OM Unobtainable Moves"], "checkCanLearn": JSFunction.new(PSRulesets._sketchmonsmovelegality_checkCanLearn_104, true), "onValidateTeam": JSFunction.new(PSRulesets._sketchmonsmovelegality_onValidateTeam_105, true)},
	"camomonsmod": {"effectType": "Rule", "name": "Camomons Mod", "desc": "Pokemon have their types set to match their first two moves.", "onBegin": JSFunction.new(PSRulesets._camomonsmod_onBegin_106, true), "onModifySpeciesPriority": 2, "onModifySpecies": JSFunction.new(PSRulesets._camomonsmod_onModifySpecies_107, true), "onSwitchIn": JSFunction.new(PSRulesets._camomonsmod_onSwitchIn_108, true), "onAfterMega": JSFunction.new(PSRulesets._camomonsmod_onAfterMega_109, true)},
	"allowtradeback": {"effectType": "ValidatorRule", "name": "Allow Tradeback", "desc": "Allows Gen 1 Pokemon to have moves from their Gen 2 learnsets"},
	"lgpenormalrules": {"effectType": "ValidatorRule", "name": "LGPE Normal Rules", "desc": "Tells formats with the 'gen7letsgo' mod to set the level to 50 and all Awakening Values to 0", "ruleset": ["Adjust Level = 50"]},
	"nfeclause": {"effectType": "ValidatorRule", "name": "NFE Clause", "desc": "Bans all NFE Pokemon", "onValidateSet": JSFunction.new(PSRulesets._nfeclause_onValidateSet_110, true)},
	"gemsclause": {"effectType": "ValidatorRule", "name": "Gems Clause", "desc": "Bans all Gems", "onValidateSet": JSFunction.new(PSRulesets._gemsclause_onValidateSet_111, true)},
	"sketchpostgen7moves": {"effectType": "ValidatorRule", "name": "Sketch Post-Gen 7 Moves", "desc": "Allows Pokemon who learn Sketch to learn any Gen 8+ move (normally, Sketch is not usable in Gen 8 or Gen 9 Pre-DLC2)"},
	"mimicglitchclause": {"effectType": "ValidatorRule", "name": "Mimic Glitch Clause", "desc": "Allows any Pokemon with access to Assist, Copycat, Metronome, Mimic, or Transform to gain access to almost any other move", "onBegin": JSFunction.new(PSRulesets._mimicglitchclause_onBegin_112, true)},
	"pomegglitchclause": {"effectType": "ValidatorRule", "name": "Pomeg Glitch Clause", "desc": "Allows any Pokemon from Generation 3 at level 5 or higher to have any of its level-up moves. This implementation is allowed only to enable an otherwise legal Pokemon to obtain moves it would not normally have access to at an earlier level", "onBegin": JSFunction.new(PSRulesets._pomegglitchclause_onBegin_113, true)},
	"overflowstatmod": {"effectType": "Rule", "name": "Overflow Stat Mod", "desc": "Caps stats at 654 after a positive nature, or 655 after a negative nature"},
	"formeclause": {"effectType": "ValidatorRule", "name": "Forme Clause", "desc": "Prevents teams from having more than one Pokemon of the same forme", "onBegin": JSFunction.new(PSRulesets._formeclause_onBegin_114, true), "onValidateTeam": JSFunction.new(PSRulesets._formeclause_onValidateTeam_115, true)},
	"350cupmod": {"effectType": "Rule", "name": "350 Cup Mod", "desc": "If a Pokemon's BST is 350 or lower, all of its stats get doubled", "onBegin": JSFunction.new(PSRulesets._350cupmod_onBegin_116, true), "onModifySpeciesPriority": 2, "onModifySpecies": JSFunction.new(PSRulesets._350cupmod_onModifySpecies_117, true)},
	"flippedmod": {"effectType": "Rule", "name": "Flipped Mod", "desc": "Reverses every Pokemon's stats. HP becomes Spe, Atk becomes Sp. Def, Def becomes Sp. Atk, and vice versa", "onBegin": JSFunction.new(PSRulesets._flippedmod_onBegin_118, true), "onModifySpeciesPriority": 2, "onModifySpecies": JSFunction.new(PSRulesets._flippedmod_onModifySpecies_119, true)},
	"scalemonsmod": {"effectType": "Rule", "name": "Scalemons Mod", "desc": "Scales Pokemon's stats, barring HP, to give them a BST as close to 600 as possible", "onBegin": JSFunction.new(PSRulesets._scalemonsmod_onBegin_120, true), "onModifySpeciesPriority": 1, "onModifySpecies": JSFunction.new(PSRulesets._scalemonsmod_onModifySpecies_121, true)},
	"teamtypepreview": {"effectType": "Rule", "name": "Team Type Preview", "desc": "Allows players to see the Pokemon on their opponent's team and those Pokemon's types before selecting their lead Pokemon", "onTeamPreview": JSFunction.new(PSRulesets._teamtypepreview_onTeamPreview_122, true)},
	"openteamsheets": {"effectType": "Rule", "name": "Open Team Sheets", "desc": "Allows players to see each other's Pokemon and all non-stat information about them, before selecting their lead Pokemon", "mutuallyExclusiveWith": "forceopenteamsheets", "onValidateRule": JSFunction.new(PSRulesets._openteamsheets_onValidateRule_123, true), "onTeamPreview": JSFunction.new(PSRulesets._openteamsheets_onTeamPreview_124, true), "onBattleStart": JSFunction.new(PSRulesets._openteamsheets_onBattleStart_125, true)},
	"forceopenteamsheets": {"effectType": "Rule", "name": "Force Open Team Sheets", "desc": "Allows players to see each other's Pokemon and all non-stat information about them, before selecting their lead Pokemon", "mutuallyExclusiveWith": "openteamsheets", "onValidateRule": JSFunction.new(PSRulesets._forceopenteamsheets_onValidateRule_126, true), "onTeamPreview": JSFunction.new(PSRulesets._forceopenteamsheets_onTeamPreview_127, true)},
	"aaarestrictedabilities": {"effectType": "ValidatorRule", "name": "AAA Restricted Abilities", "desc": "Allows validation for AAA formats to use restricted Abilities instead of banned ones", "onValidateSet": JSFunction.new(PSRulesets._aaarestrictedabilities_onValidateSet_128, true)},
	"eventmovesclause": {"effectType": "ValidatorRule", "name": "Event Moves Clause", "desc": "Bans moves only obtainable through events", "onBegin": JSFunction.new(PSRulesets._eventmovesclause_onBegin_129, true), "onValidateSet": JSFunction.new(PSRulesets._eventmovesclause_onValidateSet_130, true)},
	"pickedteamsize": {"effectType": "Rule", "name": "Picked Team Size", "desc": "Team size (number of Pokemon) that can be brought out of Team Preview", "hasValue": "positive-integer"},
	"minteamsize": {"effectType": "ValidatorRule", "name": "Min Team Size", "desc": "Minimum team size (number of Pokemon) that can be brought into Team Preview (or into the battle, in formats without Team Preview)", "hasValue": "positive-integer"},
	"evlimit": {"effectType": "ValidatorRule", "name": "EV Limit", "desc": "Maximum total EVs on each Pokemon", "hasValue": "integer"},
	"maxteamsize": {"effectType": "ValidatorRule", "name": "Max Team Size", "desc": "Maximum team size (number of Pokemon) that can be brought into Team Preview (or into the battle, in formats without Team Preview)", "hasValue": "positive-integer"},
	"maxmovecount": {"effectType": "ValidatorRule", "name": "Max Move Count", "desc": "Max number of moves allowed on a single Pokemon (defaults to 4 in a normal game)", "hasValue": "positive-integer"},
	"maxtotallevel": {"effectType": "Rule", "name": "Max Total Level", "desc": "Teams are restricted to a total maximum Level limit and Pokemon are restricted to a set range of Levels", "hasValue": "positive-integer", "onValidateTeam": JSFunction.new(PSRulesets._maxtotallevel_onValidateTeam_131, true), "onValidateRule": JSFunction.new(PSRulesets._maxtotallevel_onValidateRule_132, true), "onChooseTeam": JSFunction.new(PSRulesets._maxtotallevel_onChooseTeam_133, true)},
	"minlevel": {"effectType": "ValidatorRule", "name": "Min Level", "desc": "Minimum level of brought Pokemon", "hasValue": "positive-integer"},
	"maxlevel": {"effectType": "ValidatorRule", "name": "Max Level", "desc": "Maximum level of brought Pokemon (if you're using both this and Adjust Level, this will control what level moves you have access to)", "hasValue": "positive-integer"},
	"defaultlevel": {"effectType": "ValidatorRule", "name": "Default Level", "desc": "Default level of brought Pokemon (normally should be equal to Max Level, except Custom Games have a very high max level but still default to 100)", "hasValue": "positive-integer"},
	"adjustlevel": {"effectType": "ValidatorRule", "name": "Adjust Level", "desc": "All Pokemon will be set to exactly this level (but unlike Max Level and Min Level, it will still be able to learn moves from above this level) (when using this, Max Level is the level of the Pokemon before it's level-adjusted down)", "hasValue": "positive-integer", "mutuallyExclusiveWith": "adjustleveldown"},
	"adjustleveldown": {"effectType": "ValidatorRule", "name": "Adjust Level Down", "desc": "Any Pokemon above this level will be set to this level (but unlike Max Level, it will still be able to learn moves from above this level)", "hasValue": "positive-integer", "mutuallyExclusiveWith": "adjustlevel"},
	"stadiumitemsclause": {"effectType": "ValidatorRule", "name": "Stadium Items Clause", "desc": "Bans items that are not usable in Pok&eacute;mon Stadium 2", "banlist": ["Fast Ball", "Friend Ball", "Great Ball", "Heavy Ball", "Level Ball", "Love Ball", "Lure Ball", "Master Ball", "Moon Ball", "Park Ball", "Poke Ball", "Safari Ball", "Ultra Ball", "Fire Stone", "Leaf Stone", "Moon Stone", "Sun Stone", "Thunder Stone", "Upgrade", "Water Stone", "Mail"]},
	"nc2000movelegality": {"effectType": "ValidatorRule", "name": "NC 2000 Move Legality", "desc": "Prevents Pokemon from having moves that would only be obtainable in Pok&eacute;mon Crystal"},
	"aptclause": {"effectType": "ValidatorRule", "name": "APT Clause", "desc": "Bans the combination of Agility and partial trapping moves like Wrap", "banlist": ["Agility + Wrap", "Agility + Fire Spin", "Agility + Bind", "Agility + Clamp"]},
	"nc1997movelegality": {"effectType": "ValidatorRule", "name": "NC 1997 Move Legality", "desc": "Bans move combinations on Pokemon that weren't legal in NC 1997"},
	"stadiumpokecuprentals": {"effectType": "ValidatorRule", "name": "Stadium Poke Cup Rentals", "desc": "Enforces Stadium Pok&eacute; Cup Rentals legality"},
	"noswitching": {"effectType": "Rule", "name": "No Switching", "desc": "Traps all Pokemon (cannot switch naturally, but can as the effect of an item, move, or Ability).", "onBegin": JSFunction.new(PSRulesets._noswitching_onBegin_134, true), "onTrapPokemon": JSFunction.new(PSRulesets._noswitching_onTrapPokemon_135, true)},
	"guaranteedsecondarymod": {"effectType": "Rule", "name": "Guaranteed Secondary Mod", "desc": "Sets the secondary effect chances of moves to 100% (Tri Attack and Dire Claw set a random status; Poison Touch is not a real secondary and remains at 30%).", "onModifyMove": JSFunction.new(PSRulesets._guaranteedsecondarymod_onModifyMove_136, true)},
	"chimera1v1rule": {"effectType": "Rule", "name": "Chimera 1v1 Rule", "desc": "Merges a team of six into a single Pokemon depending on the order chosen at Team Preview: It gains the typing of the first, item of the second, Ability of the third, stats of the fourth, the first two moves of the fifth, and the last two moves of the sixth", "ruleset": ["Team Preview", "Picked Team Size = 6"], "onValidateSet": JSFunction.new(PSRulesets._chimera1v1rule_onValidateSet_137, true), "onValidateRule": JSFunction.new(PSRulesets._chimera1v1rule_onValidateRule_138, true), "onBeforeSwitchIn": JSFunction.new(PSRulesets._chimera1v1rule_onBeforeSwitchIn_139, true)},
	"bonustypemod": {"name": "Bonus Type Mod", "effectType": "Rule", "desc": "Pokemon have their Tera Type added onto their current ones.", "onBegin": JSFunction.new(PSRulesets._bonustypemod_onBegin_140, true), "onModifySpeciesPriority": 1, "onModifySpecies": JSFunction.new(PSRulesets._bonustypemod_onModifySpecies_141, true), "onSwitchIn": JSFunction.new(PSRulesets._bonustypemod_onSwitchIn_142, true), "onAfterMega": JSFunction.new(PSRulesets._bonustypemod_onAfterMega_143, true)},
	"firstbloodrule": {"effectType": "Rule", "name": "First Blood Rule", "desc": "The first team to have a Pokemon faint loses.", "onBegin": JSFunction.new(PSRulesets._firstbloodrule_onBegin_144, true), "onFaint": JSFunction.new(PSRulesets._firstbloodrule_onFaint_145, true)},
	"tiershiftmod": {"effectType": "Rule", "name": "Tier Shift Mod", "desc": "Pokemon below OU get their stats, excluding HP, boosted. UU/RUBL get +15, RU/NUBL get +20, NU/PUBL get +25, and PU or lower get +30.", "ruleset": ["Overflow Stat Mod"], "onBegin": JSFunction.new(PSRulesets._tiershiftmod_onBegin_146, true), "onModifySpecies": JSFunction.new(PSRulesets._tiershiftmod_onModifySpecies_147, true)},
	"revelationmonsmod": {"effectType": "Rule", "name": "Revelationmons Mod", "desc": "The moves in the first slot(s) of a Pokemon's set have their types changed to match the Pokemon's type(s).", "onBegin": JSFunction.new(PSRulesets._revelationmonsmod_onBegin_148, true), "onValidateSet": JSFunction.new(PSRulesets._revelationmonsmod_onValidateSet_149, true), "onModifyMove": JSFunction.new(PSRulesets._revelationmonsmod_onModifyMove_150, true)},
	"reevolutionmod": {"effectType": "Rule", "name": "Re-Evolution Mod", "desc": "Pokemon gain the stat changes they would gain from evolving again", "onBegin": JSFunction.new(PSRulesets._reevolutionmod_onBegin_151, true), "onModifySpecies": JSFunction.new(PSRulesets._reevolutionmod_onModifySpecies_152, true)},
	"brokenrecordmod": {"effectType": "Rule", "name": "Broken Record Mod", "desc": "Pokemon can hold a TR to use that move in battle.", "onValidateSet": JSFunction.new(PSRulesets._brokenrecordmod_onValidateSet_153, true), "onValidateTeam": JSFunction.new(PSRulesets._brokenrecordmod_onValidateTeam_154, true), "onTakeItem": JSFunction.new(PSRulesets._brokenrecordmod_onTakeItem_155, true), "onModifyMove": JSFunction.new(PSRulesets._brokenrecordmod_onModifyMove_156, true), "onBegin": JSFunction.new(PSRulesets._brokenrecordmod_onBegin_157, true)},
	"forceofthefallenmod": {"effectType": "Rule", "name": "Force of the Fallen Mod", "desc": "Pokemon pass the move in their last moveslot to their allies when they are KOed.", "onValidateSet": JSFunction.new(PSRulesets._forceofthefallenmod_onValidateSet_158, true), "onBegin": JSFunction.new(PSRulesets._forceofthefallenmod_onBegin_159, true), "onFaint": JSFunction.new(PSRulesets._forceofthefallenmod_onFaint_160, true)},
	"categoryswapmod": {"effectType": "Rule", "name": "Category Swap Mod", "desc": "All physical moves become special, and all special moves become physical.", "onBegin": JSFunction.new(PSRulesets._categoryswapmod_onBegin_161, true), "onModifyMove": JSFunction.new(PSRulesets._categoryswapmod_onModifyMove_162, true)},
	"godlygiftmod": {"effectType": "Rule", "name": "Godly Gift Mod", "desc": "Each Pokemon receives one base stat from a God (Restricted Pokemon) depending on its position in the team. If there is no restricted Pokemon, it uses the Pokemon in the first slot", "onValidateTeam": JSFunction.new(PSRulesets._godlygiftmod_onValidateTeam_163, true), "onModifySpeciesPriority": 3, "onModifySpecies": JSFunction.new(PSRulesets._godlygiftmod_onModifySpecies_164, true)},
	"voltturnmayhemmod": {"effectType": "Rule", "name": "VoltTurn Mayhem Mod", "desc": "Every move that targets a foe causes the user to switch out after use.", "onBegin": JSFunction.new(PSRulesets._voltturnmayhemmod_onBegin_165, true), "onModifyMove": JSFunction.new(PSRulesets._voltturnmayhemmod_onModifyMove_166, true)},
	"convergencelegality": {"effectType": "ValidatorRule", "name": "Convergence Legality", "desc": "Allows all Pokemon that have identical types to share moves and abilities.", "onValidateSet": JSFunction.new(PSRulesets._convergencelegality_onValidateSet_167, true), "checkCanLearn": JSFunction.new(PSRulesets._convergencelegality_checkCanLearn_168, true)},
	"hackmonsformelegality": {"effectType": "ValidatorRule", "name": "Hackmons Forme Legality", "desc": "Enforces proper forme legality for hackmons-based metagames.", "banlist": ["CAP", "Future"], "onChangeSet": JSFunction.new(PSRulesets._hackmonsformelegality_onChangeSet_169, true)},
	"speciesrevealclause": {"effectType": "Rule", "name": "Species Reveal Clause", "desc": "Reveals a Pokemon's true species in hackmons-based metagames", "onBegin": JSFunction.new(PSRulesets._speciesrevealclause_onBegin_170, true)},
	"franticfusionsmod": {"effectType": "Rule", "name": "Frantic Fusions Mod", "desc": "Pokemon nicknamed after another Pokemon get their stats buffed by 1/4 of that Pokemon's stats, barring HP, and access to their abilities.", "onBegin": JSFunction.new(PSRulesets._franticfusionsmod_onBegin_171, true), "onValidateSet": JSFunction.new(PSRulesets._franticfusionsmod_onValidateSet_172, true), "onValidateTeam": JSFunction.new(PSRulesets._franticfusionsmod_onValidateTeam_173, true), "onModifySpecies": JSFunction.new(PSRulesets._franticfusionsmod_onModifySpecies_174, true)},
	"proteanpalacemod": {"effectType": "Rule", "name": "Protean Palace Mod", "desc": "Pokemon become the type of the move they use.", "onBegin": JSFunction.new(PSRulesets._proteanpalacemod_onBegin_175, true), "onPrepareHit": JSFunction.new(PSRulesets._proteanpalacemod_onPrepareHit_176, true)},
	"bestof": {"effectType": "ValidatorRule", "name": "Best Of", "desc": "Allows players to define a best-of series where the winner of the series is the winner of the majority of games", "hasValue": "positive-integer", "onValidateRule": JSFunction.new(PSRulesets._bestof_onValidateRule_177, true)},
	"illusionlevelmod": {"effectType": "Rule", "name": "Illusion Level Mod", "desc": "Changes the Illusion Ability to disguise the Pokemon's level instead of leaking it.", "onBegin": JSFunction.new(PSRulesets._illusionlevelmod_onBegin_178, true)},
	"allowedpokemoves": {"effectType": "ValidatorRule", "name": "Allowed Pokemoves", "desc": "Allows players to define the amount of Pokemoves allowed per set", "hasValue": "positive-integer", "onValidateRule": JSFunction.new(PSRulesets._allowedpokemoves_onValidateRule_179, true)},
	"uniquepokemoves": {"effectType": "ValidatorRule", "name": "Unique Pokemoves", "desc": "Allows players to define how many times a Pokemon can be used as a Pokemove per team", "hasValue": "positive-integer", "onValidateRule": JSFunction.new(PSRulesets._uniquepokemoves_onValidateRule_180, true), "onValidateTeam": JSFunction.new(PSRulesets._uniquepokemoves_onValidateTeam_181, true)},
	"ferventimpersonationmod": {"effectType": "Rule", "name": "Fervent Impersonation Mod", "desc": "Nickname a Pokemon after another Pokemon that it shares a moveset with, and it will transform into the Pokemon it's nicknamed after once it drops to or below 50% health.", "onValidateTeam": JSFunction.new(PSRulesets._ferventimpersonationmod_onValidateTeam_182, true), "onValidateSet": JSFunction.new(PSRulesets._ferventimpersonationmod_onValidateSet_183, true), "checkCanLearn": JSFunction.new(PSRulesets._ferventimpersonationmod_checkCanLearn_184, true), "onResidualOrder": 29, "onResidual": JSFunction.new(PSRulesets._ferventimpersonationmod_onResidual_185, true)},
	"twisteddimensionmod": {"effectType": "Rule", "name": "Twisted Dimension Mod", "desc": "The effects of Trick Room are always active, using Trick Room reverts the field to normal for 5 turns."},
	"mixandmegaoldaggronite": {"effectType": "Rule", "name": "Mix and Mega Old Aggronite", "desc": "Causes Aggronite to no longer give the Steel type in Mix and Mega."},
	"badnboostedmod": {"effectType": "Rule", "name": "Bad 'n Boosted Mod", "desc": "All of a Pokemon's base stats below 70 are doubled", "onBegin": JSFunction.new(PSRulesets._badnboostedmod_onBegin_186, true), "onModifySpeciesPriority": 2, "onModifySpecies": JSFunction.new(PSRulesets._badnboostedmod_onModifySpecies_187, true)},
	"datapreview": {"effectType": "Rule", "name": "Data Preview", "desc": "When a new Pokemon switches in for the first time, information about its types, stats and Abilities is displayed to both players.", "onSwitchIn": JSFunction.new(PSRulesets._datapreview_onSwitchIn_188, true), "onDamagingHit": JSFunction.new(PSRulesets._datapreview_onDamagingHit_189, true)},
	"rebalancelevels": {"effectType": "Rule", "name": "Rebalance Levels", "desc": "Automatically rebalances each Pokemon's level if an added rule modifies its base stats in a way that only depends on its species", "onBegin": JSFunction.new(PSRulesets._rebalancelevels_onBegin_190, true), "onValidateRule": JSFunction.new(PSRulesets._rebalancelevels_onValidateRule_191, true)},
}

static func _limittworestricted_onValidateTeam_1(battle: Variant, team: Variant = null) -> Variant:
	var restrictedSpecies: Variant = []
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if JS.getp(battle, "ruleTable").isRestrictedSpecies(species):
			restrictedSpecies.append(JS.getp(species, "name"))
	if (restrictedSpecies.size() > 2):
		return [("You can only use up to two restricted Pokemon (you have: " + JS.join(restrictedSpecies, ", ") + ")")]
	return null

static func _limitonerestricted_onValidateTeam_2(battle: Variant, team: Variant = null) -> Variant:
	var restrictedSpecies: Variant = []
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if JS.getp(battle, "ruleTable").isRestrictedSpecies(species):
			restrictedSpecies.append(JS.getp(species, "name"))
	if (restrictedSpecies.size() > 1):
		return [("You can only use one restricted Pokemon (you have: " + JS.join(restrictedSpecies, ", ") + ")")]
	return null

static func _natdexmod_onValidateSet_3(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	if (JS.getp(species, "natDexTier") == "Illegal"):
		if JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+pokemon:" + JS.string(JS.getp(species, "id")))]):
			return null
		return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + " does not exist in the National Dex.")]
	var requireObtainable: Variant = JS.call_method(JS.getp(battle, "ruleTable"), "has", ["obtainable"])
	if requireObtainable:
		if (JS.getp(species, "natDexTier") == "Unreleased"):
			var basePokemon: Variant = JS.call_method(battle, "toID", [JS.getp(species, "baseSpecies")])
			if ((JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+pokemon:" + JS.string(JS.getp(species, "id")))])) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+basepokemon:" + JS.string(basePokemon))]))):
				return null
			return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + " does not exist in the National Dex.")]
		var _it1: Variant = JS.getp(set_, "moves")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var moveid: Variant = _it1[_i2]
			_i2 += 1
			var move: Variant = JS.getp(battle, "dex").moves.get_(moveid)
			if ((((JS.seq(JS.getp(move, "isNonstandard"), "Unobtainable")) and (JS.seq(JS.getp(move, "gen"), JS.getp(battle, "dex").gen)))) or (JS.seq(JS.getp(move, "id"), "lightofruin"))):
				if JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+move:" + JS.string(JS.getp(move, "id")))]):
					continue
				var problem: Variant = (JS.getp(set_, "name") + "'s move " + JS.getp(move, "name") + " does not exist in the National Dex.")
				if JS.call_method(JS.getp(battle, "ruleTable"), "has", ["omunobtainablemoves"]):
					var _t3: Variant = JS.call_method(battle, "getValidationSpecies", [set_])
					var outOfBattleSpecies: Variant = JS.getp(_t3, "outOfBattleSpecies")
					if not (JS.call_method(battle, "omCheckCanLearn", [move, outOfBattleSpecies, JS.call_method(battle, "allSources", [outOfBattleSpecies]), set_, problem])):
						continue
				return [problem]
	if not (JS.getp(set_, "item")):
		return null
	var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
	var gen: Variant = JS.getp(battle, "dex").gen
	while ((JS.getp(item, "isNonstandard")) and ((gen >= 7))):
		item = JS.getp(battle, "dex").forGen(gen).items.get_(JS.getp(item, "id"))
		gen = gen - 1
	if ((requireObtainable) and (JS.getp(item, "isNonstandard"))):
		if JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+item:" + JS.string(JS.getp(item, "id")))]):
			return null
		return [(JS.getp(set_, "name") + "'s item " + JS.getp(item, "name") + " does not exist in Gen " + JS.string(JS.getp(battle, "dex").gen) + ".")]
	return null

static func _natdexmod_onBegin_4(battle: Variant) -> Variant:
	var _it1: Variant = battle.getAllPokemon()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if ((((JS.getp(pokemon.species, "isMega")) or (JS.getp(pokemon.species, "isPrimal")))) or ((JS.getp(pokemon.species, "forme") == "Ultra"))):
			pokemon.canTerastallize = JS.NULL
	return null

static func _obtainable_onValidateTeam_5(battle: Variant, team: Variant = null, format: Variant = null) -> Variant:
	var kyuremCount: Variant = 0
	var necrozmaDMCount: Variant = 0
	var necrozmaDWCount: Variant = 0
	var calyrexCount: Variant = 0
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		if (((JS.getp(set_, "species") == "Kyurem-White")) or ((JS.getp(set_, "species") == "Kyurem-Black"))):
			if (kyuremCount > 0):
				return ["You cannot have more than one Kyurem-Black/Kyurem-White.", "(It's untradeable and you can only make one with the DNA Splicers.)"]
			kyuremCount = kyuremCount + 1
		if (JS.getp(set_, "species") == "Necrozma-Dusk-Mane"):
			if (necrozmaDMCount > 0):
				return ["You cannot have more than one Necrozma-Dusk-Mane", "(It's untradeable and you can only make one with the N-Solarizer.)"]
			necrozmaDMCount = necrozmaDMCount + 1
		if (JS.getp(set_, "species") == "Necrozma-Dawn-Wings"):
			if (necrozmaDWCount > 0):
				return ["You cannot have more than one Necrozma-Dawn-Wings", "(It's untradeable and you can only make one with the N-Lunarizer.)"]
			necrozmaDWCount = necrozmaDWCount + 1
		if (((JS.getp(set_, "species") == "Calyrex-Ice")) or ((JS.getp(set_, "species") == "Calyrex-Shadow"))):
			if (calyrexCount > 0):
				return ["You cannot have more than one Calyrex-Ice/Calyrex-Shadow.", "(It's untradeable and you can only make one with the Reins of Unity.)"]
			calyrexCount = calyrexCount + 1
	return []

static func _obtainablemisc_onChangeSet_6(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	if JS.truthy(JS.getp(set_, "moves")):
		var hasMove: Variant = {}
		var _it1: Variant = JS.getp(set_, "moves")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var moveId: Variant = _it1[_i2]
			_i2 += 1
			var move: Variant = JS.getp(battle, "dex").moves.get_(moveId)
			var moveid: Variant = JS.getp(move, "id")
			if JS.getp(hasMove, moveid):
				return [(JS.getp(species, "baseSpecies") + " has multiple copies of " + JS.getp(move, "name") + ".")]
			if JS.truthy(moveid):
				JS.setp(hasMove, moveid, true)
	return null

static func _hoennpokedex_onValidateSet_7(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var hoennDex: Variant = ["Abra", "Absol", "Aggron", "Alakazam", "Altaria", "Anorith", "Armaldo", "Aron", "Azumarill", "Azurill", "Bagon", "Baltoy", "Banette", "Barboach", "Beautifly", "Beldum", "Bellossom", "Blaziken", "Breloom", "Budew", "Cacnea", "Cacturne", "Camerupt", "Carvanha", "Cascoon", "Castform", "Chimecho", "Chinchou", "Chingling", "Clamperl", "Claydol", "Combusken", "Corphish", "Corsola", "Cradily", "Crawdaunt", "Crobat", "Delcatty", "Dodrio", "Doduo", "Donphan", "Dusclops", "Dusknoir", "Duskull", "Dustox", "Electrike", "Electrode", "Exploud", "Feebas", "Flygon", "Froslass", "Gallade", "Gardevoir", "Geodude", "Girafarig", "Glalie", "Gloom", "Golbat", "Goldeen", "Golduck", "Golem", "Gorebyss", "Graveler", "Grimer", "Grovyle", "Grumpig", "Gulpin", "Gyarados", "Hariyama", "Heracross", "Horsea", "Huntail", "Igglybuff", "Illumise", "Jigglypuff", "Kadabra", "Kecleon", "Kingdra", "Kirlia", "Koffing", "Lairon", "Lanturn", "Latias", "Latios", "Lileep", "Linoone", "Lombre", "Lotad", "Loudred", "Ludicolo", "Lunatone", "Luvdisc", "Machamp", "Machoke", "Machop", "Magcargo", "Magikarp", "Magnemite", "Magneton", "Magnezone", "Makuhita", "Manectric", "Marill", "Marshtomp", "Masquerain", "Mawile", "Medicham", "Meditite", "Metagross", "Metang", "Mightyena", "Milotic", "Minun", "Mudkip", "Muk", "Natu", "Nincada", "Ninetales", "Ninjask", "Nosepass", "Numel", "Nuzleaf", "Oddish", "Pelipper", "Phanpy", "Pichu", "Pikachu", "Pinsir", "Plusle", "Poochyena", "Probopass", "Psyduck", "Raichu", "Ralts", "Regice", "Regirock", "Registeel", "Relicanth", "Rhydon", "Rhyhorn", "Rhyperior", "Roselia", "Roserade", "Sableye", "Salamence", "Sandshrew", "Sandslash", "Sceptile", "Seadra", "Seaking", "Sealeo", "Seedot", "Seviper", "Sharpedo", "Shedinja", "Shelgon", "Shiftry", "Shroomish", "Shuppet", "Silcoon", "Skarmory", "Skitty", "Slaking", "Slakoth", "Slugma", "Snorunt", "Solrock", "Spheal", "Spinda", "Spoink", "Starmie", "Staryu", "Surskit", "Swablu", "Swalot", "Swampert", "Swellow", "Taillow", "Tentacool", "Tentacruel", "Torchic", "Torkoal", "Trapinch", "Treecko", "Tropius", "Vibrava", "Vigoroth", "Vileplume", "Volbeat", "Voltorb", "Vulpix", "Wailmer", "Wailord", "Walrein", "Weezing", "Whiscash", "Whismur", "Wigglytuff", "Wingull", "Wobbuffet", "Wurmple", "Wynaut", "Xatu", "Zangoose", "Zigzagoon", "Zubat"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((not (JS.includes(hoennDex, JS.getp(species, "baseSpecies")))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Hoenn Pokédex.")]
	return null

static func _sinnohpokedex_onValidateSet_8(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var sinnohDex: Variant = ["Turtwig", "Grotle", "Torterra", "Chimchar", "Monferno", "Infernape", "Piplup", "Prinplup", "Empoleon", "Starly", "Staravia", "Staraptor", "Bidoof", "Bibarel", "Kricketot", "Kricketune", "Shinx", "Luxio", "Luxray", "Abra", "Kadabra", "Alakazam", "Magikarp", "Gyarados", "Budew", "Roselia", "Roserade", "Zubat", "Golbat", "Crobat", "Geodude", "Graveler", "Golem", "Onix", "Steelix", "Cranidos", "Rampardos", "Shieldon", "Bastiodon", "Machop", "Machoke", "Machamp", "Psyduck", "Golduck", "Burmy", "Wormadam", "Mothim", "Wurmple", "Silcoon", "Beautifly", "Cascoon", "Dustox", "Combee", "Vespiquen", "Pachirisu", "Buizel", "Floatzel", "Cherubi", "Cherrim", "Shellos", "Gastrodon", "Heracross", "Aipom", "Ambipom", "Drifloon", "Drifblim", "Buneary", "Lopunny", "Gastly", "Haunter", "Gengar", "Misdreavus", "Mismagius", "Murkrow", "Honchkrow", "Glameow", "Purugly", "Goldeen", "Seaking", "Barboach", "Whiscash", "Chingling", "Chimecho", "Stunky", "Skuntank", "Meditite", "Medicham", "Bronzor", "Bronzong", "Ponyta", "Rapidash", "Bonsly", "Sudowoodo", "Mime Jr.", "Mr. Mime", "Happiny", "Chansey", "Blissey", "Cleffa", "Clefairy", "Clefable", "Chatot", "Pichu", "Pikachu", "Raichu", "Hoothoot", "Noctowl", "Spiritomb", "Gible", "Gabite", "Garchomp", "Munchlax", "Snorlax", "Unown", "Riolu", "Lucario", "Wooper", "Quagsire", "Wingull", "Pelipper", "Girafarig", "Hippopotas", "Hippowdon", "Azurill", "Marill", "Azumarill", "Skorupi", "Drapion", "Croagunk", "Toxicroak", "Carnivine", "Remoraid", "Octillery", "Finneon", "Lumineon", "Tentacool", "Tentacruel", "Feebas", "Milotic", "Mantyke", "Mantine", "Snover", "Abomasnow", "Sneasel", "Weavile", "Uxie", "Mesprit", "Azelf", "Dialga", "Palkia", "Manaphy", "Rotom", "Gligar", "Gliscor", "Nosepass", "Probopass", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Lickitung", "Lickilicky", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Swablu", "Altaria", "Togepi", "Togetic", "Togekiss", "Houndour", "Houndoom", "Magnemite", "Magneton", "Magnezone", "Tangela", "Tangrowth", "Yanma", "Yanmega", "Tropius", "Rhyhorn", "Rhydon", "Rhyperior", "Duskull", "Dusclops", "Dusknoir", "Porygon", "Porygon2", "Porygon-Z", "Scyther", "Scizor", "Elekid", "Electabuzz", "Electivire", "Magby", "Magmar", "Magmortar", "Swinub", "Piloswine", "Mamoswine", "Snorunt", "Glalie", "Froslass", "Absol", "Giratina"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(sinnohDex, JS.getp(species, "baseSpecies")))) or ((JS.to_num(JS.getp(species, "gen")) > 4)))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "name") + " is not in the Sinnoh Pokédex.")]
	return null

static func _oldunovapokedex_onValidateSet_9(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	var isUnova: Variant = (((((((JS.to_num(JS.getp(species, "num")) >= 494)) and ((JS.to_num(JS.getp(species, "num")) <= 649)))) and (not (JS.includes(["Black", "White", "Therian", "Resolute"], JS.getp(species, "forme")))))) and ((JS.to_num(JS.getp(species, "gen")) <= 5)))
	if ((not (isUnova)) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Old Unova Pokédex.")]
	return null

static func _newunovapokedex_onValidateSet_10(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var unovaDex: Variant = ["Victini", "Snivy", "Servine", "Serperior", "Tepig", "Pignite", "Emboar", "Oshawott", "Dewott", "Samurott", "Patrat", "Watchog", "Purrloin", "Liepard", "Pidove", "Tranquill", "Unfezant", "Sewaddle", "Swadloon", "Leavanny", "Sunkern", "Sunflora", "Lillipup", "Herdier", "Stoutland", "Mareep", "Flaaffy", "Ampharos", "Psyduck", "Golduck", "Azurill", "Marill", "Azumarill", "Riolu", "Lucario", "Dunsparce", "Audino", "Pansage", "Simisage", "Pansear", "Simisear", "Panpour", "Simipour", "Venipede", "Whirlipede", "Scolipede", "Koffing", "Weezing", "Magnemite", "Magneton", "Magnezone", "Growlithe", "Arcanine", "Magby", "Magmar", "Magmortar", "Elekid", "Electabuzz", "Electivire", "Rattata", "Raticate", "Zubat", "Golbat", "Crobat", "Grimer", "Muk", "Woobat", "Swoobat", "Roggenrola", "Boldore", "Gigalith", "Onix", "Steelix", "Timburr", "Gurdurr", "Conkeldurr", "Drilbur", "Excadrill", "Skitty", "Delcatty", "Buneary", "Lopunny", "Cottonee", "Whimsicott", "Petilil", "Lilligant", "Munna", "Musharna", "Cleffa", "Clefairy", "Clefable", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Sandile", "Krokorok", "Krookodile", "Darumaka", "Darmanitan", "Basculin", "Trubbish", "Garbodor", "Minccino", "Cinccino", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Sandshrew", "Sandslash", "Dwebble", "Crustle", "Scraggy", "Scrafty", "Maractus", "Sigilyph", "Trapinch", "Vibrava", "Flygon", "Yamask", "Cofagrigus", "Tirtouga", "Carracosta", "Archen", "Archeops", "Klink", "Klang", "Klinklang", "Budew", "Roselia", "Roserade", "Gothita", "Gothorita", "Gothitelle", "Solosis", "Duosion", "Reuniclus", "Combee", "Vespiquen", "Emolga", "Heracross", "Pinsir", "Blitzle", "Zebstrika", "Buizel", "Floatzel", "Zorua", "Zoroark", "Ducklett", "Swanna", "Karrablast", "Escavalier", "Shelmet", "Accelgor", "Deerling", "Sawsbuck", "Foongus", "Amoonguss", "Castform", "Nosepass", "Probopass", "Aron", "Lairon", "Aggron", "Baltoy", "Claydol", "Larvesta", "Volcarona", "Joltik", "Galvantula", "Ferroseed", "Ferrothorn", "Tynamo", "Eelektrik", "Eelektross", "Frillish", "Jellicent", "Alomomola", "Axew", "Fraxure", "Haxorus", "Zangoose", "Seviper", "Elgyem", "Beheeyem", "Litwick", "Lampent", "Chandelure", "Heatmor", "Durant", "Cubchoo", "Beartic", "Cryogonal", "Tornadus", "Thundurus", "Landorus", "Skorupi", "Drapion", "Skarmory", "Numel", "Camerupt", "Spoink", "Grumpig", "Drifloon", "Drifblim", "Shuppet", "Banette", "Wingull", "Pelipper", "Lunatone", "Solrock", "Absol", "Tangela", "Tangrowth", "Mienfoo", "Mienshao", "Gligar", "Gliscor", "Pawniard", "Bisharp", "Cobalion", "Terrakion", "Virizion", "Tympole", "Palpitoad", "Seismitoad", "Stunfisk", "Shuckle", "Mantyke", "Mantine", "Remoraid", "Octillery", "Corsola", "Staryu", "Starmie", "Wailmer", "Wailord", "Lapras", "Spheal", "Sealeo", "Walrein", "Swablu", "Altaria", "Vulpix", "Ninetales", "Bronzor", "Bronzong", "Sneasel", "Weavile", "Delibird", "Vanillite", "Vanillish", "Vanilluxe", "Swinub", "Piloswine", "Mamoswine", "Ditto", "Beldum", "Metang", "Metagross", "Seel", "Dewgong", "Throh", "Sawk", "Bouffalant", "Druddigon", "Golett", "Golurk", "Deino", "Zweilous", "Hydreigon", "Slakoth", "Vigoroth", "Slaking", "Corphish", "Crawdaunt", "Igglybuff", "Jigglypuff", "Wigglytuff", "Lickitung", "Lickilicky", "Yanma", "Yanmega", "Tropius", "Carnivine", "Croagunk", "Toxicroak", "Larvitar", "Pupitar", "Tyranitar", "Reshiram", "Zekrom", "Kyurem", "Keldeo", "Meloetta", "Genesect"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	var isUnova: Variant = ((JS.includes(unovaDex, JS.getp(species, "baseSpecies"))) and ((JS.to_num(JS.getp(species, "gen")) <= 5)))
	if ((not (isUnova)) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the New Unova Pokédex.")]
	return null

static func _kalospokedex_onValidateSet_11(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var kalosDex: Variant = ["Chespin", "Quilladin", "Chesnaught", "Fennekin", "Braixen", "Delphox", "Froakie", "Frogadier", "Greninja", "Bunnelby", "Diggersby", "Zigzagoon", "Linoone", "Fletchling", "Fletchinder", "Talonflame", "Pidgey", "Pidgeotto", "Pidgeot", "Scatterbug", "Spewpa", "Vivillon", "Caterpie", "Metapod", "Butterfree", "Weedle", "Kakuna", "Beedrill", "Pansage", "Simisage", "Pansear", "Simisear", "Panpour", "Simipour", "Pichu", "Pikachu", "Raichu", "Bidoof", "Bibarel", "Dunsparce", "Azurill", "Marill", "Azumarill", "Burmy", "Wormadam", "Mothim", "Surskit", "Masquerain", "Magikarp", "Gyarados", "Corphish", "Crawdaunt", "Goldeen", "Seaking", "Carvanha", "Sharpedo", "Litleo", "Pyroar", "Psyduck", "Golduck", "Farfetch’d", "Riolu", "Lucario", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Flabébé", "Floette", "Florges", "Budew", "Roselia", "Roserade", "Ledyba", "Ledian", "Combee", "Vespiquen", "Skitty", "Delcatty", "Bulbasaur", "Ivysaur", "Venusaur", "Charmander", "Charmeleon", "Charizard", "Squirtle", "Wartortle", "Blastoise", "Skiddo", "Gogoat", "Pancham", "Pangoro", "Furfrou", "Doduo", "Dodrio", "Plusle", "Minun", "Gulpin", "Swalot", "Scraggy", "Scrafty", "Abra", "Kadabra", "Alakazam", "Oddish", "Gloom", "Vileplume", "Bellossom", "Sentret", "Furret", "Nincada", "Ninjask", "Shedinja", "Espurr", "Meowstic", "Kecleon", "Honedge", "Doublade", "Aegislash", "Venipede", "Whirlipede", "Scolipede", "Audino", "Smeargle", "Croagunk", "Toxicroak", "Ducklett", "Swanna", "Spritzee", "Aromatisse", "Swirlix", "Slurpuff", "Volbeat", "Illumise", "Hoppip", "Skiploom", "Jumpluff", "Munchlax", "Snorlax", "Whismur", "Loudred", "Exploud", "Meditite", "Medicham", "Zubat", "Golbat", "Crobat", "Axew", "Fraxure", "Haxorus", "Diancie", "Hoopa", "Volcanion", "Drifloon", "Drifblim", "Mienfoo", "Mienshao", "Zangoose", "Seviper", "Spoink", "Grumpig", "Absol", "Inkay", "Malamar", "Lunatone", "Solrock", "Bagon", "Shelgon", "Salamence", "Wingull", "Pelipper", "Taillow", "Swellow", "Binacle", "Barbaracle", "Dwebble", "Crustle", "Tentacool", "Tentacruel", "Wailmer", "Wailord", "Luvdisc", "Skrelp", "Dragalge", "Clauncher", "Clawitzer", "Staryu", "Starmie", "Shellder", "Cloyster", "Qwilfish", "Horsea", "Seadra", "Kingdra", "Relicanth", "Sandile", "Krokorok", "Krookodile", "Helioptile", "Heliolisk", "Hippopotas", "Hippowdon", "Rhyhorn", "Rhydon", "Rhyperior", "Onix", "Steelix", "Woobat", "Swoobat", "Machop", "Machoke", "Machamp", "Cubone", "Marowak", "Kangaskhan", "Mawile", "Tyrunt", "Tyrantrum", "Amaura", "Aurorus", "Aerodactyl", "Ferroseed", "Ferrothorn", "Snubbull", "Granbull", "Electrike", "Manectric", "Houndour", "Houndoom", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Sylveon", "Emolga", "Yanma", "Yanmega", "Hawlucha", "Sigilyph", "Golett", "Golurk", "Nosepass", "Probopass", "Makuhita", "Hariyama", "Throh", "Sawk", "Starly", "Staravia", "Staraptor", "Stunky", "Skuntank", "Nidoran-F", "Nidorina", "Nidoqueen", "Nidoran-M", "Nidorino", "Nidoking", "Dedenne", "Chingling", "Chimecho", "Mime Jr.", "Mr. Mime", "Solosis", "Duosion", "Reuniclus", "Wynaut", "Wobbuffet", "Roggenrola", "Boldore", "Gigalith", "Sableye", "Carbink", "Tauros", "Miltank", "Mareep", "Flaaffy", "Ampharos", "Pinsir", "Heracross", "Pachirisu", "Slowpoke", "Slowbro", "Slowking", "Exeggcute", "Exeggutor", "Chatot", "Mantyke", "Mantine", "Clamperl", "Huntail", "Gorebyss", "Remoraid", "Octillery", "Corsola", "Chinchou", "Lanturn", "Alomomola", "Lapras", "Articuno", "Zapdos", "Moltres", "Diglett", "Dugtrio", "Trapinch", "Vibrava", "Flygon", "Gible", "Gabite", "Garchomp", "Geodude", "Graveler", "Golem", "Slugma", "Magcargo", "Shuckle", "Skorupi", "Drapion", "Wooper", "Quagsire", "Goomy", "Sliggoo", "Goodra", "Karrablast", "Escavalier", "Shelmet", "Accelgor", "Bellsprout", "Weepinbell", "Victreebel", "Carnivine", "Gastly", "Haunter", "Gengar", "Poliwag", "Poliwhirl", "Poliwrath", "Politoed", "Ekans", "Arbok", "Stunfisk", "Barboach", "Whiscash", "Purrloin", "Liepard", "Poochyena", "Mightyena", "Patrat", "Watchog", "Pawniard", "Bisharp", "Klefki", "Murkrow", "Honchkrow", "Foongus", "Amoonguss", "Lotad", "Lombre", "Ludicolo", "Buizel", "Floatzel", "Basculin", "Phantump", "Trevenant", "Pumpkaboo", "Gourgeist", "Litwick", "Lampent", "Chandelure", "Rotom", "Magnemite", "Magneton", "Magnezone", "Voltorb", "Electrode", "Trubbish", "Garbodor", "Swinub", "Piloswine", "Mamoswine", "Bergmite", "Avalugg", "Cubchoo", "Beartic", "Smoochum", "Jynx", "Vanillite", "Vanillish", "Vanilluxe", "Snover", "Abomasnow", "Delibird", "Sneasel", "Weavile", "Timburr", "Gurdurr", "Conkeldurr", "Torkoal", "Sandshrew", "Sandslash", "Aron", "Lairon", "Aggron", "Larvitar", "Pupitar", "Tyranitar", "Heatmor", "Durant", "Spinarak", "Ariados", "Spearow", "Fearow", "Cryogonal", "Skarmory", "Noibat", "Noivern", "Gligar", "Gliscor", "Hoothoot", "Noctowl", "Igglybuff", "Jigglypuff", "Wigglytuff", "Shuppet", "Banette", "Zorua", "Zoroark", "Gothita", "Gothorita", "Gothitelle", "Bonsly", "Sudowoodo", "Spinda", "Teddiursa", "Ursaring", "Lickitung", "Lickilicky", "Scyther", "Scizor", "Ditto", "Swablu", "Altaria", "Druddigon", "Deino", "Zweilous", "Hydreigon", "Dratini", "Dragonair", "Dragonite", "Xerneas", "Yveltal", "Zygarde", "Mewtwo"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(kalosDex, JS.getp(species, "baseSpecies")))) or ((JS.to_num(JS.getp(species, "gen")) > 6)))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "name") + " is not in the Kalos Pokédex.")]
	return null

static func _oldalolapokedex_onValidateSet_12(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var alolaDex: Variant = ["Rowlet", "Dartrix", "Decidueye", "Litten", "Torracat", "Incineroar", "Popplio", "Brionne", "Primarina", "Pikipek", "Trumbeak", "Toucannon", "Yungoos", "Gumshoos", "Rattata-Alola", "Raticate-Alola", "Caterpie", "Metapod", "Butterfree", "Ledyba", "Ledian", "Spinarak", "Ariados", "Pichu", "Pikachu", "Raichu-Alola", "Grubbin", "Charjabug", "Vikavolt", "Bonsly", "Sudowoodo", "Happiny", "Chansey", "Blissey", "Munchlax", "Snorlax", "Slowpoke", "Slowbro", "Slowking", "Wingull", "Pelipper", "Abra", "Kadabra", "Alakazam", "Meowth-Alola", "Persian-Alola", "Magnemite", "Magneton", "Magnezone", "Grimer-Alola", "Muk-Alola", "Growlithe", "Arcanine", "Drowzee", "Hypno", "Makuhita", "Hariyama", "Smeargle", "Crabrawler", "Crabominable", "Gastly", "Haunter", "Gengar", "Drifloon", "Drifblim", "Misdreavus", "Mismagius", "Zubat", "Golbat", "Crobat", "Diglett-Alola", "Dugtrio-Alola", "Spearow", "Fearow", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Mankey", "Primeape", "Delibird", "Oricorio", "Cutiefly", "Ribombee", "Petilil", "Lilligant", "Cottonee", "Whimsicott", "Psyduck", "Golduck", "Magikarp", "Gyarados", "Barboach", "Whiscash", "Machop", "Machoke", "Machamp", "Roggenrola", "Boldore", "Gigalith", "Carbink", "Sableye", "Rockruff", "Lycanroc", "Spinda", "Tentacool", "Tentacruel", "Finneon", "Lumineon", "Wishiwashi", "Luvdisc", "Corsola", "Mareanie", "Toxapex", "Shellder", "Cloyster", "Bagon", "Shelgon", "Salamence", "Lillipup", "Herdier", "Stoutland", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Sylveon", "Mudbray", "Mudsdale", "Igglybuff", "Jigglypuff", "Wigglytuff", "Tauros", "Miltank", "Surskit", "Masquerain", "Dewpider", "Araquanid", "Fomantis", "Lurantis", "Morelull", "Shiinotic", "Paras", "Parasect", "Poliwag", "Poliwhirl", "Poliwrath", "Politoed", "Goldeen", "Seaking", "Feebas", "Milotic", "Alomomola", "Fletchling", "Fletchinder", "Talonflame", "Salandit", "Salazzle", "Cubone", "Marowak-Alola", "Kangaskhan", "Magby", "Magmar", "Magmortar", "Stufful", "Bewear", "Bounsweet", "Steenee", "Tsareena", "Comfey", "Pinsir", "Oranguru", "Passimian", "Goomy", "Sliggoo", "Goodra", "Castform", "Wimpod", "Golisopod", "Staryu", "Starmie", "Sandygast", "Palossand", "Cranidos", "Rampardos", "Shieldon", "Bastiodon", "Archen", "Archeops", "Tirtouga", "Carracosta", "Phantump", "Trevenant", "Nosepass", "Probopass", "Pyukumuku", "Chinchou", "Lanturn", "Type: Null", "Silvally", "Zygarde", "Trubbish", "Garbodor", "Skarmory", "Ditto", "Cleffa", "Clefairy", "Clefable", "Minior", "Beldum", "Metang", "Metagross", "Porygon", "Porygon2", "Porygon-Z", "Pancham", "Pangoro", "Komala", "Torkoal", "Turtonator", "Togedemaru", "Elekid", "Electabuzz", "Electivire", "Geodude-Alola", "Graveler-Alola", "Golem-Alola", "Sandile", "Krokorok", "Krookodile", "Trapinch", "Vibrava", "Flygon", "Gible", "Gabite", "Garchomp", "Klefki", "Mimikyu", "Bruxish", "Drampa", "Absol", "Snorunt", "Glalie", "Froslass", "Sneasel", "Weavile", "Sandshrew-Alola", "Sandslash-Alola", "Vulpix-Alola", "Ninetales-Alola", "Vanillite", "Vanillish", "Vanilluxe", "Snubbull", "Granbull", "Shellos", "Gastrodon", "Relicanth", "Dhelmise", "Carvanha", "Sharpedo", "Wailmer", "Wailord", "Lapras", "Exeggcute", "Exeggutor-Alola", "Jangmo-o", "Hakamo-o", "Kommo-o", "Emolga", "Scyther", "Scizor", "Murkrow", "Honchkrow", "Riolu", "Lucario", "Dratini", "Dragonair", "Dragonite", "Aerodactyl", "Tapu Koko", "Tapu Lele", "Tapu Bulu", "Tapu Fini", "Cosmog", "Cosmoem", "Solgaleo", "Lunala", "Nihilego", "Buzzwole", "Pheromosa", "Xurkitree", "Celesteela", "Kartana", "Guzzlord", "Necrozma", "Magearna", "Marshadow"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(alolaDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(alolaDex, JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Old Alola Pokédex.")]
	return null

static func _newalolapokedex_onValidateSet_13(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var alolaDex: Variant = ["Rowlet", "Dartrix", "Decidueye", "Litten", "Torracat", "Incineroar", "Popplio", "Brionne", "Primarina", "Pikipek", "Trumbeak", "Toucannon", "Yungoos", "Gumshoos", "Rattata-Alola", "Raticate-Alola", "Caterpie", "Metapod", "Butterfree", "Ledyba", "Ledian", "Spinarak", "Ariados", "Buneary", "Lopunny", "Inkay", "Malamar", "Zorua", "Zoroark", "Furfrou", "Pichu", "Pikachu", "Raichu-Alola", "Grubbin", "Charjabug", "Vikavolt", "Bonsly", "Sudowoodo", "Happiny", "Chansey", "Blissey", "Munchlax", "Snorlax", "Slowpoke", "Slowbro", "Slowking", "Wingull", "Pelipper", "Abra", "Kadabra", "Alakazam", "Meowth-Alola", "Persian-Alola", "Magnemite", "Magneton", "Magnezone", "Grimer-Alola", "Muk-Alola", "Mime Jr.", "Mr. Mime", "Ekans", "Arbok", "Dunsparce", "Growlithe", "Arcanine", "Drowzee", "Hypno", "Makuhita", "Hariyama", "Smeargle", "Crabrawler", "Crabominable", "Gastly", "Haunter", "Gengar", "Drifloon", "Drifblim", "Murkrow", "Honchkrow", "Zubat", "Golbat", "Crobat", "Noibat", "Noivern", "Diglett-Alola", "Dugtrio-Alola", "Spearow", "Fearow", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Mankey", "Primeape", "Delibird", "Hawlucha", "Oricorio", "Cutiefly", "Ribombee", "Flabébé", "Floette", "Florges", "Petilil", "Lilligant", "Cottonee", "Whimsicott", "Psyduck", "Golduck", "Smoochum", "Jynx", "Magikarp", "Gyarados", "Barboach", "Whiscash", "Seel", "Dewgong", "Machop", "Machoke", "Machamp", "Roggenrola", "Boldore", "Gigalith", "Carbink", "Sableye", "Mawile", "Rockruff", "Lycanroc", "Spinda", "Tentacool", "Tentacruel", "Finneon", "Lumineon", "Wishiwashi", "Luvdisc", "Corsola", "Mareanie", "Toxapex", "Shellder", "Cloyster", "Clamperl", "Huntail", "Gorebyss", "Remoraid", "Octillery", "Mantyke", "Mantine", "Bagon", "Shelgon", "Salamence", "Lillipup", "Herdier", "Stoutland", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Sylveon", "Mareep", "Flaaffy", "Ampharos", "Mudbray", "Mudsdale", "Igglybuff", "Jigglypuff", "Wigglytuff", "Tauros", "Miltank", "Surskit", "Masquerain", "Dewpider", "Araquanid", "Fomantis", "Lurantis", "Morelull", "Shiinotic", "Paras", "Parasect", "Poliwag", "Poliwhirl", "Poliwrath", "Politoed", "Goldeen", "Seaking", "Basculin", "Feebas", "Milotic", "Alomomola", "Fletchling", "Fletchinder", "Talonflame", "Salandit", "Salazzle", "Cubone", "Marowak-Alola", "Kangaskhan", "Magby", "Magmar", "Magmortar", "Larvesta", "Volcarona", "Stufful", "Bewear", "Bounsweet", "Steenee", "Tsareena", "Comfey", "Pinsir", "Hoothoot", "Noctowl", "Kecleon", "Oranguru", "Passimian", "Goomy", "Sliggoo", "Goodra", "Castform", "Wimpod", "Golisopod", "Staryu", "Starmie", "Sandygast", "Palossand", "Omanyte", "Omastar", "Kabuto", "Kabutops", "Lileep", "Cradily", "Anorith", "Armaldo", "Cranidos", "Rampardos", "Shieldon", "Bastiodon", "Tirtouga", "Carracosta", "Archen", "Archeops", "Tyrunt", "Tyrantrum", "Amaura", "Aurorus", "Pupitar", "Larvitar", "Tyranitar", "Phantump", "Trevenant", "Natu", "Xatu", "Nosepass", "Probopass", "Pyukumuku", "Chinchou", "Lanturn", "Type: Null", "Silvally", "Poipole", "Naganadel", "Zygarde", "Trubbish", "Garbodor", "Minccino", "Cinccino", "Pineco", "Forretress", "Skarmory", "Ditto", "Cleffa", "Clefairy", "Clefable", "Elgyem", "Beheeyem", "Minior", "Beldum", "Metang", "Metagross", "Porygon", "Porygon2", "Porygon-Z", "Pancham", "Pangoro", "Komala", "Torkoal", "Turtonator", "Houndour", "Houndoom", "Dedenne", "Togedemaru", "Electrike", "Manectric", "Elekid", "Electabuzz", "Electivire", "Geodude-Alola", "Graveler-Alola", "Golem-Alola", "Sandile", "Krokorok", "Krookodile", "Trapinch", "Vibrava", "Flygon", "Gible", "Gabite", "Garchomp", "Baltoy", "Claydol", "Golett", "Golurk", "Klefki", "Mimikyu", "Shuppet", "Banette", "Frillish", "Jellicent", "Bruxish", "Drampa", "Absol", "Snorunt", "Glalie", "Froslass", "Sneasel", "Weavile", "Sandshrew-Alola", "Sandslash-Alola", "Vulpix-Alola", "Ninetales-Alola", "Vanillite", "Vanillish", "Vanilluxe", "Scraggy", "Scrafty", "Pawniard", "Bisharp", "Snubbull", "Granbull", "Shellos", "Gastrodon", "Relicanth", "Dhelmise", "Carvanha", "Sharpedo", "Skrelp", "Dragalge", "Clauncher", "Clawitzer", "Wailmer", "Wailord", "Lapras", "Tropius", "Exeggcute", "Exeggutor-Alola", "Corphish", "Crawdaunt", "Mienfoo", "Mienshao", "Jangmo-o", "Hakamo-o", "Kommo-o", "Emolga", "Scyther", "Scizor", "Heracross", "Aipom", "Ambipom", "Litleo", "Pyroar", "Misdreavus", "Mismagius", "Druddigon", "Lickitung", "Lickilicky", "Riolu", "Lucario", "Dratini", "Dragonair", "Dragonite", "Aerodactyl", "Tapu Koko", "Tapu Lele", "Tapu Bulu", "Tapu Fini", "Cosmog", "Cosmoem", "Solgaleo", "Lunala", "Nihilego", "Stakataka", "Blacephalon", "Buzzwole", "Pheromosa", "Xurkitree", "Celesteela", "Kartana", "Guzzlord", "Necrozma", "Magearna", "Marshadow", "Zeraora"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(alolaDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(alolaDex, JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the New Alola Pokédex.")]
	return null

static func _galarpokedex_onValidateSet_14(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var galarDex: Variant = ["Grookey", "Thwackey", "Rillaboom", "Scorbunny", "Raboot", "Cinderace", "Sobble", "Drizzile", "Inteleon", "Blipbug", "Dottler", "Orbeetle", "Caterpie", "Metapod", "Butterfree", "Grubbin", "Charjabug", "Vikavolt", "Hoothoot", "Noctowl", "Rookidee", "Corvisquire", "Corviknight", "Skwovet", "Greedent", "Pidove", "Tranquill", "Unfezant", "Nickit", "Thievul", "Zigzagoon", "Linoone", "Obstagoon", "Wooloo", "Dubwool", "Lotad", "Lombre", "Ludicolo", "Seedot", "Nuzleaf", "Shiftry", "Chewtle", "Drednaw", "Purrloin", "Liepard", "Yamper", "Boltund", "Bunnelby", "Diggersby", "Minccino", "Cinccino", "Bounsweet", "Steenee", "Tsareena", "Oddish", "Gloom", "Vileplume", "Bellossom", "Budew", "Roselia", "Roserade", "Wingull", "Pelipper", "Joltik", "Galvantula", "Electrike", "Manectric", "Vulpix", "Ninetales", "Growlithe", "Arcanine", "Vanillite", "Vanillish", "Vanilluxe", "Swinub", "Piloswine", "Mamoswine", "Delibird", "Snorunt", "Glalie", "Froslass", "Baltoy", "Claydol", "Mudbray", "Mudsdale", "Dwebble", "Crustle", "Golett", "Golurk", "Munna", "Musharna", "Natu", "Xatu", "Stufful", "Bewear", "Snover", "Abomasnow", "Krabby", "Kingler", "Wooper", "Quagsire", "Corphish", "Crawdaunt", "Nincada", "Ninjask", "Shedinja", "Tyrogue", "Hitmonlee", "Hitmonchan", "Hitmontop", "Pancham", "Pangoro", "Klink", "Klang", "Klinklang", "Combee", "Vespiquen", "Bronzor", "Bronzong", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Drifloon", "Drifblim", "Gossifleur", "Eldegoss", "Cherubi", "Cherrim", "Stunky", "Skuntank", "Tympole", "Palpitoad", "Seismitoad", "Duskull", "Dusclops", "Dusknoir", "Machop", "Machoke", "Machamp", "Gastly", "Haunter", "Gengar", "Magikarp", "Gyarados", "Goldeen", "Seaking", "Remoraid", "Octillery", "Shellder", "Cloyster", "Feebas", "Milotic", "Basculin", "Wishiwashi", "Pyukumuku", "Trubbish", "Garbodor", "Sizzlipede", "Centiskorch", "Rolycoly", "Carkol", "Coalossal", "Diglett", "Dugtrio", "Drilbur", "Excadrill", "Roggenrola", "Boldore", "Gigalith", "Timburr", "Gurdurr", "Conkeldurr", "Woobat", "Swoobat", "Noibat", "Noivern", "Onix", "Steelix", "Arrokuda", "Barraskewda", "Meowth", "Perrserker", "Persian", "Milcery", "Alcremie", "Cutiefly", "Ribombee", "Ferroseed", "Ferrothorn", "Pumpkaboo", "Gourgeist", "Pichu", "Pikachu", "Raichu", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Sylveon", "Applin", "Flapple", "Appletun", "Espurr", "Meowstic", "Swirlix", "Slurpuff", "Spritzee", "Aromatisse", "Dewpider", "Araquanid", "Wynaut", "Wobbuffet", "Farfetch’d", "Sirfetch’d", "Chinchou", "Lanturn", "Croagunk", "Toxicroak", "Scraggy", "Scrafty", "Stunfisk", "Shuckle", "Barboach", "Whiscash", "Shellos", "Gastrodon", "Wimpod", "Golisopod", "Binacle", "Barbaracle", "Corsola", "Cursola", "Impidimp", "Morgrem", "Grimmsnarl", "Hatenna", "Hattrem", "Hatterene", "Salandit", "Salazzle", "Pawniard", "Bisharp", "Throh", "Sawk", "Koffing", "Weezing", "Bonsly", "Sudowoodo", "Cleffa", "Clefairy", "Clefable", "Togepi", "Togetic", "Togekiss", "Munchlax", "Snorlax", "Cottonee", "Whimsicott", "Rhyhorn", "Rhydon", "Rhyperior", "Gothita", "Gothorita", "Gothitelle", "Solosis", "Duosion", "Reuniclus", "Karrablast", "Escavalier", "Shelmet", "Accelgor", "Elgyem", "Beheeyem", "Cubchoo", "Beartic", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Skorupi", "Drapion", "Litwick", "Lampent", "Chandelure", "Inkay", "Malamar", "Sneasel", "Weavile", "Sableye", "Mawile", "Maractus", "Sigilyph", "Riolu", "Lucario", "Torkoal", "Mimikyu", "Cufant", "Copperajah", "Qwilfish", "Frillish", "Jellicent", "Mareanie", "Toxapex", "Cramorant", "Toxel", "Toxtricity", "Toxtricity-Low-Key", "Silicobra", "Sandaconda", "Hippopotas", "Hippowdon", "Durant", "Heatmor", "Helioptile", "Heliolisk", "Hawlucha", "Trapinch", "Vibrava", "Flygon", "Axew", "Fraxure", "Haxorus", "Yamask", "Runerigus", "Cofagrigus", "Honedge", "Doublade", "Aegislash", "Ponyta", "Rapidash", "Sinistea", "Polteageist", "Indeedee", "Phantump", "Trevenant", "Morelull", "Shiinotic", "Oranguru", "Passimian", "Morpeko", "Falinks", "Drampa", "Turtonator", "Togedemaru", "Snom", "Frosmoth", "Clobbopus", "Grapploct", "Pincurchin", "Mantyke", "Mantine", "Wailmer", "Wailord", "Bergmite", "Avalugg", "Dhelmise", "Lapras", "Lunatone", "Solrock", "Mime Jr.", "Mr. Mime", "Mr. Rime", "Darumaka", "Darmanitan", "Stonjourner", "Eiscue", "Duraludon", "Rotom", "Ditto", "Dracozolt", "Arctozolt", "Dracovish", "Arctovish", "Charmander", "Charmeleon", "Charizard", "Type: Null", "Silvally", "Larvitar", "Pupitar", "Tyranitar", "Deino", "Zweilous", "Hydreigon", "Goomy", "Sliggoo", "Goodra", "Jangmo-o", "Hakamo-o", "Kommo-o", "Dreepy", "Drakloak", "Dragapult"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(galarDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(galarDex, JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Galar Pokédex.")]
	return null

static func _isleofarmorpokedex_onValidateSet_15(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var ioaDex: Variant = ["Slowpoke", "Slowbro", "Slowking", "Buneary", "Lopunny", "Happiny", "Chansey", "Blissey", "Skwovet", "Greedent", "Igglybuff", "Jigglypuff", "Wigglytuff", "Blipbug", "Dottler", "Orbeetle", "Fomantis", "Lurantis", "Applin", "Flapple", "Appletun", "Fletchling", "Fletchinder", "Talonflame", "Shinx", "Luxio", "Luxray", "Klefki", "Pawniard", "Bisharp", "Abra", "Kadabra", "Alakazam", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Krabby", "Kingler", "Tentacool", "Tentacruel", "Magikarp", "Gyarados", "Remoraid", "Octillery", "Mantyke", "Mantine", "Wingull", "Pelipper", "Skorupi", "Drapion", "Dunsparce", "Bouffalant", "Lickitung", "Lickilicky", "Chewtle", "Drednaw", "Wooper", "Quagsire", "Goomy", "Sliggoo", "Goodra", "Druddigon", "Shelmet", "Accelgor", "Karrablast", "Escavalier", "Bulbasaur", "Ivysaur", "Venusaur", "Squirtle", "Wartortle", "Blastoise", "Venipede", "Whirlipede", "Scolipede", "Foongus", "Amoonguss", "Comfey", "Tangela", "Tangrowth", "Croagunk", "Toxicroak", "Pichu", "Pikachu", "Raichu", "Zorua", "Zoroark", "Oranguru", "Passimian", "Corphish", "Crawdaunt", "Cramorant", "Goldeen", "Seaking", "Arrokuda", "Barraskewda", "Staryu", "Starmie", "Kubfu", "Urshifu", "Emolga", "Dedenne", "Morpeko", "Magnemite", "Magneton", "Magnezone", "Inkay", "Malamar", "Wishiwashi", "Carvanha", "Sharpedo", "Lillipup", "Herdier", "Stoutland", "Tauros", "Miltank", "Scyther", "Scizor", "Pinsir", "Heracross", "Dwebble", "Crustle", "Wimpod", "Golisopod", "Pincurchin", "Mareanie", "Toxapex", "Clobbopus", "Grapploct", "Shellder", "Cloyster", "Sandygast", "Palossand", "Drifloon", "Drifblim", "Barboach", "Whiscash", "Azurill", "Marill", "Azumarill", "Poliwag", "Poliwhirl", "Poliwrath", "Politoed", "Psyduck", "Golduck", "Whismur", "Loudred", "Exploud", "Woobat", "Swoobat", "Skarmory", "Roggenrola", "Boldore", "Gigalith", "Rockruff", "Lycanroc", "Salandit", "Salazzle", "Scraggy", "Scrafty", "Mienfoo", "Mienshao", "Jangmo-o", "Hakamo-o", "Kommo-o", "Sandshrew", "Sandslash", "Cubone", "Marowak", "Kangaskhan", "Torkoal", "Silicobra", "Sandaconda", "Sandile", "Krokorok", "Krookodile", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Rhyhorn", "Rhydon", "Rhyperior", "Larvesta", "Volcarona", "Chinchou", "Lanturn", "Wailmer", "Wailord", "Frillish", "Jellicent", "Skrelp", "Dragalge", "Clauncher", "Clawitzer", "Horsea", "Seadra", "Kingdra", "Petilil", "Lilligant", "Combee", "Vespiquen", "Exeggcute", "Exeggutor", "Ditto", "Porygon", "Porygon2", "Porygon-Z"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(ioaDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(ioaDex, JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Isle of Armor Pokédex.")]
	return null

static func _crowntundrapokedex_onValidateSet_16(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var tundraDex: Variant = ["Nidoran-F", "Nidorina", "Nidoqueen", "Nidoran-M", "Nidorino", "Nidoking", "Clefairy", "Clefable", "Zubat", "Golbat", "Ponyta", "Rapidash", "Mr. Mime", "Jynx", "Electabuzz", "Magmar", "Magikarp", "Gyarados", "Lapras", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Omanyte", "Omastar", "Kabuto", "Kabutops", "Aerodactyl", "Snorlax", "Articuno", "Zapdos", "Moltres", "Dratini", "Dragonair", "Dragonite", "Crobat", "Cleffa", "Espeon", "Umbreon", "Shuckle", "Sneasel", "Swinub", "Piloswine", "Delibird", "Smoochum", "Elekid", "Magby", "Larvitar", "Pupitar", "Tyranitar", "Zigzagoon", "Linoone", "Sableye", "Mawile", "Aron", "Lairon", "Aggron", "Swablu", "Altaria", "Barboach", "Whiscash", "Baltoy", "Claydol", "Lileep", "Cradily", "Anorith", "Armaldo", "Feebas", "Milotic", "Absol", "Snorunt", "Glalie", "Spheal", "Sealeo", "Walrein", "Relicanth", "Bagon", "Shelgon", "Salamence", "Beldum", "Metang", "Metagross", "Regirock", "Regice", "Registeel", "Bronzor", "Bronzong", "Mime Jr.", "Spiritomb", "Gible", "Gabite", "Garchomp", "Munchlax", "Riolu", "Lucario", "Snover", "Abomasnow", "Weavile", "Electivire", "Magmortar", "Leafeon", "Glaceon", "Mamoswine", "Froslass", "Audino", "Timburr", "Gurdurr", "Conkeldurr", "Cottonee", "Whimsicott", "Basculin", "Darumaka", "Darmanitan", "Tirtouga", "Carracosta", "Archen", "Archeops", "Gothita", "Gothorita", "Gothitelle", "Solosis", "Duosion", "Reuniclus", "Vanillite", "Vanillish", "Vanilluxe", "Karrablast", "Escavalier", "Joltik", "Galvantula", "Ferroseed", "Ferrothorn", "Litwick", "Lampent", "Chandelure", "Cubchoo", "Beartic", "Cryogonal", "Shelmet", "Accelgor", "Druddigon", "Golett", "Golurk", "Heatmor", "Durant", "Deino", "Zweilous", "Hydreigon", "Cobalion", "Terrakion", "Virizion", "Tyrunt", "Tyrantrum", "Amaura", "Aurorus", "Sylveon", "Carbink", "Phantump", "Trevenant", "Bergmite", "Avalugg", "Noibat", "Noivern", "Dewpider", "Araquanid", "Mimikyu", "Dhelmise", "Skwovet", "Greedent", "Rookidee", "Corvisquire", "Corviknight", "Gossifleur", "Eldegoss", "Wooloo", "Dubwool", "Yamper", "Boltund", "Rolycoly", "Carkol", "Coalossal", "Sizzlipede", "Centiskorch", "Sinistea", "Polteageist", "Hatenna", "Hattrem", "Hatterene", "Impidimp", "Morgrem", "Grimmsnarl", "Obstagoon", "Mr. Rime", "Pincurchin", "Snom", "Frosmoth", "Stonjourner", "Eiscue", "Indeedee", "Morpeko", "Cufant", "Copperajah", "Dreepy", "Drakloak", "Dragapult", "Regieleki", "Regidrago", "Glastrier", "Spectrier"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((not (JS.includes(tundraDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(tundraDex, JS.getp(species, "name"))))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Crown Tundra Pokédex.")]
	return null

static func _galarexpansionpokedex_onValidateSet_17(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var galarDex: Variant = ["Grookey", "Thwackey", "Rillaboom", "Scorbunny", "Raboot", "Cinderace", "Sobble", "Drizzile", "Inteleon", "Blipbug", "Dottler", "Orbeetle", "Caterpie", "Metapod", "Butterfree", "Grubbin", "Charjabug", "Vikavolt", "Hoothoot", "Noctowl", "Rookidee", "Corvisquire", "Corviknight", "Skwovet", "Greedent", "Pidove", "Tranquill", "Unfezant", "Nickit", "Thievul", "Zigzagoon", "Linoone", "Obstagoon", "Wooloo", "Dubwool", "Lotad", "Lombre", "Ludicolo", "Seedot", "Nuzleaf", "Shiftry", "Chewtle", "Drednaw", "Purrloin", "Liepard", "Yamper", "Boltund", "Bunnelby", "Diggersby", "Minccino", "Cinccino", "Bounsweet", "Steenee", "Tsareena", "Oddish", "Gloom", "Vileplume", "Bellossom", "Budew", "Roselia", "Roserade", "Wingull", "Pelipper", "Joltik", "Galvantula", "Electrike", "Manectric", "Vulpix", "Ninetales", "Growlithe", "Arcanine", "Vanillite", "Vanillish", "Vanilluxe", "Swinub", "Piloswine", "Mamoswine", "Delibird", "Snorunt", "Glalie", "Froslass", "Baltoy", "Claydol", "Mudbray", "Mudsdale", "Dwebble", "Crustle", "Golett", "Golurk", "Munna", "Musharna", "Natu", "Xatu", "Stufful", "Bewear", "Snover", "Abomasnow", "Krabby", "Kingler", "Wooper", "Quagsire", "Corphish", "Crawdaunt", "Nincada", "Ninjask", "Shedinja", "Tyrogue", "Hitmonlee", "Hitmonchan", "Hitmontop", "Pancham", "Pangoro", "Klink", "Klang", "Klinklang", "Combee", "Vespiquen", "Bronzor", "Bronzong", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Drifloon", "Drifblim", "Gossifleur", "Eldegoss", "Cherubi", "Cherrim", "Stunky", "Skuntank", "Tympole", "Palpitoad", "Seismitoad", "Duskull", "Dusclops", "Dusknoir", "Machop", "Machoke", "Machamp", "Gastly", "Haunter", "Gengar", "Magikarp", "Gyarados", "Goldeen", "Seaking", "Remoraid", "Octillery", "Shellder", "Cloyster", "Feebas", "Milotic", "Basculin", "Wishiwashi", "Pyukumuku", "Trubbish", "Garbodor", "Sizzlipede", "Centiskorch", "Rolycoly", "Carkol", "Coalossal", "Diglett", "Dugtrio", "Drilbur", "Excadrill", "Roggenrola", "Boldore", "Gigalith", "Timburr", "Gurdurr", "Conkeldurr", "Woobat", "Swoobat", "Noibat", "Noivern", "Onix", "Steelix", "Arrokuda", "Barraskewda", "Meowth", "Perrserker", "Persian", "Milcery", "Alcremie", "Cutiefly", "Ribombee", "Ferroseed", "Ferrothorn", "Pumpkaboo", "Gourgeist", "Pichu", "Pikachu", "Raichu", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Sylveon", "Applin", "Flapple", "Appletun", "Espurr", "Meowstic", "Swirlix", "Slurpuff", "Spritzee", "Aromatisse", "Dewpider", "Araquanid", "Wynaut", "Wobbuffet", "Farfetch’d", "Sirfetch’d", "Chinchou", "Lanturn", "Croagunk", "Toxicroak", "Scraggy", "Scrafty", "Stunfisk", "Shuckle", "Barboach", "Whiscash", "Shellos", "Gastrodon", "Wimpod", "Golisopod", "Binacle", "Barbaracle", "Corsola", "Cursola", "Impidimp", "Morgrem", "Grimmsnarl", "Hatenna", "Hattrem", "Hatterene", "Salandit", "Salazzle", "Pawniard", "Bisharp", "Throh", "Sawk", "Koffing", "Weezing", "Bonsly", "Sudowoodo", "Cleffa", "Clefairy", "Clefable", "Togepi", "Togetic", "Togekiss", "Munchlax", "Snorlax", "Cottonee", "Whimsicott", "Rhyhorn", "Rhydon", "Rhyperior", "Gothita", "Gothorita", "Gothitelle", "Solosis", "Duosion", "Reuniclus", "Karrablast", "Escavalier", "Shelmet", "Accelgor", "Elgyem", "Beheeyem", "Cubchoo", "Beartic", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Skorupi", "Drapion", "Litwick", "Lampent", "Chandelure", "Inkay", "Malamar", "Sneasel", "Weavile", "Sableye", "Mawile", "Maractus", "Sigilyph", "Riolu", "Lucario", "Torkoal", "Mimikyu", "Cufant", "Copperajah", "Qwilfish", "Frillish", "Jellicent", "Mareanie", "Toxapex", "Cramorant", "Toxel", "Toxtricity", "Toxtricity-Low-Key", "Silicobra", "Sandaconda", "Hippopotas", "Hippowdon", "Durant", "Heatmor", "Helioptile", "Heliolisk", "Hawlucha", "Trapinch", "Vibrava", "Flygon", "Axew", "Fraxure", "Haxorus", "Yamask", "Runerigus", "Cofagrigus", "Honedge", "Doublade", "Aegislash", "Ponyta", "Rapidash", "Sinistea", "Polteageist", "Indeedee", "Phantump", "Trevenant", "Morelull", "Shiinotic", "Oranguru", "Passimian", "Morpeko", "Falinks", "Drampa", "Turtonator", "Togedemaru", "Snom", "Frosmoth", "Clobbopus", "Grapploct", "Pincurchin", "Mantyke", "Mantine", "Wailmer", "Wailord", "Bergmite", "Avalugg", "Dhelmise", "Lapras", "Lunatone", "Solrock", "Mime Jr.", "Mr. Mime", "Mr. Rime", "Darumaka", "Darmanitan", "Stonjourner", "Eiscue", "Duraludon", "Rotom", "Ditto", "Dracozolt", "Arctozolt", "Dracovish", "Arctovish", "Charmander", "Charmeleon", "Charizard", "Type: Null", "Silvally", "Larvitar", "Pupitar", "Tyranitar", "Deino", "Zweilous", "Hydreigon", "Goomy", "Sliggoo", "Goodra", "Jangmo-o", "Hakamo-o", "Kommo-o", "Dreepy", "Drakloak", "Dragapult", "Slowpoke", "Slowbro", "Slowking", "Buneary", "Lopunny", "Happiny", "Chansey", "Blissey", "Skwovet", "Greedent", "Igglybuff", "Jigglypuff", "Wigglytuff", "Blipbug", "Dottler", "Fomantis", "Lurantis", "Applin", "Flapple", "Appletun", "Fletchling", "Fletchinder", "Talonflame", "Shinx", "Luxio", "Luxray", "Klefki", "Pawniard", "Bisharp", "Abra", "Kadabra", "Alakazam", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Krabby", "Kingler", "Tentacool", "Tentacruel", "Magikarp", "Gyarados", "Remoraid", "Octillery", "Mantyke", "Mantine", "Wingull", "Pelipper", "Skorupi", "Drapion", "Dunsparce", "Bouffalant", "Lickitung", "Lickilicky", "Chewtle", "Drednaw", "Wooper", "Quagsire", "Goomy", "Sliggoo", "Goodra", "Druddigon", "Shelmet", "Accelgor", "Karrablast", "Escavalier", "Bulbasaur", "Ivysaur", "Venusaur", "Squirtle", "Wartortle", "Blastoise", "Venipede", "Whirlipede", "Scolipede", "Foongus", "Amoonguss", "Comfey", "Tangela", "Tangrowth", "Croagunk", "Toxicroak", "Pichu", "Pikachu", "Raichu", "Zorua", "Zoroark", "Oranguru", "Passimian", "Corphish", "Crawdaunt", "Cramorant", "Goldeen", "Seaking", "Arrokuda", "Barraskewda", "Staryu", "Starmie", "Kubfu", "Urshifu", "Emolga", "Dedenne", "Morpeko", "Magnemite", "Magneton", "Magnezone", "Inkay", "Malamar", "Wishiwashi", "Carvanha", "Sharpedo", "Lillipup", "Herdier", "Stoutland", "Tauros", "Miltank", "Scyther", "Scizor", "Pinsir", "Heracross", "Dwebble", "Crustle", "Wimpod", "Golisopod", "Pincurchin", "Mareanie", "Toxapex", "Clobbopus", "Grapploct", "Shellder", "Cloyster", "Sandygast", "Palossand", "Drifloon", "Drifblim", "Barboach", "Whiscash", "Azurill", "Marill", "Azumarill", "Poliwag", "Poliwhirl", "Poliwrath", "Politoed", "Psyduck", "Golduck", "Whismur", "Loudred", "Exploud", "Woobat", "Swoobat", "Skarmory", "Roggenrola", "Boldore", "Gigalith", "Rockruff", "Lycanroc", "Salandit", "Salazzle", "Scraggy", "Scrafty", "Mienfoo", "Mienshao", "Jangmo-o", "Hakamo-o", "Kommo-o", "Sandshrew", "Sandslash", "Cubone", "Marowak", "Kangaskhan", "Torkoal", "Silicobra", "Sandaconda", "Sandile", "Krokorok", "Krookodile", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Rhyhorn", "Rhydon", "Rhyperior", "Larvesta", "Volcarona", "Chinchou", "Lanturn", "Wailmer", "Wailord", "Frillish", "Jellicent", "Skrelp", "Dragalge", "Clauncher", "Clawitzer", "Horsea", "Seadra", "Kingdra", "Petilil", "Lilligant", "Combee", "Vespiquen", "Exeggcute", "Exeggutor", "Ditto", "Porygon", "Porygon2", "Porygon-Z", "Nidoran-F", "Nidorina", "Nidoqueen", "Nidoran-M", "Nidorino", "Nidoking", "Clefairy", "Clefable", "Zubat", "Golbat", "Ponyta", "Rapidash", "Mr. Mime", "Jynx", "Electabuzz", "Magmar", "Magikarp", "Gyarados", "Lapras", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Omanyte", "Omastar", "Kabuto", "Kabutops", "Aerodactyl", "Snorlax", "Articuno", "Zapdos", "Moltres", "Dratini", "Dragonair", "Dragonite", "Crobat", "Cleffa", "Espeon", "Umbreon", "Shuckle", "Sneasel", "Swinub", "Piloswine", "Delibird", "Smoochum", "Elekid", "Magby", "Larvitar", "Pupitar", "Tyranitar", "Zigzagoon", "Linoone", "Sableye", "Mawile", "Aron", "Lairon", "Aggron", "Swablu", "Altaria", "Barboach", "Whiscash", "Baltoy", "Claydol", "Lileep", "Cradily", "Anorith", "Armaldo", "Feebas", "Milotic", "Absol", "Snorunt", "Glalie", "Spheal", "Sealeo", "Walrein", "Relicanth", "Bagon", "Shelgon", "Salamence", "Beldum", "Metang", "Metagross", "Regirock", "Regice", "Registeel", "Bronzor", "Bronzong", "Spiritomb", "Gible", "Gabite", "Garchomp", "Munchlax", "Riolu", "Lucario", "Snover", "Abomasnow", "Weavile", "Electivire", "Magmortar", "Leafeon", "Glaceon", "Mamoswine", "Froslass", "Audino", "Timburr", "Gurdurr", "Conkeldurr", "Cottonee", "Whimsicott", "Basculin", "Darumaka", "Darmanitan", "Tirtouga", "Carracosta", "Archen", "Archeops", "Gothita", "Gothorita", "Gothitelle", "Solosis", "Duosion", "Reuniclus", "Vanillite", "Vanillish", "Vanilluxe", "Karrablast", "Escavalier", "Joltik", "Galvantula", "Ferroseed", "Ferrothorn", "Litwick", "Lampent", "Chandelure", "Cubchoo", "Beartic", "Cryogonal", "Shelmet", "Accelgor", "Druddigon", "Golett", "Golurk", "Heatmor", "Durant", "Deino", "Zweilous", "Hydreigon", "Cobalion", "Terrakion", "Virizion", "Tyrunt", "Tyrantrum", "Amaura", "Aurorus", "Sylveon", "Carbink", "Phantump", "Trevenant", "Bergmite", "Avalugg", "Noibat", "Noivern", "Dewpider", "Araquanid", "Mimikyu", "Dhelmise", "Skwovet", "Greedent", "Rookidee", "Corvisquire", "Corviknight", "Gossifleur", "Eldegoss", "Wooloo", "Dubwool", "Yamper", "Boltund", "Rolycoly", "Carkol", "Coalossal", "Sizzlipede", "Centiskorch", "Sinistea", "Polteageist", "Hatenna", "Hattrem", "Hatterene", "Impidimp", "Morgrem", "Grimmsnarl", "Obstagoon", "Mr. Rime", "Pincurchin", "Snom", "Frosmoth", "Stonjourner", "Eiscue", "Indeedee", "Morpeko", "Cufant", "Copperajah", "Dreepy", "Drakloak", "Dragapult", "Regieleki", "Regidrago", "Glastrier", "Spectrier"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((not (JS.includes(galarDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(galarDex, JS.getp(species, "name"))))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Galar, Isle of Armor, or Crown Tundra Pokédexes.")]
	return null

static func _paldeapokedex_onValidateSet_18(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var paldeaDex: Variant = ["Sprigatito", "Floragato", "Meowscarada", "Fuecoco", "Crocalor", "Skeledirge", "Quaxly", "Quaxwell", "Quaquaval", "Lechonk", "Oinkologne", "Tarountula", "Spidops", "Nymble", "Lokix", "Hoppip", "Skiploom", "Jumpluff", "Fletchling", "Fletchinder", "Talonflame", "Pawmi", "Pawmo", "Pawmot", "Houndour", "Houndoom", "Yungoos", "Gumshoos", "Skwovet", "Greedent", "Sunkern", "Sunflora", "Kricketot", "Kricketune", "Scatterbug", "Spewpa", "Vivillon", "Combee", "Vespiquen", "Rookidee", "Corvisquire", "Corviknight", "Happiny", "Chansey", "Blissey", "Azurill", "Marill", "Azumarill", "Surskit", "Masquerain", "Buizel", "Floatzel", "Wooper", "Clodsire", "Psyduck", "Golduck", "Chewtle", "Drednaw", "Igglybuff", "Jigglypuff", "Wigglytuff", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Drowzee", "Hypno", "Gastly", "Haunter", "Gengar", "Tandemaus", "Maushold", "Pichu", "Pikachu", "Raichu", "Fidough", "Dachsbun", "Slakoth", "Vigoroth", "Slaking", "Bounsweet", "Steenee", "Tsareena", "Smoliv", "Dolliv", "Arboliva", "Bonsly", "Sudowoodo", "Rockruff", "Lycanroc", "Rolycoly", "Carkol", "Coalossal", "Shinx", "Luxio", "Luxray", "Starly", "Staravia", "Staraptor", "Oricorio", "Mareep", "Flaaffy", "Ampharos", "Petilil", "Lilligant", "Shroomish", "Breloom", "Applin", "Flapple", "Appletun", "Spoink", "Grumpig", "Squawkabilly", "Misdreavus", "Mismagius", "Makuhita", "Hariyama", "Crabrawler", "Crabominable", "Salandit", "Salazzle", "Phanpy", "Donphan", "Cufant", "Copperajah", "Gible", "Gabite", "Garchomp", "Nacli", "Naclstack", "Garganacl", "Wingull", "Pelipper", "Magikarp", "Gyarados", "Arrokuda", "Barraskewda", "Basculin", "Gulpin", "Swalot", "Meowth", "Persian", "Drifloon", "Drifblim", "Flabébé", "Floette", "Florges", "Diglett", "Dugtrio", "Torkoal", "Numel", "Camerupt", "Bronzor", "Bronzong", "Axew", "Fraxure", "Haxorus", "Mankey", "Primeape", "Annihilape", "Meditite", "Medicham", "Riolu", "Lucario", "Charcadet", "Armarouge", "Ceruledge", "Barboach", "Whiscash", "Tadbulb", "Bellibolt", "Goomy", "Sliggoo", "Goodra", "Croagunk", "Toxicroak", "Wattrel", "Kilowattrel", "Eevee", "Vaporeon", "Jolteon", "Flareon", "Espeon", "Umbreon", "Leafeon", "Glaceon", "Sylveon", "Dunsparce", "Dudunsparce", "Deerling", "Sawsbuck", "Girafarig", "Farigiraf", "Grimer", "Muk", "Maschiff", "Mabosstiff", "Toxel", "Toxtricity", "Dedenne", "Pachirisu", "Shroodle", "Grafaiai", "Stantler", "Foongus", "Amoonguss", "Voltorb", "Electrode", "Magnemite", "Magneton", "Magnezone", "Ditto", "Growlithe", "Arcanine", "Teddiursa", "Ursaring", "Zangoose", "Seviper", "Swablu", "Altaria", "Skiddo", "Gogoat", "Tauros", "Litleo", "Pyroar", "Stunky", "Skuntank", "Zorua", "Zoroark", "Sneasel", "Weavile", "Murkrow", "Honchkrow", "Gothita", "Gothorita", "Gothitelle", "Sinistea", "Polteageist", "Mimikyu", "Klefki", "Indeedee", "Bramblin", "Brambleghast", "Toedscool", "Toedscruel", "Tropius", "Fomantis", "Lurantis", "Klawf", "Capsakid", "Scovillain", "Cacnea", "Cacturne", "Rellor", "Rabsca", "Venonat", "Venomoth", "Pineco", "Forretress", "Scyther", "Scizor", "Heracross", "Flittle", "Espathra", "Hippopotas", "Hippowdon", "Sandile", "Krokorok", "Krookodile", "Silicobra", "Sandaconda", "Mudbray", "Mudsdale", "Larvesta", "Volcarona", "Bagon", "Shelgon", "Salamence", "Tinkatink", "Tinkatuff", "Tinkaton", "Hatenna", "Hattrem", "Hatterene", "Impidimp", "Morgrem", "Grimmsnarl", "Wiglett", "Wugtrio", "Bombirdier", "Finizen", "Palafin", "Varoom", "Revavroom", "Cyclizar", "Orthworm", "Sableye", "Shuppet", "Banette", "Falinks", "Hawlucha", "Spiritomb", "Noibat", "Noivern", "Dreepy", "Drakloak", "Dragapult", "Glimmet", "Glimmora", "Rotom", "Greavard", "Houndstone", "Oranguru", "Passimian", "Komala", "Larvitar", "Pupitar", "Tyranitar", "Stonjourner", "Eiscue", "Pincurchin", "Sandygast", "Palossand", "Slowpoke", "Slowbro", "Slowking", "Shellos", "Gastrodon", "Shellder", "Cloyster", "Qwilfish", "Luvdisc", "Finneon", "Lumineon", "Bruxish", "Alomomola", "Skrelp", "Dragalge", "Clauncher", "Clawitzer", "Tynamo", "Eelektrik", "Eelektross", "Mareanie", "Toxapex", "Flamigo", "Dratini", "Dragonair", "Dragonite", "Snom", "Frosmoth", "Snover", "Abomasnow", "Delibird", "Cubchoo", "Beartic", "Snorunt", "Glalie", "Froslass", "Cryogonal", "Cetoddle", "Cetitan", "Bergmite", "Avalugg", "Rufflet", "Braviary", "Pawniard", "Bisharp", "Kingambit", "Deino", "Zweilous", "Hydreigon", "Veluza", "Dondozo", "Tatsugiri", "Great Tusk", "Scream Tail", "Brute Bonnet", "Flutter Mane", "Slither Wing", "Sandy Shocks", "Iron Treads", "Iron Bundle", "Iron Hands", "Iron Jugulis", "Iron Moth", "Iron Thorns", "Frigibax", "Arctibax", "Baxcalibur", "Gimmighoul", "Gholdengo", "Wo-Chien", "Chien-Pao", "Ting-Lu", "Chi-Yu", "Roaring Moon", "Iron Valiant", "Koraidon", "Miraidon"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(paldeaDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(paldeaDex, JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Paldea Pokédex.")]
	return null

static func _kitakamipokedex_onValidateSet_19(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var kitakamiDex: Variant = ["Spinarak", "Ariados", "Yanma", "Yanmega", "Wooper", "Quagsire", "Poochyena", "Mightyena", "Volbeat", "Illumise", "Corphish", "Crawdaunt", "Sewaddle", "Swadloon", "Leavanny", "Cutiefly", "Ribombee", "Ekans", "Arbok", "Pichu", "Pikachu", "Raichu", "Bellsprout", "Weepinbell", "Victreebel", "Sentret", "Furret", "Starly", "Staravia", "Staraptor", "Fomantis", "Lurantis", "Applin", "Flapple", "Appletun", "Dipplin", "Vulpix", "Ninetales", "Poliwag", "Poliwhirl", "Poliwrath", "Politoed", "Magikarp", "Gyarados", "Hoothoot", "Noctowl", "Aipom", "Ambipom", "Heracross", "Swinub", "Piloswine", "Mamoswine", "Stantler", "Seedot", "Nuzleaf", "Shiftry", "Ralts", "Kirlia", "Gardevoir", "Gallade", "Kricketot", "Kricketune", "Pachirisu", "Riolu", "Lucario", "Petilil", "Lilligant", "Phantump", "Trevenant", "Rockruff", "Lycanroc", "Skwovet", "Greedent", "Toedscool", "Toedscruel", "Poltchageist", "Sinistcha", "Growlithe", "Arcanine", "Geodude", "Graveler", "Golem", "Bonsly", "Sudowoodo", "Timburr", "Gurdurr", "Conkeldurr", "Noibat", "Noivern", "Arrokuda", "Barraskewda", "Hatenna", "Hattrem", "Hatterene", "Morpeko", "Orthworm", "Tandemaus", "Maushold", "Mankey", "Primeape", "Annihilape", "Munchlax", "Snorlax", "Lotad", "Lombre", "Ludicolo", "Nosepass", "Probopass", "Shinx", "Luxio", "Luxray", "Grubbin", "Charjabug", "Vikavolt", "Oricorio", "Sandshrew", "Sandslash", "Gastly", "Haunter", "Gengar", "Gligar", "Gliscor", "Houndour", "Houndoom", "Spoink", "Grumpig", "Vullaby", "Mandibuzz", "Mudbray", "Mudsdale", "Jangmo-o", "Hakamo-o", "Kommo-o", "Bombirdier", "Koffing", "Weezing", "Mienfoo", "Mienshao", "Duskull", "Dusclops", "Dusknoir", "Chingling", "Chimecho", "Slugma", "Magcargo", "Litwick", "Lampent", "Chandelure", "Surskit", "Masquerain", "Cleffa", "Clefairy", "Clefable", "Bronzor", "Bronzong", "Glimmet", "Glimmora", "Feebas", "Milotic", "Dunsparce", "Dudunsparce", "Barboach", "Whiscash", "Gible", "Gabite", "Garchomp", "Carbink", "Salandit", "Salazzle", "Sneasel", "Weavile", "Snorunt", "Glalie", "Froslass", "Tynamo", "Eelektrik", "Eelektross", "Goomy", "Sliggoo", "Goodra", "Ducklett", "Swanna", "Chewtle", "Drednaw", "Cramorant", "Pawniard", "Bisharp", "Kingambit", "Mimikyu", "Impidimp", "Morgrem", "Grimmsnarl", "Indeedee", "Basculin", "Basculegion", "Ursaluna", "Okidogi", "Munkidori", "Fezandipiti", "Ogerpon"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(kitakamiDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(kitakamiDex, JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Kitakami Pokédex.")]
	return null

static func _blueberrypokedex_onValidateSet_20(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var blueberryDex: Variant = ["Doduo", "Dodrio", "Exeggcute", "Exeggutor", "Rhyhorn", "Rhydon", "Rhyperior", "Venonat", "Venomoth", "Elekid", "Electabuzz", "Electivire", "Magby", "Magmar", "Magmortar", "Happiny", "Chansey", "Blissey", "Scyther", "Scizor", "Kleavor", "Tauros", "Blitzle", "Zebstrika", "Girafarig", "Farigiraf", "Sandile", "Krokorok", "Krookodile", "Rellor", "Rabsca", "Rufflet", "Braviary", "Vullaby", "Mandibuzz", "Litleo", "Pyroar", "Deerling", "Sawsbuck", "Smeargle", "Rotom", "Milcery", "Alcremie", "Trapinch", "Vibrava", "Flygon", "Pikipek", "Trumbeak", "Toucannon", "Tentacool", "Tentacruel", "Horsea", "Seadra", "Kingdra", "Bruxish", "Cottonee", "Whimsicott", "Comfey", "Slakoth", "Vigoroth", "Slaking", "Oddish", "Gloom", "Vileplume", "Bellossom", "Diglett", "Dugtrio", "Grimer", "Muk", "Zangoose", "Seviper", "Crabrawler", "Crabominable", "Oricorio", "Slowpoke", "Slowbro", "Slowking", "Chinchou", "Lanturn", "Inkay", "Malamar", "Luvdisc", "Finneon", "Lumineon", "Alomomola", "Torkoal", "Fletchling", "Fletchinder", "Talonflame", "Dewpider", "Araquanid", "Tyrogue", "Hitmonlee", "Hitmonchan", "Hitmontop", "Geodude", "Graveler", "Golem", "Drilbur", "Excadrill", "Gothita", "Gothorita", "Gothitelle", "Espurr", "Meowstic", "Minior", "Cranidos", "Rampardos", "Shieldon", "Bastiodon", "Minccino", "Cinccino", "Skarmory", "Swablu", "Altaria", "Magnemite", "Magneton", "Magnezone", "Plusle", "Minun", "Scraggy", "Scrafty", "Golett", "Golurk", "Numel", "Camerupt", "Sinistea", "Polteageist", "Porygon", "Porygon2", "Porygon-Z", "Joltik", "Galvantula", "Tynamo", "Eelektrik", "Eelektross", "Beldum", "Metang", "Metagross", "Axew", "Fraxure", "Haxorus", "Seel", "Dewgong", "Lapras", "Qwilfish", "Overqwil", "Solosis", "Duosion", "Reuniclus", "Snubbull", "Granbull", "Cubchoo", "Beartic", "Sandshrew", "Sandslash", "Vulpix", "Ninetales", "Snover", "Abomasnow", "Duraludon", "Archaludon", "Hydrapple", "Bulbasaur", "Ivysaur", "Venusaur", "Charmander", "Charmeleon", "Charizard", "Squirtle", "Wartortle", "Blastoise", "Chikorita", "Bayleef", "Meganium", "Cyndaquil", "Quilava", "Typhlosion", "Totodile", "Croconaw", "Feraligatr", "Treecko", "Grovyle", "Sceptile", "Torchic", "Combusken", "Blaziken", "Mudkip", "Marshtomp", "Swampert", "Turtwig", "Grotle", "Torterra", "Chimchar", "Monferno", "Infernape", "Piplup", "Prinplup", "Empoleon", "Snivy", "Servine", "Serperior", "Tepig", "Pignite", "Emboar", "Oshawott", "Dewott", "Samurott", "Chespin", "Quilladin", "Chesnaught", "Fennekin", "Braixen", "Delphox", "Froakie", "Frogadier", "Greninja", "Rowlet", "Dartrix", "Decidueye", "Litten", "Torracat", "Incineroar", "Popplio", "Brionne", "Primarina", "Grookey", "Thwackey", "Rillaboom", "Scorbunny", "Raboot", "Cinderace", "Sobble", "Drizzile", "Inteleon", "Gouging Fire", "Raging Bolt", "Iron Crown", "Iron Boulder", "Terapagos", "Walking Wake", "Iron Leaves"]
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((((not (JS.includes(blueberryDex, JS.getp(species, "baseSpecies")))) and (not (JS.includes(blueberryDex, JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "baseSpecies") + " is not in the Blueberry Pokédex.")]
	return null

static func _potd_onBegin_21(battle: Variant) -> Variant:
	if JS.truthy((null if JS.nullish(JS.getp(JS.global_obj, "Config")) else JS.getp(JS.getp(JS.global_obj, "Config"), "potd"))):
		battle.add("rule", ("Pokemon of the Day: " + JS.getp(battle.dex.species.get_(JS.getp(JS.getp(JS.global_obj, "Config"), "potd")), "name")))
	return null

static func _forcemonotype_onValidateRule_22(battle: Variant, value: Variant = null) -> Variant:
	var type: Variant = JS.getp(battle, "dex").types.get_(value)
	if not (JS.getp(type, "exists")):
		JS.throw_error(JS.error(("Misspelled type \"" + value + "\""), "Error"))
		return null
	if ((((JS.includes(["Dark", "Steel"], JS.getp(type, "name"))) and ((JS.to_num(JS.getp(battle, "dex").gen) < 2)))) or ((((JS.getp(type, "name") == "Fairy")) and ((JS.to_num(JS.getp(battle, "dex").gen) < 6))))):
		JS.throw_error(JS.error(("Invalid type \"" + JS.getp(type, "name") + "\" in Generation " + JS.string(JS.getp(battle, "dex").gen)), "Error"))
		return null
	if (JS.getp(type, "name") == "Stellar"):
		JS.throw_error(JS.error("There are no Stellar-type Pokemon.", "Error"))
		return null
	return JS.getp(type, "name")

static func _forcemonotype_onValidateSet_23(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	var type: Variant = JS.getp(battle, "dex").types.get_(JS.getp(battle, "ruleTable").valueRules.get_("forcemonotype"))
	if not (JS.includes(JS.map(JS.getp(species, "types"), JS.getp(battle, "toID")), JS.getp(type, "id"))):
		return [(JS.getp(set_, "species") + " must have " + JS.getp(type, "name") + " type.")]
	return null

static func _forcemonocolor_onValidateRule_24(battle: Variant, value: Variant = null) -> Variant:
	var validColors: Variant = ["Black", "Blue", "Brown", "Gray", "Green", "Pink", "Purple", "Red", "White", "Yellow"]
	if not (JS.includes(JS.map(validColors, JS.getp(battle, "dex").toID), JS.call_fn(JS.getp(battle, "dex").toID, JS.getp(battle, "dex"), [value]))):
		JS.throw_error(JS.error(("Invalid color \"" + value + "\""), "Error"))
		return null
	return null

static func _forcemonocolor_onValidateSet_25(battle: Variant, set_: Variant = null) -> Variant:
	var color: Variant = JS.call_method(battle, "toID", [JS.getp(battle, "ruleTable").valueRules.get_("forcemonocolor")])
	var dex: Variant = JS.getp(battle, "dex")
	if (JS.to_num(dex.gen) < 5):
		dex = dex.forGen(5)
	var species: Variant = dex.species.get_(JS.getp(set_, "species"))
	if (not JS.seq(JS.call_method(battle, "toID", [JS.getp(species, "color")]), color)):
		return [(JS.getp(set_, "species") + " must be the color " + JS.string(color) + ".")]
	return null

static func _forceteratype_onValidateRule_26(battle: Variant, value: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(battle, "dex").gen, 9)):
		JS.throw_error(JS.error("Terastallization doesn't exist outside of Generation 9.", "Error"))
		return null
	var type: Variant = JS.getp(battle, "dex").types.get_(value)
	if not (JS.getp(type, "exists")):
		JS.throw_error(JS.error(("Misspelled type \"" + value + "\""), "Error"))
		return null
	if JS.getp(type, "isNonstandard"):
		JS.throw_error(JS.error(("Invalid type \"" + JS.getp(type, "name") + "\" in Generation " + JS.string(JS.getp(battle, "dex").gen) + "."), "Error"))
		return null
	return null

static func _forceteratype_onValidateSet_27(battle: Variant, set_: Variant = null) -> Variant:
	var type: Variant = JS.getp(battle, "dex").types.get_(JS.getp(battle, "ruleTable").valueRules.get_("forceteratype"))
	if (not JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "teraType")]), JS.getp(type, "id"))):
		return [(JS.getp(set_, "species") + " must have its Tera Type set to " + JS.getp(type, "name") + ".")]
	return null

static func _forceselect_onValidateRule_28(battle: Variant, value: Variant = null) -> Variant:
	if JS.getp(JS.getp(battle, "format"), "team"):
		JS.throw_error(JS.error("Randomized formats do not currently support Force Select.", "Error"))
		return null
	if not (JS.getp(JS.getp(battle, "dex").species.get_(value), "exists")):
		JS.throw_error(JS.error(("Misspelled Pokemon \"" + value + "\""), "Error"))
		return null
	return null

static func _forceselect_onValidateTeam_29(battle: Variant, team: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(battle, "ruleTable").valueRules.get_("forceselect"))
	var _f1: Variant = func(set_: Variant = null) -> Variant:
		return JS.seq(JS.getp(set_, "species"), JS.getp(species, "name"))
	if not (JS.some(team, _f1)):
		return [("Your team must contain " + JS.getp(species, "name") + ".")]
	return null

static func _forceselect_onChooseTeam_30(battle: Variant, positions: Variant = null, pokemon: Variant = null, autoChoose: Variant = null) -> Variant:
	var species: Variant = battle.dex.species.get_(battle.ruleTable.valueRules.get_("forceselect"))
	var _f1: Variant = func(p: Variant = null) -> Variant:
		return JS.seq(JS.getp(p.species, "name"), JS.getp(species, "name"))
	var speciesIndex: Variant = JS.find_index(pokemon, _f1)
	if autoChoose:
		positions = [speciesIndex]
		var i: Variant = 0
		while (i < pokemon.size()):
			if (not JS.seq(i, speciesIndex)):
				positions.append(i)
			i = i + 1
		return positions
	if not (JS.includes(positions, speciesIndex)):
		return ("You must bring " + JS.getp(species, "name") + " to the battle.")
	return null

static func _evlimits_onValidateRule_31(battle: Variant, value: Variant = null) -> Variant:
	if not (value):
		JS.throw_error(JS.error("To remove EV limits, use \"! EV Limits\"", "Error"))
		return null
	var slashedParts: Variant = JS.split(value, "/")
	var UINT_REGEX: Variant = JS.regex("^[0-9]{1,4}$", "")
	var _f2: Variant = func(slashedPart: Variant = null) -> Variant:
		var parts: Variant = JS.split(JS.replace(JS.replace(slashedPart, "-", " - "), JS.regex(" +", "g"), " ").strip_edges(), " ")
		var _t1: Variant = parts
		var stat: Variant = JS.getp(_t1, 0)
		var low: Variant = JS.getp(_t1, 1)
		var hyphen: Variant = JS.getp(_t1, 2)
		var high: Variant = JS.getp(_t1, 3)
		if (((((((not JS.seq(parts.size(), 4))) or (not (UINT_REGEX.test(low))))) or ((not (hyphen == "-"))))) or (not (UINT_REGEX.test(high)))):
			JS.throw_error(JS.error("EV limits should be in the format \"EV Limits = Atk 0-124 / Def 100-252\"", "Error"))
			return null
		var statid: Variant = JS.call_fn(JS.getp(battle, "dex").toID, JS.getp(battle, "dex"), [stat])
		if not (JS.includes(JS.getp(battle, "dex").stats.ids(), statid)):
			JS.throw_error(JS.error(("Unrecognized stat name \"" + stat + "\" in \"" + value + "\""), "Error"))
			return null
		return (statid + " " + low + "-" + high)
	return JS.join(JS.map(slashedParts, _f2), " / ")

static func _evlimits_onValidateSet_32(battle: Variant, set_: Variant = null) -> Variant:
	var limits: Variant = JS.getp(battle, "ruleTable").valueRules.get_("evlimits")
	var problems: Variant = []
	var _it1: Variant = JS.split(limits, " / ")
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var limit: Variant = _it1[_i2]
		_i2 += 1
		var _t3: Variant = JS.split(limit, " ")
		var statid: Variant = JS.getp(_t3, 0)
		var range_: Variant = JS.getp(_t3, 1)
		var _f4: Variant = func(num: Variant = null) -> Variant:
			return JS.parse_int(num)
		var _t5: Variant = JS.map(JS.split(range_, "-"), _f4)
		var low: Variant = JS.getp(_t5, 0)
		var high: Variant = JS.getp(_t5, 1)
		var ev: Variant = JS.getp(JS.getp(set_, "evs"), statid)
		if (((ev < low)) or ((ev > high))):
			problems.append(((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + "'s " + JS.getp(JS.getp(battle, "dex").stats.names, statid) + " EV (" + JS.string(ev) + ") must be " + JS.string(low) + "-" + JS.string(high)))
	return problems

static func _teampreview_onBegin_33(battle: Variant) -> Variant:
	if JS.call_method(battle.ruleTable, "has", ["teratypepreview"]):
		battle.add("rule", "Tera Type Preview: Tera Types are shown at Team Preview")
	return null

static func _teampreview_onTeamPreview_34(battle: Variant) -> Variant:
	battle.add("clearpoke")
	var _it1: Variant = battle.getAllPokemon()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		var details: Variant = JS.replace(JS.replace(pokemon.details, ", shiny", ""), JS.regex("(Zacian|Zamazenta)(?!-Crowned)", "g"), "$1-*")
		if not (JS.call_method(battle.ruleTable, "has", ["speciesrevealclause"])):
			details = JS.replace(details, JS.regex("(Greninja|Gourgeist|Pumpkaboo|Xerneas|Silvally|Urshifu|Dudunsparce)(-[a-zA-Z?-]+)?", "g"), "$1-*")
		battle.add("poke", pokemon.side.id, details, "")
	if JS.call_method(battle.ruleTable, "has", ["teratypepreview"]):
		var _it3: Variant = battle.sides
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var side: Variant = _it3[_i4]
			_i4 += 1
			var buf: Variant = ""
			var _it5: Variant = side.pokemon
			var _i6: Variant = 0
			while _i6 < _it5.size():
				var pokemon_2: Variant = _it5[_i6]
				_i6 += 1
				buf = buf + (" / " if buf else ("raw|" + side.name + "'s Tera Types:<br />"))
				buf = buf + ("<psicon pokemon=\"" + JS.string(JS.getp(pokemon_2.species, "id")) + "\" /><psicon type=\"" + pokemon_2.teraType + "\" />")
			battle.add((buf))
	battle.makeRequest("teampreview")
	return null

static func _teratypepreview_onValidateRule_35(battle: Variant) -> Variant:
	if not (JS.call_method(JS.getp(battle, "ruleTable"), "has", ["teampreview"])):
		JS.throw_error(JS.error(("The \"Tera Type Preview\" rule" + JS.getp(battle, "ruleTable").blame("teratypepreview") + " requires Team Preview."), "Error"))
		return null
	return null

static func _littlecup_onValidateSet_36(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if ((JS.getp(species, "prevo")) and ((JS.to_num(JS.getp(JS.getp(battle, "dex").species.get_(JS.getp(species, "prevo")), "gen")) <= JS.to_num(JS.getp(battle, "gen"))))):
		return [(JS.getp(set_, "species") + " isn't the first in its evolution family.")]
	if not (JS.getp(species, "nfe")):
		return [(JS.getp(set_, "species") + " doesn't have an evolution family.")]
	return null

static func _blitz_onBegin_37(battle: Variant) -> Variant:
	battle.add("rule", "Blitz: Super-fast timer")
	return null

static func _speciesclause_onBegin_38(battle: Variant) -> Variant:
	battle.add("rule", "Species Clause: Limit one of each Pokemon")
	return null

static func _speciesclause_onValidateTeam_39(battle: Variant, team: Variant = null, format: Variant = null) -> Variant:
	var speciesTable: Variant = JSSet.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if speciesTable.has(JS.getp(species, "num")):
			return ["You are limited to one of each Pokemon by Species Clause.", ("(You have more than one " + JS.getp(species, "baseSpecies") + ")")]
		speciesTable.add(JS.getp(species, "num"))
	return null

static func _nicknameclause_onValidateTeam_40(battle: Variant, team: Variant = null, format: Variant = null) -> Variant:
	var nameTable: Variant = JSSet.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var name_: Variant = JS.getp(set_, "name")
		if name_:
			if JS.seq(name_, JS.getp(JS.getp(battle, "dex").species.get_(JS.getp(set_, "species")), "baseSpecies")):
				continue
			if nameTable.has(name_):
				return ["Your Pokemon must have different nicknames.", ("(You have more than one " + name_ + ")")]
			nameTable.add(name_)
	return null

static func _beatupnicknamesmod_onBegin_41(battle: Variant) -> Variant:
	if (JS.to_num(battle.gen) <= 4):
		battle.add("rule", "Beat Up Nicknames Mod: Beat Up will not reveal any party members")
	return null

static func _itemclause_onBegin_42(battle: Variant) -> Variant:
	var _t1: Variant = battle.ruleTable.valueRules.get_("itemclause")
	battle.add("rule", ("Item Clause: Limit " + JS.string((_t1 if (_t1) else 1)) + " of each item"))
	return null

static func _itemclause_onValidateRule_43(battle: Variant, value: Variant = null) -> Variant:
	var num: Variant = JS.to_num(value)
	if (((num < 1)) or ((num > JS.to_num(JS.getp(battle, "ruleTable").maxTeamSize)))):
		JS.throw_error(JS.error(("Item Clause must be between 1 and " + JS.string(JS.getp(battle, "ruleTable").maxTeamSize) + "."), "Error"))
		return null
	return value

static func _itemclause_onValidateTeam_44(battle: Variant, team: Variant = null) -> Variant:
	var itemTable: Variant = JS.getp(battle, "dex").Multiset.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var item: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "item")])
		if not (JS.truthy(item)):
			continue
		JS.call_method(itemTable, "add", [item])
	var _t3: Variant = JS.getp(battle, "ruleTable").valueRules.get_("itemclause")
	var itemLimit: Variant = JS.to_num((_t3 if (_t3) else 1))
	var _it4: Variant = JS.iter(itemTable)
	var _i5: Variant = 0
	while _i5 < _it4.size():
		var _t6: Variant = _it4[_i5]
		var itemid: Variant = JS.getp(_t6, 0)
		var num: Variant = JS.getp(_t6, 1)
		_i5 += 1
		if (num <= itemLimit):
			continue
		return [("You are limited to " + JS.string(itemLimit) + " of each item by Item Clause."), ("(You have more than " + JS.string(itemLimit) + " " + JS.getp(JS.getp(battle, "dex").items.get_(itemid), "name") + ")")]
	return null

static func _abilityclause_onBegin_45(battle: Variant) -> Variant:
	var num: Variant = battle.ruleTable.valueRules.get_("abilityclause")
	battle.add("rule", (num + " Ability Clause: Limit " + num + " of each ability"))
	return null

static func _abilityclause_onValidateRule_46(battle: Variant, value: Variant = null) -> Variant:
	var allowedAbilities: Variant = JS.parse_int(value)
	if (allowedAbilities < 1):
		JS.throw_error(JS.error("Must allow at least 1 of each ability", "Error"))
		return null
	return null

static func _abilityclause_onValidateTeam_47(battle: Variant, team: Variant = null) -> Variant:
	if JS.seq(JS.getp(JS.getp(battle, "format"), "id"), "gen8multibility"):
		return null
	var abilityTable: Variant = JS.getp(battle, "dex").Multiset.new()
	var base: Variant = {"airlock": "cloudnine", "armortail": "queenlymajesty", "battlearmor": "shellarmor", "clearbody": "whitesmoke", "dazzling": "queenlymajesty", "emergencyexit": "wimpout", "filter": "solidrock", "gooey": "tanglinghair", "insomnia": "vitalspirit", "ironbarbs": "roughskin", "keeneye": "illuminate", "libero": "protean", "minus": "plus", "moxie": "chillingneigh", "powerofalchemy": "receiver", "propellertail": "stalwart", "teravolt": "moldbreaker", "turboblaze": "moldbreaker"}
	var num: Variant = JS.parse_int(JS.getp(battle, "ruleTable").valueRules.get_("abilityclause"))
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var ability: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "ability")])
		if not (JS.truthy(ability)):
			continue
		if JS.has_key(base, ability):
			ability = JS.getp(base, ability)
		if (JS.call_method(abilityTable, "get", [ability]) >= num):
			return [("You are limited to " + JS.string(num) + " of each ability by Ability Clause."), ("(You have more than " + JS.string(num) + " " + JS.getp(JS.getp(battle, "dex").abilities.get_(ability), "name") + " variant" + ("" if JS.seq(num, 1) else "s") + ")")]
		JS.call_method(abilityTable, "add", [ability])
	return null

static func _ohkoclause_onBegin_48(battle: Variant) -> Variant:
	battle.add("rule", "OHKO Clause: OHKO moves are banned")
	return null

static func _evasionclause_onBegin_49(battle: Variant) -> Variant:
	battle.add("rule", "Evasion Clause: Evasion abilities, items, and moves are banned")
	return null

static func _evasionabilitiesclause_onBegin_50(battle: Variant) -> Variant:
	battle.add("rule", "Evasion Abilities Clause: Evasion abilities are banned")
	return null

static func _evasionitemsclause_onBegin_51(battle: Variant) -> Variant:
	battle.add("rule", "Evasion Items Clause: Evasion items are banned")
	return null

static func _evasionmovesclause_onBegin_52(battle: Variant) -> Variant:
	battle.add("rule", "Evasion Moves Clause: Evasion moves are banned")
	return null

static func _accuracymovesclause_onBegin_53(battle: Variant) -> Variant:
	battle.add("rule", "Accuracy Moves Clause: Accuracy-lowering moves are banned")
	return null

static func _accuracytrapclause_onValidateSet_54(battle: Variant, set_: Variant = null, format: Variant = null, setHas: Variant = null, teamHas: Variant = null) -> Variant:
	var trapping: Variant = ["arenatrap", "magnetpull", "shadowtag", "block", "meanlook", "spiderweb", "anchorshot", "jawlock", "octolock", "spiritshackle", "thousandwaves"]
	var _f4: Variant = func(move: Variant = null) -> Variant:
		if JS.truthy((null if JS.nullish(JS.getp(move, "boosts")) else JS.getp(JS.getp(move, "boosts"), "accuracy"))):
			return (JS.to_num(JS.getp(JS.getp(move, "boosts"), "accuracy")) < 0)
		var _f3: Variant = func(x: Variant = null) -> Variant:
			var _t1: Variant = JS.seq(JS.getp(x, "chance"), 100)
			var _t2: Variant = ((null if JS.nullish(JS.getp(x, "boosts")) else JS.getp(JS.getp(x, "boosts"), "accuracy")) if (_t1) else _t1)
			return ((JS.to_num(JS.getp(JS.getp(x, "boosts"), "accuracy")) < 0) if JS.truthy(_t2) else _t2)
		return (null if JS.nullish(JS.getp(move, "secondaries")) else JS.call_method(JS.getp(move, "secondaries"), "some", [_f3]))
	var _f5: Variant = func(x_2: Variant = null) -> Variant:
		return JS.getp(x_2, "id")
	var accuracy: Variant = JS.map(JS.filter(JS.getp(battle, "dex").moves.all(), _f4), _f5)
	var _f6: Variant = func(x_3: Variant = null) -> Variant:
		return JS.includes(accuracy, x_3)
	var _f7: Variant = func(x_4: Variant = null) -> Variant:
		return JS.includes(trapping, x_4)
	if ((JS.some(JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID")), _f6)) and (((JS.includes(trapping, JS.call_method(battle, "toID", [JS.getp(set_, "ability")]))) or (JS.some(JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID")), _f7))))):
		return [(JS.getp(set_, "species") + " has the combination of a trapping move/ability and a guaranteed accuracy-lowering move, which is banned.")]
	return null

static func _sleepmovesclause_onBegin_55(battle: Variant) -> Variant:
	battle.add("rule", "Sleep Moves Clause: Sleep-inducing moves are banned")
	return null

static func _gravitysleepclause_onValidateTeam_56(battle: Variant, team: Variant = null) -> Variant:
	var hasOrbeetle: Variant = false
	var hasSleepMove: Variant = false
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if (((JS.getp(species, "name") == "Orbeetle")) and (JS.getp(set_, "gigantamax"))):
			hasOrbeetle = true
		if ((not (hasOrbeetle)) and ((JS.getp(species, "name") == "Orbeetle-Gmax"))):
			hasOrbeetle = true
		var _it3: Variant = JS.getp(set_, "moves")
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var moveid: Variant = _it3[_i4]
			_i4 += 1
			var move: Variant = JS.getp(battle, "dex").moves.get_(moveid)
			var hasMissChanceOrNeverMisses: Variant = ((JS.seq(JS.getp(move, "accuracy"), true)) or ((JS.to_num(JS.getp(move, "accuracy")) < 100)))
			if ((JS.seq(JS.getp(move, "status"), "slp")) and (hasMissChanceOrNeverMisses)):
				hasSleepMove = true
	if ((hasOrbeetle) and (hasSleepMove)):
		return ["The combination of inaccurate sleep move and Gigantamax Orbeetle on the same team is banned."]
	return null

static func _gravitysleepclause_onBegin_57(battle: Variant) -> Variant:
	battle.add("rule", "Gravity Sleep Clause: The combination of sleep-inducing moves with imperfect accuracy and Gravity or Gigantamax Orbeetle are banned")
	return null

static func _endlessbattleclause_onBegin_58(battle: Variant) -> Variant:
	battle.add("rule", "Endless Battle Clause: Forcing endless battles is banned")
	return null

static func _batonpassclause_onBegin_59(battle: Variant) -> Variant:
	battle.add("rule", "Baton Pass Clause: Limit one Baton Passer, can't pass Spe and other stats simultaneously")
	return null

static func _batonpassclause_onValidateSet_60(battle: Variant, set_: Variant = null, format: Variant = null, setHas: Variant = null) -> Variant:
	if not (JS.has_key(setHas, "move:batonpass")):
		return null
	var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
	var ability: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "ability")])
	var speedBoosted: Variant = false
	var nonSpeedBoosted: Variant = false
	var _it1: Variant = JS.getp(set_, "moves")
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveId: Variant = _it1[_i2]
		_i2 += 1
		var move: Variant = JS.getp(battle, "dex").moves.get_(moveId)
		if ((JS.seq(JS.getp(move, "id"), "flamecharge")) or (((JS.truthy((null if JS.nullish(JS.getp(move, "boosts")) else JS.getp(JS.getp(move, "boosts"), "spe")))) and ((JS.to_num(JS.getp(JS.getp(move, "boosts"), "spe")) > 0))))):
			speedBoosted = true
		var nonSpeedBoostedMoves: Variant = ["acupressure", "bellydrum", "chargebeam", "curse", "diamondstorm", "fellstinger", "fierydance", "flowershield", "poweruppunch", "rage", "rototiller", "skullbash", "stockpile"]
		if ((JS.includes(nonSpeedBoostedMoves, JS.getp(move, "id"))) or (((JS.truthy(JS.getp(move, "boosts"))) and (((((((((JS.truthy(JS.getp(JS.getp(move, "boosts"), "atk"))) and ((JS.to_num(JS.getp(JS.getp(move, "boosts"), "atk")) > 0)))) or (((JS.truthy(JS.getp(JS.getp(move, "boosts"), "def"))) and ((JS.to_num(JS.getp(JS.getp(move, "boosts"), "def")) > 0)))))) or (((JS.truthy(JS.getp(JS.getp(move, "boosts"), "spa"))) and ((JS.to_num(JS.getp(JS.getp(move, "boosts"), "spa")) > 0)))))) or (((JS.truthy(JS.getp(JS.getp(move, "boosts"), "spd"))) and ((JS.to_num(JS.getp(JS.getp(move, "boosts"), "spd")) > 0))))))))):
			nonSpeedBoosted = true
		if ((((JS.getp(item, "zMove")) and (JS.seq(JS.getp(move, "type"), JS.getp(item, "zMoveType"))))) and (JS.truthy((null if JS.nullish(JS.getp(move, "zMove")) else JS.getp(JS.getp(move, "zMove"), "boost"))))):
			var boosts: Variant = JS.getp(JS.getp(move, "zMove"), "boost")
			if ((JS.truthy(JS.getp(boosts, "spe"))) and ((JS.to_num(JS.getp(boosts, "spe")) > 0))):
				if not (speedBoosted):
					speedBoosted = JS.getp(move, "name")
			if ((((((((JS.truthy(JS.getp(boosts, "atk"))) and ((JS.to_num(JS.getp(boosts, "atk")) > 0)))) or (((JS.truthy(JS.getp(boosts, "def"))) and ((JS.to_num(JS.getp(boosts, "def")) > 0)))))) or (((JS.truthy(JS.getp(boosts, "spa"))) and ((JS.to_num(JS.getp(boosts, "spa")) > 0)))))) or (((JS.truthy(JS.getp(boosts, "spd"))) and ((JS.to_num(JS.getp(boosts, "spd")) > 0))))):
				if ((not (nonSpeedBoosted)) or (JS.seq(JS.getp(move, "name"), speedBoosted))):
					nonSpeedBoosted = JS.getp(move, "name")
	var speedBoostedAbilities: Variant = ["motordrive", "rattled", "speedboost", "steadfast", "weakarmor"]
	var speedBoostedItems: Variant = ["blazikenite", "eeviumz", "kommoniumz", "salacberry"]
	if ((JS.includes(speedBoostedAbilities, ability)) or (JS.includes(speedBoostedItems, JS.getp(item, "id")))):
		speedBoosted = true
	if not (speedBoosted):
		return null
	var nonSpeedBoostedAbilities: Variant = ["angerpoint", "competitive", "defiant", "download", "justified", "lightningrod", "moxie", "sapsipper", "stormdrain"]
	var nonSpeedBoostedItems: Variant = ["absorbbulb", "apicotberry", "cellbattery", "eeviumz", "ganlonberry", "keeberry", "kommoniumz", "liechiberry", "luminousmoss", "marangaberry", "petayaberry", "snowball", "starfberry", "weaknesspolicy"]
	if ((JS.includes(nonSpeedBoostedAbilities, ability)) or (JS.includes(nonSpeedBoostedItems, JS.getp(item, "id")))):
		nonSpeedBoosted = true
	if not (nonSpeedBoosted):
		return null
	if (((((not JS.seq(speedBoosted, nonSpeedBoosted))) and ((JS.type_of(speedBoosted) == "string")))) and ((JS.type_of(nonSpeedBoosted) == "string"))):
		return null
	return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + " can Baton Pass both Speed and a different stat, which is banned by Baton Pass Clause.")]

static func _onebatonpassclause_onBegin_61(battle: Variant) -> Variant:
	battle.add("rule", "One Baton Pass Clause: Limit one Baton Passer")
	return null

static func _oneboostpasserclause_onBegin_62(battle: Variant) -> Variant:
	battle.add("rule", "One Boost Passer Clause: Limit one Baton Passer that has a way to boost its stats")
	return null

static func _oneboostpasserclause_onValidateTeam_63(battle: Variant, team: Variant = null) -> Variant:
	var boostingEffects: Variant = ["acidarmor", "agility", "amnesia", "apicotberry", "barrier", "bellydrum", "bulkup", "calmmind", "cosmicpower", "curse", "defensecurl", "dragondance", "ganlonberry", "growth", "harden", "howl", "irondefense", "liechiberry", "meditate", "petayaberry", "recycle", "salacberry", "sharpen", "speedboost", "starfberry", "swordsdance", "tailglow", "withdraw"]
	var passers: Variant = 0
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		if not (JS.includes(JS.getp(set_, "moves"), "Baton Pass")):
			continue
		var passableBoosts: Variant = 0
		var item: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "item")])
		var ability: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "ability")])
		var _it3: Variant = JS.getp(set_, "moves")
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var move: Variant = _it3[_i4]
			_i4 += 1
			if JS.includes(boostingEffects, JS.call_method(battle, "toID", [move])):
				passableBoosts = passableBoosts + 1
		if JS.includes(boostingEffects, item):
			passableBoosts = passableBoosts + 1
		if JS.includes(boostingEffects, ability):
			passableBoosts = passableBoosts + 1
		if JS.seq(passableBoosts, 1):
			passers = passers + 1
		if (passableBoosts > 1):
			return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + " has Baton Pass and multiple ways to boost its stats, which is banned by One Boost Passer Clause.")]
		if (passers > 1):
			return ["Multiple Pokemon have Baton Pass and a way to boost their stats, which is banned by One Boost Passer Clause."]
	return null

static func _batonpassstatclause_onBegin_64(battle: Variant) -> Variant:
	battle.add("rule", "Baton Pass Stat Clause: No Baton Passer may have a way to boost its stats")
	return null

static func _batonpassstatclause_onValidateTeam_65(battle: Variant, team: Variant = null) -> Variant:
	var boostingEffects: Variant = ["absorbbulb", "acidarmor", "acupressure", "agility", "amnesia", "ancientpower", "angerpoint", "apicotberry", "autotomize", "barrier", "bellydrum", "bulkup", "calmmind", "cellbattery", "charge", "chargebeam", "coil", "cosmicpower", "cottonguard", "curse", "defensecurl", "defendorder", "defiant", "download", "dragondance", "fierydance", "flamecharge", "focusenergy", "ganlonberry", "growth", "harden", "honeclaws", "howl", "irondefense", "justified", "lansatberry", "liechiberry", "lightningrod", "meditate", "metalclaw", "meteormash", "motordrive", "moxie", "nastyplot", "ominouswind", "petayaberry", "quiverdance", "rage", "rattled", "rockpolish", "salacberry", "sapsipper", "sharpen", "shellsmash", "shiftgear", "silverwind", "skullbash", "speedboost", "starfberry", "steadfast", "steelwing", "stockpile", "stormdrain", "swordsdance", "tailglow", "weakarmor", "withdraw", "workup"]
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var moves: Variant = JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID"))
		if not (JS.includes(moves, "batonpass")):
			continue
		var passableBoosts: Variant = false
		var item: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "item")])
		var ability: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "ability")])
		var _f3: Variant = func(m: Variant = null) -> Variant:
			return JS.includes(boostingEffects, m)
		if ((((JS.some(moves, _f3)) or (JS.includes(boostingEffects, item)))) or (JS.includes(boostingEffects, ability))):
			passableBoosts = true
		if passableBoosts:
			return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + " has Baton Pass and a way to boost its stats, which is banned by Baton Pass Stat Clause.")]
	return null

static func _speedpassclause_onBegin_66(battle: Variant) -> Variant:
	battle.add("rule", "Baton Pass Stat Clause: No Baton Passer may have a way to boost its Speed")
	return null

static func _speedpassclause_onValidateTeam_67(battle: Variant, team: Variant = null) -> Variant:
	var boostingEffects: Variant = ["agility", "dragondance", "ancientpower", "silverwind", "salacberry", "speedboost", "starfberry"]
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var moves: Variant = JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID"))
		if not (JS.includes(moves, "batonpass")):
			continue
		var passableBoosts: Variant = false
		var item: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "item")])
		var ability: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "ability")])
		var _f3: Variant = func(m: Variant = null) -> Variant:
			return JS.includes(boostingEffects, m)
		if ((((JS.some(moves, _f3)) or (JS.includes(boostingEffects, item)))) or (JS.includes(boostingEffects, ability))):
			passableBoosts = true
		if passableBoosts:
			return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + " has Baton Pass and a way to boost its Speed, which is banned by Speed Pass Clause.")]
	return null

static func _batonpasstrapclause_onValidateTeam_68(battle: Variant, team: Variant = null, format: Variant = null, teamHas: Variant = null) -> Variant:
	var trappingMoves: Variant = ["block", "fairylock", "meanlook", "octolock", "spiderweb"]
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		if not (JS.includes(JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID")), "batonpass")):
			continue
		var _f3: Variant = func(move: Variant = null) -> Variant:
			return JS.includes(trappingMoves, JS.call_method(battle, "toID", [move]))
		if not (JS.some(JS.getp(set_, "moves"), _f3)):
			continue
		var name_: Variant = ((JS.getp(set_, "name") + " (" + JS.getp(set_, "species") + ")") if JS.getp(set_, "name") else JS.getp(set_, "species"))
		return [(name_ + " has Baton Pass and a way to pass trapping, which is banned.")]
	return null

static func _batonpassstattrapclause_onBegin_69(battle: Variant) -> Variant:
	battle.add("rule", "Baton Pass Stat Trap Clause: No Baton Passer may have a way to boost stats or trap Pokemon")
	return null

static func _batonpassstattrapclause_onValidateTeam_70(battle: Variant, team: Variant = null) -> Variant:
	var statBoostOrTrapping: Variant = JS.map(["Acid Armor", "Acupressure", "Agility", "Amnesia", "Ancient Power", "Assist", "Barrier", "Belly Drum", "Block", "Bulk Up", "Calm Mind", "Charge", "Charge Beam", "Cosmic Power", "Curse", "Defend Order", "Defense Curl", "Dragon Dance", "Growth", "Guard Swap", "Harden", "Heart Swap", "Howl", "Iron Defense", "Ingrain", "Mean Look", "Meteor Mash", "Meditate", "Metal Claw", "Nasty Plot", "Ominous Wind", "Power Trick", "Psych Up", "Rage", "Recycle", "Rock Polish", "Sharpen", "Silver Wind", "Skull Bash", "Spider Web", "Steel Wing", "Stockpile", "Swords Dance", "Tail Glow", "Withdraw", "Speed Boost", "Apicot Berry", "Ganlon Berry", "Liechi Berry", "Petaya Berry", "Salac Berry", "Starf Berry", "Kee Berry", "Maranga Berry", "Weakness Policy", "Blunder Policy", "Luminiscent Moss", "Snowball", "Throat Spray", "Mirror Herb", "Adrenaline Orb"], JS.getp(battle, "toID"))
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		if not (JS.includes(JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID")), "batonpass")):
			continue
		var passableBoosts: Variant = false
		var item: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "item")])
		var ability: Variant = JS.call_method(battle, "toID", [JS.getp(set_, "ability")])
		var _it3: Variant = JS.getp(set_, "moves")
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var move: Variant = _it3[_i4]
			_i4 += 1
			if JS.includes(statBoostOrTrapping, JS.call_method(battle, "toID", [move])):
				passableBoosts = true
		if JS.includes(statBoostOrTrapping, item):
			passableBoosts = true
		if JS.includes(statBoostOrTrapping, ability):
			passableBoosts = true
		if passableBoosts:
			return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + " has Baton Pass and a way to boost its stats or pass trapping, which is banned by Baton Pass Stat Trap Clause.")]
	return null

static func _cfzclause_onBegin_71(battle: Variant) -> Variant:
	battle.add("rule", "CFZ Clause: Crystal-free Z-Moves are banned")
	return null

static func _zmoveclause_onValidateSet_72(battle: Variant, set_: Variant = null) -> Variant:
	var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
	if JS.getp(item, "zMove"):
		return [((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")) + "'s item " + JS.getp(item, "name") + " is banned by Z-Move Clause.")]
	return null

static func _zmoveclause_onBegin_73(battle: Variant) -> Variant:
	battle.add("rule", "Z-Move Clause: Z-Moves are banned")
	return null

static func _notfullyevolved_onValidateSet_74(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	if not (JS.getp(species, "nfe")):
		return [(JS.getp(set_, "species") + " cannot evolve.")]
	return null

static func _hppercentagemod_onBegin_75(battle: Variant) -> Variant:
	battle.add("rule", "HP Percentage Mod: HP is shown in percentages")
	battle.reportPercentages = true
	return null

static func _exacthpmod_onBegin_76(battle: Variant) -> Variant:
	battle.add("rule", "Exact HP Mod: Exact HP is shown")
	battle.reportExactHP = true
	return null

static func _cancelmod_onBegin_77(battle: Variant) -> Variant:
	battle.supportCancel = true
	return null

static func _sleepclausemod_onBegin_78(battle: Variant) -> Variant:
	battle.add("rule", "Sleep Clause Mod: Limit one foe put to sleep")
	return null

static func _sleepclausemod_onSetStatus_79(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.isAlly(target)):
		return null
	if JS.seq(JS.getp(status, "id"), "slp"):
		var _it1: Variant = target.side.pokemon
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var pokemon: Variant = _it1[_i2]
			_i2 += 1
			if ((JS.truthy(pokemon.hp)) and (JS.seq(pokemon.status, "slp"))):
				if not (JS.truthy((null if JS.nullish(JS.getp(pokemon.statusState, "source")) else JS.call_method(JS.getp(pokemon.statusState, "source"), "isAlly", [pokemon])))):
					battle.add("-message", "Sleep Clause Mod activated.")
					battle.hint("Sleep Clause Mod prevents players from putting more than one of their opponent's Pokemon to sleep at a time")
					return false
	return null

static func _stadiumsleepclause_onBegin_80(battle: Variant) -> Variant:
	battle.add("rule", "Stadium Sleep Clause: Limit one foe put to sleep")
	return null

static func _stadiumsleepclause_onSetStatus_81(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.isAlly(target)):
		return null
	if JS.seq(JS.getp(status, "id"), "slp"):
		var _it1: Variant = target.side.pokemon
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var pokemon: Variant = _it1[_i2]
			_i2 += 1
			if ((JS.truthy(pokemon.hp)) and (JS.seq(pokemon.status, "slp"))):
				battle.add("-message", "Sleep Clause activated. (In official formats, Sleep Clause activates if any of the opponent's Pokemon are asleep, even if self-inflicted from Rest)")
				return false
	return null

static func _switchpriorityclausemod_onBegin_82(battle: Variant) -> Variant:
	battle.add("rule", "Switch Priority Clause Mod: Faster Pokemon switch first")
	return null

static func _desyncclausemod_onBegin_83(battle: Variant) -> Variant:
	battle.add("rule", "Desync Clause Mod: Desyncs resolve to link battle behavior from the acting player's perspective.")
	return null

static func _deoxyscamouflageclausemod_onBegin_84(battle: Variant) -> Variant:
	battle.add("rule", "Deoxys Camouflage Clause Mod: Reveals the Deoxys forme when it is sent in battle.")
	return null

static func _freezeclausemod_onBegin_85(battle: Variant) -> Variant:
	battle.add("rule", "Freeze Clause Mod: Limit one foe frozen")
	return null

static func _freezeclausemod_onSetStatus_86(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.isAlly(target)):
		return null
	if JS.seq(JS.getp(status, "id"), "frz"):
		var _it1: Variant = target.side.pokemon
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var pokemon: Variant = _it1[_i2]
			_i2 += 1
			if JS.seq(pokemon.status, "frz"):
				battle.add("-message", "Freeze Clause activated.")
				return false
	return null

static func _nofreezemod_onBegin_87(battle: Variant) -> Variant:
	battle.add("rule", "No Freeze Mod: Moves can't freeze Pokemon")
	return null

static func _nofreezemod_onSetStatus_88(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "frz"):
		battle.add("-message", "No Freeze Mod activated.")
		return false
	return null

static func _sametypeclause_onBegin_89(battle: Variant) -> Variant:
	battle.add("rule", "Same Type Clause: Pokemon in a team must share a type")
	return null

static func _sametypeclause_onValidateTeam_90(battle: Variant, team: Variant = null) -> Variant:
	var typeTable: Variant = []
	var _it1: Variant = JS.iter(JS.entries_of(team))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var i: Variant = JS.getp(_t3, 0)
		var set_: Variant = JS.getp(_t3, 1)
		_i2 += 1
		var species: Variant = [JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))]
		if not (JS.truthy(JS.getp(species[0], "types"))):
			return [("Invalid Pokemon " + (JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")))]
		if JS.seq(i, 0):
			typeTable = JS.getp(species[0], "types")
		else:
			var _f4: Variant = func(type: Variant = null) -> Variant:
				return JS.includes(JS.getp(species[0], "types"), type)
			typeTable = JS.filter(typeTable, _f4)
		var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
		if (null if JS.nullish(JS.getp(item, "megaStone")) else JS.getp(JS.getp(item, "megaStone"), JS.getp(species[0], "name"))):
			species[0] = JS.getp(battle, "dex").species.get_(JS.getp(JS.getp(item, "megaStone"), JS.getp(species[0], "name")))
			var _f5: Variant = func(type_2: Variant = null) -> Variant:
				return JS.includes(JS.getp(species[0], "types"), type_2)
			typeTable = JS.filter(typeTable, _f5)
		if ((JS.seq(JS.getp(item, "id"), "ultranecroziumz")) and ((JS.getp(species[0], "baseSpecies") == "Necrozma"))):
			species[0] = JS.getp(battle, "dex").species.get_("Necrozma-Ultra")
			var _f6: Variant = func(type_3: Variant = null) -> Variant:
				return JS.includes(JS.getp(species[0], "types"), type_3)
			typeTable = JS.filter(typeTable, _f6)
		if not (JS.truthy(typeTable.size())):
			return ["Your team must share a type."]
	var _it7: Variant = team
	var _i8: Variant = 0
	while _i8 < _it7.size():
		var set__2: Variant = _it7[_i8]
		_i8 += 1
		if ((((((JS.seq(JS.getp(battle, "gen"), 9)) and (JS.getp(set__2, "teraType")))) and (not (JS.includes(typeTable, JS.getp(set__2, "teraType")))))) and (JS.call_method(JS.getp(battle, "ruleTable"), "has", ["enforcesameteratype"]))):
			return [(JS.getp(set__2, "species") + "'s Tera Type must match the team's type.")]
	return null

static func _samecolorclause_onBegin_91(battle: Variant) -> Variant:
	battle.add("rule", "Same Color Clause: Pokemon in a team must be the same color")
	return null

static func _samecolorclause_onValidateTeam_92(battle: Variant, team: Variant = null) -> Variant:
	var color: Variant = ""
	var _it1: Variant = JS.iter(JS.entries_of(team))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var i: Variant = JS.getp(_t3, 0)
		var set_: Variant = JS.getp(_t3, 1)
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if not (JS.getp(species, "color")):
			return [("Invalid Pokemon " + (JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")))]
		if ((color) and ((not JS.seq(JS.getp(species, "color"), color)))):
			return ["All Pokemon must share a color."]
		color = JS.getp(species, "color")
		var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
		if (null if JS.nullish(JS.getp(item, "megaStone")) else JS.getp(JS.getp(item, "megaStone"), JS.getp(species, "name"))):
			species = JS.getp(battle, "dex").species.get_(JS.getp(JS.getp(item, "megaStone"), JS.getp(species, "name")))
			color = JS.getp(species, "color")
		if ((JS.seq(JS.getp(item, "id"), "ultranecroziumz")) and ((JS.getp(species, "baseSpecies") == "Necrozma"))):
			species = JS.getp(battle, "dex").species.get_("Necrozma-Ultra")
			color = JS.getp(species, "color")
	return null

static func _sameletterclause_onValidateTeam_93(battle: Variant, team: Variant = null) -> Variant:
	var requiredLetter: Variant = JS.NULL
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		var match_: Variant = JS.regex("^[A-Za-z]", "").exec(JS.getp(species, "name"))
		if not (JS.truthy(match_)):
			return [(JS.getp(species, "name") + " cannot be used, as its name does not begin with a valid English letter.")]
		var firstLetter: Variant = JS.getp(match_, 0).to_upper()
		if not (requiredLetter):
			requiredLetter = firstLetter
		elif (not JS.seq(firstLetter, requiredLetter)):
			return [("All Pokemon must belong to species starting with the same letter (currently: " + requiredLetter + "); " + JS.getp(species, "name") + " starts with " + firstLetter + ".")]
	return null

static func _megarayquazaclause_onBegin_94(battle: Variant) -> Variant:
	battle.add("rule", "Mega Rayquaza Clause: You cannot mega evolve Rayquaza")
	var _it1: Variant = battle.getAllPokemon()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(JS.getp(pokemon.species, "id"), "rayquaza"):
			pokemon.canMegaEvo = JS.NULL
			if not (JS.call_method(battle.ruleTable, "has", ["terastalclause"])):
				pokemon.canTerastallize = battle.actions.canTerastallize(pokemon)
	return null

static func _dynamaxclause_onValidateSet_95(battle: Variant, set_: Variant = null) -> Variant:
	if JS.getp(set_, "gigantamax"):
		return [("Your set for " + JS.getp(set_, "species") + " is flagged as Gigantamax, but Gigantamaxing is disallowed"), "(If this was a mistake, disable Gigantamaxing on the set.)"]
	return null

static func _dynamaxclause_onBegin_96(battle: Variant) -> Variant:
	var _it1: Variant = battle.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		side.dynamaxUsed = true
	battle.add("rule", "Dynamax Clause: You cannot dynamax")
	return null

static func _terastalclause_onBegin_97(battle: Variant) -> Variant:
	var _it1: Variant = battle.getAllPokemon()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		pokemon.canTerastallize = JS.NULL
	battle.add("rule", "Terastal Clause: You cannot Terastallize")
	return null

static func _inversemod_onBegin_98(battle: Variant) -> Variant:
	battle.add("rule", "Inverse Mod: Weaknesses become resistances, while resistances and immunities become weaknesses.")
	return null

static func _inversemod_onEffectiveness_99(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq((null if JS.nullish(move) else JS.getp(move, "id")), "freezedry")) and ((type == "Water"))):
		return null
	if ((JS.truthy(move)) and (not (battle.dex.getImmunity(move, type)))):
		return 1
	if JS.truthy(typeMod):
		return (-typeMod)
	return null

static func _minsourcegen_onValidateRule_100(battle: Variant, value: Variant = null) -> Variant:
	var minSourceGen: Variant = JS.parse_int(value)
	if (minSourceGen > JS.to_num(JS.getp(battle, "dex").gen)):
		JS.throw_error(JS.error(("Invalid generation " + JS.string(minSourceGen) + JS.getp(battle, "ruleTable").blame("minsourcegen") + " for a Gen " + JS.string(JS.getp(battle, "dex").gen) + " format (" + JS.getp(JS.getp(battle, "format"), "name") + ")"), "Error"))
		return null
	return null

static func _omunobtainablemoves_onValidateRule_101(battle: Variant) -> Variant:
	if not (JS.truthy((null if JS.nullish(JS.getp(battle, "ruleTable").checkCanLearn) else JS.getp(JS.getp(battle, "ruleTable").checkCanLearn, 0)))):
		JS.throw_error(JS.error(("A format with the \"OM Unobtainable Moves\"" + JS.getp(battle, "ruleTable").blame("omunobtainablemoves") + " rule must also have a special move legality rule."), "Error"))
		return null
	return null

static func _stabmonsmovelegality_checkCanLearn_102(battle: Variant, move: Variant = null, species: Variant = null, setSources: Variant = null, set_: Variant = null) -> Variant:
	var nonstandard: Variant = ((JS.seq(JS.getp(move, "isNonstandard"), "Past")) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", ["natdexmod"]))))
	if ((((((not (nonstandard)) and (not (JS.getp(move, "isZ"))))) and (not (JS.getp(move, "isMax"))))) and (not (JS.getp(battle, "ruleTable").isRestricted(("move:" + JS.string(JS.getp(move, "id"))))))):
		var speciesTypes: Variant = []
		var moveTypes: Variant = []
		var minObtainableSpeciesGen: Variant = (JS.getp(battle, "dex").gen if (((JS.getp(battle, "dex").currentMod == "gen8bdsp")) or (((JS.seq(JS.getp(battle, "dex").gen, 9)) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", ["natdexmod"])))))) else JS.getp(species, "gen"))
		var i: Variant = JS.getp(battle, "dex").gen
		while (((i >= minObtainableSpeciesGen)) and ((i >= JS.to_num(JS.getp(move, "gen"))))):
			var dex: Variant = JS.getp(battle, "dex").forGen(i)
			moveTypes.append(JS.getp(dex.moves.get_(JS.getp(move, "name")), "type"))
			var pokemon: Variant = dex.species.get_(JS.getp(species, "name"))
			if ((JS.getp(pokemon, "forme")) or (JS.truthy(JS.getp(pokemon, "otherFormes")))):
				var baseSpecies: Variant = dex.species.get_(JS.getp(pokemon, "baseSpecies"))
				var originalForme: Variant = dex.species.get_((JS.getp(pokemon, "changesFrom") if (JS.getp(pokemon, "changesFrom")) else JS.getp(pokemon, "name")))
				JS.push(speciesTypes, JS.iter(JS.getp(originalForme, "types")))
				if JS.truthy(JS.getp(baseSpecies, "otherFormes")):
					var _it1: Variant = JS.getp(baseSpecies, "otherFormes")
					var _i2: Variant = 0
					while _i2 < _it1.size():
						var formeName: Variant = _it1[_i2]
						_i2 += 1
						if JS.getp(baseSpecies, "prevo"):
							var prevo: Variant = dex.species.get_(JS.getp(baseSpecies, "prevo"))
							if JS.includes(JS.getp(prevo, "evos"), formeName):
								continue
						var forme: Variant = dex.species.get_(formeName)
						if ((JS.seq(JS.getp(forme, "changesFrom"), JS.getp(originalForme, "name"))) and (not (JS.truthy(JS.getp(forme, "battleOnly"))))):
							JS.push(speciesTypes, JS.iter(JS.getp(forme, "types")))
			else:
				JS.push(speciesTypes, JS.iter(JS.getp(pokemon, "types")))
			var prevo_2: Variant = JS.getp(pokemon, "prevo")
			while prevo_2:
				var prevoSpecies: Variant = dex.species.get_(prevo_2)
				JS.push(speciesTypes, JS.iter(JS.getp(prevoSpecies, "types")))
				prevo_2 = JS.getp(prevoSpecies, "prevo")
			i = i - 1
		var _f3: Variant = func(m: Variant = null) -> Variant:
			return JS.includes(speciesTypes, m)
		if JS.some(moveTypes, _f3):
			return JS.NULL
	return JS.call_method(battle, "checkCanLearn", [move, species, setSources, set_])

static func _alphabetcupmovelegality_checkCanLearn_103(battle: Variant, move: Variant = null, species: Variant = null, setSources: Variant = null, set_: Variant = null) -> Variant:
	var nonstandard: Variant = ((JS.seq(JS.getp(move, "isNonstandard"), "Past")) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", ["natdexmod"]))))
	if ((((((not (nonstandard)) and (not (JS.getp(move, "isZ"))))) and (not (JS.getp(move, "isMax"))))) and (not (JS.getp(battle, "ruleTable").isRestricted(("move:" + JS.string(JS.getp(move, "id"))))))):
		var letters: Variant = [JS.call_method(JS.getp(species, "id"), "charAt", [0])]
		var prevo: Variant = JS.getp(species, "prevo")
		if JS.seq(JS.getp(species, "changesFrom"), "Silvally"):
			prevo = "Type: Null"
		while prevo:
			var prevoSpecies: Variant = JS.getp(battle, "dex").species.get_(prevo)
			letters.append(JS.call_method(JS.getp(prevoSpecies, "id"), "charAt", [0]))
			prevo = JS.getp(prevoSpecies, "prevo")
		if JS.includes(letters, JS.call_method(JS.getp(move, "id"), "charAt", [0])):
			return JS.NULL
	return JS.call_method(battle, "checkCanLearn", [move, species, setSources, set_])

static func _sketchmonsmovelegality_checkCanLearn_104(battle: Variant, move: Variant = null, species: Variant = null, lsetData: Variant = null, set_: Variant = null) -> Variant:
	var problem: Variant = JS.call_method(battle, "checkCanLearn", [move, species, lsetData, set_])
	if not (problem):
		return JS.NULL
	if ((((JS.getp(move, "isZ")) or (JS.getp(move, "isMax")))) or (JS.getp(battle, "ruleTable").isRestricted(("move:" + JS.string(JS.getp(move, "id")))))):
		return problem
	var sketchMove: Variant = JS.getp((set_), "sketchMove")
	if ((JS.truthy(sketchMove)) and ((not JS.seq(sketchMove, JS.getp(move, "name"))))):
		return (" already has " + JS.string(sketchMove) + " as a sketched move.\n(" + JS.getp(species, "name") + " doesn't learn " + JS.getp(move, "name") + ".)")
	JS.setp((set_), "sketchMove", JS.getp(move, "name"))
	return JS.NULL

static func _sketchmonsmovelegality_onValidateTeam_105(battle: Variant, team: Variant = null) -> Variant:
	var sketches: Variant = JS.getp(battle, "dex").Multiset.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(JS.getp((set_), "sketchMove")):
			JS.call_method(sketches, "add", [JS.getp((set_), "sketchMove")])
	var _f4: Variant = func(_p3: Variant = null) -> Variant:
		var moveName: Variant = JS.getp(_p3, 0)
		var count: Variant = JS.getp(_p3, 1)
		return (count > 1)
	var overSketched: Variant = JS.filter(([] + JS.iter(JS.call_method(sketches, "entries", []))), _f4)
	if JS.truthy(overSketched.size()):
		var _f6: Variant = func(_p5: Variant = null) -> Variant:
			var moveName_2: Variant = JS.getp(_p5, 0)
			var count_2: Variant = JS.getp(_p5, 1)
			return (("You are limited to 1 of " + moveName_2 + " by Sketch Clause.\n(You have sketched " + moveName_2 + " " + JS.string(count_2) + " times.)"))
		return JS.map(overSketched, _f6)
	return null

static func _camomonsmod_onBegin_106(battle: Variant) -> Variant:
	battle.add("rule", "Camomons Mod: Pokemon have their types set to match their first two moves.")
	return null

static func _camomonsmod_onModifySpecies_107(battle: Variant, species: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if not (target):
		return null
	if ((JS.truthy(effect)) and (JS.includes(["imposter", "transform"], JS.getp(effect, "id")))):
		return null
	var _f1: Variant = func(move: Variant = null) -> Variant:
		return JS.getp(battle.dex.moves.get_(JS.getp(move, "id")), "type")
	var types: Variant = ([] + JS.iter(JSSet.new(JS.map(JS.arr_slice(target.baseMoveSlots, 0, 2), _f1))))
	return JS.merge([species, {"types": types}])

static func _camomonsmod_onSwitchIn_108(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "typechange", JS.join(((pokemon.illusion if (pokemon.illusion) else pokemon)).getTypes(true), "/"), "[silent]", "[from] format: Camomons Mod")
	return null

static func _camomonsmod_onAfterMega_109(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "typechange", JS.join(((pokemon.illusion if (pokemon.illusion) else pokemon)).getTypes(true), "/"), "[silent]", "[from] format: Camomons Mod")
	return null

static func _nfeclause_onValidateSet_110(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
	if JS.getp(species, "nfe"):
		if JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+pokemon:" + JS.string(JS.getp(species, "id")))]):
			return null
		return [(JS.getp(set_, "species") + " is banned due to NFE Clause.")]
	return null

static func _gemsclause_onValidateSet_111(battle: Variant, set_: Variant = null) -> Variant:
	if not (JS.getp(set_, "item")):
		return null
	var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
	if JS.getp(item, "isGem"):
		if JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+item:" + JS.string(JS.getp(item, "id")))]):
			return null
		return [(JS.getp(item, "name") + " is banned due to Gems Clause.")]
	return null

static func _mimicglitchclause_onBegin_112(battle: Variant) -> Variant:
	battle.add("rule", "Mimic Glitch Clause: Pokemon that learn Assist, Copycat, Metronome, Mimic, or Transform can have any move.")
	return null

static func _pomegglitchclause_onBegin_113(battle: Variant) -> Variant:
	battle.add("rule", "Pomeg Glitch Clause: Gen 3 Pokemon at level 5+ can have any of their level-up moves.")
	return null

static func _formeclause_onBegin_114(battle: Variant) -> Variant:
	battle.add("rule", "Forme Clause: Limit one of each forme of a Pokemon")
	return null

static func _formeclause_onValidateTeam_115(battle: Variant, team: Variant = null) -> Variant:
	var formeTable: Variant = JSSet.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if (not JS.seq(JS.getp(species, "name"), JS.getp(species, "baseSpecies"))):
			var baseSpecies: Variant = JS.getp(battle, "dex").species.get_(JS.getp(species, "baseSpecies"))
			if ((JS.seq(JS.join(JS.getp(species, "types"), "/"), JS.join(JS.getp(baseSpecies, "types"), "/"))) and (JS.seq(JS.join(JS.values(JS.getp(species, "baseStats")), "/"), JS.join(JS.values(JS.getp(baseSpecies, "baseStats")), "/")))):
				species = baseSpecies
		if formeTable.has(JS.getp(species, "name")):
			return ["You are limited to one of each forme of a Pokemon by Forme Clause.", ("(You have more than one of " + JS.getp(species, "name") + ")")]
		formeTable.add(JS.getp(species, "name"))
	return null

static func _350cupmod_onBegin_116(battle: Variant) -> Variant:
	battle.add("rule", "350 Cup Mod: If a Pokemon's BST is 350 or lower, all of its stats get doubled.")
	return null

static func _350cupmod_onModifySpecies_117(battle: Variant, species: Variant = null) -> Variant:
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	if (JS.to_num(JS.getp(newSpecies, "bst")) <= 350):
		JS.setp(newSpecies, "bst", 0)
		for _k1: Variant in JS.keys(JS.getp(newSpecies, "baseStats")):
			var stat: Variant = _k1
			JS.setp(JS.getp(newSpecies, "baseStats"), stat, JS.call_fn(battle.clampIntRange, battle, [(JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), stat)) * 2), 1, 255]))
			JS.setp(newSpecies, "bst", JS.add(JS.getp(newSpecies, "bst"), JS.getp(JS.getp(newSpecies, "baseStats"), stat)))
	return newSpecies

static func _flippedmod_onBegin_118(battle: Variant) -> Variant:
	battle.add("rule", "Flipped Mod: Pokemon have their stats flipped (HP becomes Spe, vice versa).")
	return null

static func _flippedmod_onModifySpecies_119(battle: Variant, species: Variant = null) -> Variant:
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	var reversedNums: Variant = JS.call_method(JS.values(JS.getp(newSpecies, "baseStats")), "reverse", [])
	var _it1: Variant = JS.iter(JS.entries_of(JS.keys(JS.getp(newSpecies, "baseStats"))))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var i: Variant = JS.getp(_t3, 0)
		var statName: Variant = JS.getp(_t3, 1)
		_i2 += 1
		JS.setp(JS.getp(newSpecies, "baseStats"), statName, JS.getp(reversedNums, i))
	return newSpecies

static func _scalemonsmod_onBegin_120(battle: Variant) -> Variant:
	battle.add("rule", "Scalemons Mod: Every Pokemon's stats, barring HP, are scaled to come as close to a BST of 600 as possible")
	return null

static func _scalemonsmod_onModifySpecies_121(battle: Variant, species: Variant = null) -> Variant:
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	var bstWithoutHp: Variant = (JS.to_num(JS.getp(newSpecies, "bst")) - JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), "hp")))
	var scale: Variant = (600 - JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), "hp")))
	JS.setp(newSpecies, "bst", JS.getp(JS.getp(newSpecies, "baseStats"), "hp"))
	for _k1: Variant in JS.keys(JS.getp(newSpecies, "baseStats")):
		var stat: Variant = _k1
		if (stat == "hp"):
			continue
		JS.setp(JS.getp(newSpecies, "baseStats"), stat, JS.call_fn(battle.clampIntRange, battle, [JS.div((JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), stat)) * scale), bstWithoutHp), 1, 255]))
		JS.setp(newSpecies, "bst", JS.add(JS.getp(newSpecies, "bst"), JS.getp(JS.getp(newSpecies, "baseStats"), stat)))
	return newSpecies

static func _teamtypepreview_onTeamPreview_122(battle: Variant) -> Variant:
	battle.add("clearpoke")
	var _it1: Variant = battle.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = side.pokemon
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var pokemon: Variant = _it3[_i4]
			_i4 += 1
			var details: Variant = JS.replace(JS.replace(pokemon.details, ", shiny", ""), JS.regex("(Arceus|Greninja|Gourgeist|Pumpkaboo|Silvally|Urshifu)(-[a-zA-Z?-]+)?", "g"), "$1-*")
			battle.add("poke", pokemon.side.id, details, "")
		var buf: Variant = "raw|"
		var _it5: Variant = side.pokemon
		var _i6: Variant = 0
		while _i6 < _it5.size():
			var pokemon_2: Variant = _it5[_i6]
			_i6 += 1
			if not (buf.ends_with("|")):
				buf = buf + "/</span>&#8203;"
			buf = buf + ("<span style=\"white-space:nowrap\"><psicon pokemon=\"" + JS.string(JS.getp(pokemon_2.species, "id")) + "\" />")
			var _it7: Variant = JS.getp(pokemon_2.species, "types")
			var _i8: Variant = 0
			while _i8 < _it7.size():
				var type: Variant = _it7[_i8]
				_i8 += 1
				buf = buf + ("<psicon type=\"" + type + "\" /> ")
		battle.add((buf + "</span>"))
	battle.makeRequest("teampreview")
	return null

static func _openteamsheets_onValidateRule_123(battle: Variant) -> Variant:
	if not (((JS.call_method(JS.getp(battle, "ruleTable"), "has", ["teampreview"])) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", ["teamtypepreview"])))):
		JS.throw_error(JS.error(("The \"Open Team Sheets\" rule" + JS.getp(battle, "ruleTable").blame("openteamsheets") + " requires Team Preview."), "Error"))
		return null
	return null

static func _openteamsheets_onTeamPreview_124(battle: Variant) -> Variant:
	var msg: Variant = "uhtml|otsrequest|<button name=\"send\" value=\"/acceptopenteamsheets\" class=\"button\" style=\"margin-right: 10px;\"><strong>Accept Open Team Sheets</strong></button><button name=\"send\" value=\"/rejectopenteamsheets\" class=\"button\" style=\"margin-top: 10px\"><strong>Deny Open Team Sheets</strong></button>"
	var _it1: Variant = battle.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		battle.addSplit(side.id, [msg])
	return null

static func _openteamsheets_onBattleStart_125(battle: Variant) -> Variant:
	var _it1: Variant = battle.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		battle.addSplit(side.id, ["uhtmlchange|otsrequest|"])
	return null

static func _forceopenteamsheets_onValidateRule_126(battle: Variant) -> Variant:
	if not (((JS.call_method(JS.getp(battle, "ruleTable"), "has", ["teampreview"])) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", ["teamtypepreview"])))):
		JS.throw_error(JS.error(("The \"Force Open Team Sheets\" rule" + JS.getp(battle, "ruleTable").blame("forceopenteamsheets") + " requires Team Preview."), "Error"))
		return null
	return null

static func _forceopenteamsheets_onTeamPreview_127(battle: Variant) -> Variant:
	battle.showOpenTeamSheets()
	return null

static func _aaarestrictedabilities_onValidateSet_128(battle: Variant, set_: Variant = null) -> Variant:
	var ability: Variant = JS.getp(battle, "dex").abilities.get_(JS.getp(set_, "ability"))
	if JS.getp(battle, "ruleTable").isRestricted(("ability:" + JS.string(JS.getp(ability, "id")))):
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if not (JS.includes(JS.values(JS.getp(species, "abilities")), JS.getp(ability, "name"))):
			return [("The Ability \"" + JS.getp(ability, "name") + "\" is restricted."), ("(Only Pokemon that get " + JS.getp(ability, "name") + " naturally can use it.)")]
	return null

static func _eventmovesclause_onBegin_129(battle: Variant) -> Variant:
	battle.add("rule", "Event Moves Clause: Event-only moves are banned")
	return null

static func _eventmovesclause_onValidateSet_130(battle: Variant, set_: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(set_, "moves"))):
		return null
	var _f1: Variant = func(move: Variant = null) -> Variant:
		return [JS.call_method(battle, "toID", [move]), []]
	var moveSources: Variant = JS.from_entries(JS.map(JS.getp(set_, "moves"), _f1))
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	var _it2: Variant = JS.getp(battle, "dex").species.getFullLearnset(JS.getp(species, "id"))
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var _t4: Variant = _it2[_i3]
		var learnset: Variant = JS.getp(_t4, "learnset")
		_i3 += 1
		for _k5: Variant in JS.keys(moveSources):
			var moveid: Variant = _k5
			JS.push(JS.getp(moveSources, moveid), JS.iter(((JS.getp(learnset, moveid) if JS.truthy(JS.getp(learnset, moveid)) else []))))
	var problems: Variant = []
	var _it6: Variant = JS.getp(set_, "moves")
	var _i7: Variant = 0
	while _i7 < _it6.size():
		var move_2: Variant = _it6[_i7]
		_i7 += 1
		var sources: Variant = JS.getp(moveSources, JS.call_method(battle, "toID", [move_2]))
		var _f8: Variant = func(learned: Variant = null) -> Variant:
			return learned.contains("S")
		if ((JS.truthy((null if JS.nullish(sources) else sources.size()))) and (JS.every(sources, _f8))):
			problems.append((JS.getp(species, "name") + "'s move " + move_2 + " is obtainable only through events."))
	if JS.truthy(problems.size()):
		problems.append("(Event-only moves are banned.)")
	return problems

static func _maxtotallevel_onValidateTeam_131(battle: Variant, team: Variant = null) -> Variant:
	var pickedTeamSize: Variant = (JS.getp(battle, "ruleTable").pickedTeamSize if JS.truthy(JS.getp(battle, "ruleTable").pickedTeamSize) else team.size())
	var maxTotalLevel: Variant = JS.getp(battle, "ruleTable").maxTotalLevel
	if JS.is_null(maxTotalLevel):
		JS.throw_error(JS.error("No maxTotalLevel specified.", "Error"))
		return null
	var teamLevels: Variant = []
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		teamLevels.append(JS.getp(set_, "level"))
	var _f3: Variant = func(a: Variant = null, b: Variant = null) -> Variant:
		return (a - b)
	JS.sort(teamLevels, _f3)
	var totalLowestLevels: Variant = 0
	var i: Variant = 0
	while (i < pickedTeamSize):
		totalLowestLevels = totalLowestLevels + JS.getp(teamLevels, i)
		i = i + 1
	if (totalLowestLevels > maxTotalLevel):
		var thePokemon: Variant = (("all " + JS.string(team.size()) + " Pokemon") if JS.seq(pickedTeamSize, team.size()) else ("the " + JS.string(pickedTeamSize) + " lowest-leveled Pokemon"))
		return [("The combined levels of " + thePokemon + " of your team is " + JS.string(totalLowestLevels) + ", above the format's total level limit of " + JS.string(maxTotalLevel) + JS.getp(battle, "ruleTable").blame("maxtotallevel") + ".")]
	var minTotalWithHighestLevel: Variant = JS.getp(teamLevels, (teamLevels.size() - 1))
	var i_2: Variant = 0
	while (i_2 < (pickedTeamSize - 1)):
		minTotalWithHighestLevel = minTotalWithHighestLevel + JS.getp(teamLevels, i_2)
		i_2 = i_2 + 1
	if (minTotalWithHighestLevel > maxTotalLevel):
		return [("Your highest level Pokemon is unusable, because there's no way to create a team with it whose total level is less than the format's total level limit of " + JS.string(maxTotalLevel) + JS.getp(battle, "ruleTable").blame("maxtotallevel") + ".")]
	return null

static func _maxtotallevel_onValidateRule_132(battle: Variant, value: Variant = null) -> Variant:
	var ruleTable: Variant = JS.getp(battle, "ruleTable")
	var maxTotalLevel: Variant = ruleTable.maxTotalLevel
	var maxTeamSize: Variant = (ruleTable.pickedTeamSize if JS.truthy(ruleTable.pickedTeamSize) else ruleTable.maxTeamSize)
	var maxTeamSizeBlame: Variant = (ruleTable.blame("pickedteamsize") if JS.truthy(ruleTable.pickedTeamSize) else ruleTable.blame("maxteamsize"))
	if (maxTotalLevel >= (ruleTable.maxLevel * maxTeamSize)):
		JS.throw_error(JS.error(("A Max Total Level of " + JS.string(maxTotalLevel) + ruleTable.blame("maxtotallevel") + " is too high (and will have no effect) with " + JS.string(maxTeamSize) + maxTeamSizeBlame + " Pokemon at max level " + JS.string(ruleTable.maxLevel) + ruleTable.blame("maxlevel")), "Error"))
		return null
	if (maxTotalLevel <= (ruleTable.minLevel * maxTeamSize)):
		JS.throw_error(JS.error(("A Max Total Level of " + JS.string(maxTotalLevel) + ruleTable.blame("maxtotallevel") + " is too low with " + JS.string(maxTeamSize) + maxTeamSizeBlame + " Pokemon at min level " + JS.string(ruleTable.minLevel) + ruleTable.blame("minlevel")), "Error"))
		return null
	return null

static func _maxtotallevel_onChooseTeam_133(battle: Variant, positions: Variant = null, pokemon: Variant = null, autoChoose: Variant = null) -> Variant:
	if autoChoose:
		var _f1: Variant = func(a: Variant = null, b: Variant = null) -> Variant:
			return ((JS.getp(pokemon, a).level - JS.getp(pokemon, b).level))
		return JS.sort(([] + JS.iter(range(pokemon.size()))), _f1)
	var totalLevel: Variant = 0
	var _it2: Variant = positions
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var pos: Variant = _it2[_i3]
		_i3 += 1
		totalLevel = totalLevel + JS.getp(pokemon, pos).level
	if (totalLevel > JS.to_num(battle.ruleTable.maxTotalLevel)):
		return ("Your selected team has a total level of " + JS.string(totalLevel) + ", but it can't be above " + JS.string(battle.ruleTable.maxTotalLevel) + ".")
	return null

static func _noswitching_onBegin_134(battle: Variant) -> Variant:
	battle.add("rule", "No Switching: All Pokemon are trapped")
	return null

static func _noswitching_onTrapPokemon_135(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trapped = true
	return null

static func _guaranteedsecondarymod_onModifyMove_136(battle: Variant, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(move, "secondaries")):
		battle.debug("Freeze test: Guaranteeing secondary")
		var _it1: Variant = JS.getp(move, "secondaries")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var secondary: Variant = _it1[_i2]
			_i2 += 1
			JS.setp(secondary, "chance", 100)
	return null

static func _chimera1v1rule_onValidateSet_137(battle: Variant, set_: Variant = null) -> Variant:
	if not (JS.getp(set_, "item")):
		return null
	var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
	if ((JS.truthy(JS.getp(item, "itemUser"))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+item:" + JS.string(JS.getp(item, "id")))])))):
		return [(JS.getp(set_, "species") + "'s item " + JS.getp(item, "name") + " is banned.")]
	return null

static func _chimera1v1rule_onValidateRule_138(battle: Variant) -> Variant:
	var table: Variant = JS.getp(battle, "ruleTable")
	if (JS.to_num(((table.pickedTeamSize if JS.truthy(table.pickedTeamSize) else table.minTeamSize))) < 6):
		JS.throw_error(JS.error("Custom rules that could allow the active team size to be reduced below 6 (Min Team Size < 6, Picked Team Size < 6) could prevent the Chimera from being fully defined, and are incompatible with Chimera 1v1.", "Error"))
		return null
	var gameType: Variant = JS.getp(JS.getp(battle, "format"), "gameType")
	if (((gameType == "doubles")) or ((gameType == "triples"))):
		JS.throw_error(JS.error(("The game type '" + gameType + "' cannot be 1v1 because sides can have multiple active Pokemon, so it is incompatible with Chimera 1v1."), "Error"))
		return null
	return null

static func _chimera1v1rule_onBeforeSwitchIn_139(battle: Variant, pokemon: Variant = null) -> Variant:
	var allies: Variant = JS.splice(pokemon.side.pokemon, 1, null, [])
	pokemon.side.pokemonLeft = 1
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [pokemon.baseSpecies])
	JS.setp(newSpecies, "abilities", JS.getp(JS.getp(allies, 1).baseSpecies, "abilities"))
	JS.setp(newSpecies, "baseStats", JS.getp(JS.getp(allies, 2).baseSpecies, "baseStats"))
	JS.setp(newSpecies, "bst", JS.getp(JS.getp(allies, 2).baseSpecies, "bst"))
	pokemon.item = JS.getp(allies, 0).item
	pokemon.baseAbility = JS.getp(allies, 1).ability
	pokemon.ability = pokemon.baseAbility
	JS.setp(pokemon.set_, "evs", JS.getp(JS.getp(allies, 2).set_, "evs"))
	JS.setp(pokemon.set_, "nature", JS.getp(JS.getp(allies, 2).set_, "nature"))
	JS.setp(pokemon.set_, "ivs", JS.getp(JS.getp(allies, 2).set_, "ivs"))
	JS.setp((pokemon), "baseHpType", JS.getp(allies, 2).baseHpType)
	pokemon.hpType = JS.getp((pokemon), "baseHpType")
	var _f2: Variant = func(move: Variant = null, index: Variant = null, moveSlots: Variant = null) -> Variant:
		var _f1: Variant = func(othermove: Variant = null) -> Variant:
			return JS.seq(JS.getp(othermove, "id"), JS.getp(move, "id"))
		return JS.seq(JS.find(moveSlots, _f1), move)
	JS.setp((pokemon), "baseMoveSlots", JS.filter(([] + JS.iter(JS.arr_slice(JS.getp(allies, 3).baseMoveSlots, 0, 2)) + JS.iter(JS.arr_slice(JS.getp(allies, 4).baseMoveSlots, 2))), _f2))
	pokemon.moveSlots = JS.getp((pokemon), "baseMoveSlots")
	pokemon.maxhp = 0
	pokemon.setSpecies(newSpecies, JS.NULL)
	return null

static func _bonustypemod_onBegin_140(battle: Variant) -> Variant:
	battle.add("rule", "Bonus Type Mod: Pokemon have their Tera Type added onto their current ones.")
	return null

static func _bonustypemod_onModifySpecies_141(battle: Variant, species: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if not (target):
		return null
	if ((JS.truthy(effect)) and (JS.includes(["imposter", "transform"], JS.getp(effect, "id")))):
		return null
	var typesSet: Variant = JSSet.new(JS.getp(species, "types"))
	var bonusType: Variant = battle.dex.types.get_(target.teraType)
	if JS.getp(bonusType, "exists"):
		typesSet.add(JS.getp(bonusType, "name"))
	return JS.merge([species, {"types": ([] + JS.iter(typesSet))}])

static func _bonustypemod_onSwitchIn_142(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "typechange", JS.join(((pokemon.illusion if (pokemon.illusion) else pokemon)).getTypes(true), "/"), "[silent]")
	return null

static func _bonustypemod_onAfterMega_143(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "typechange", JS.join(((pokemon.illusion if (pokemon.illusion) else pokemon)).getTypes(true), "/"), "[silent]")
	return null

static func _firstbloodrule_onBegin_144(battle: Variant) -> Variant:
	battle.add("rule", "First Blood Rule: The first team to have a Pokemon faint loses.")
	return null

static func _firstbloodrule_onFaint_145(battle: Variant, target: Variant = null) -> Variant:
	battle.lose(target.side)
	return null

static func _tiershiftmod_onBegin_146(battle: Variant) -> Variant:
	battle.add("rule", "Tier Shift Mod: Pokemon get stat buffs depending on their tier, excluding HP.")
	return null

static func _tiershiftmod_onModifySpecies_147(battle: Variant, species: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(species, "baseStats"))):
		return null
	var boosts: Variant = {"uu": 15, "rubl": 15, "ru": 20, "nubl": 20, "nu": 25, "publ": 25, "pu": 30, "zubl": 30, "zu": 30, "nfe": 30, "lc": 30}
	var tiers: Variant = ["ou", "uubl", "uu", "rubl", "ru", "nubl", "nu", "publ", "pu", "zubl", "zu", "nfe", "lc"]
	var isNatDex: Variant = (not not ((null if JS.nullish(battle.ruleTable) else JS.call_method(battle.ruleTable, "has", ["natdexmod"]))))
	var tier: Variant = JS.call_fn(battle.toID, battle, [(JS.getp(species, "natDexTier") if isNatDex else JS.getp(species, "tier"))])
	if not (JS.has_key(boosts, tier)):
		return null
	if ((target) and (not (isNatDex))):
		if ((JS.seq(JS.call_fn(battle.toID, battle, [JS.getp(target.set_, "item")]), "lightclay")) and ((JS.index_of(tiers, tier) > JS.index_of(tiers, "rubl")))):
			tier = "rubl"
		if ((JS.seq(JS.call_fn(battle.toID, battle, [JS.getp(target.set_, "item")]), "quickclaw")) and ((JS.index_of(tiers, tier) > JS.index_of(tiers, "nubl")))):
			tier = "nubl"
		if ((JS.seq(JS.call_fn(battle.toID, battle, [JS.getp(target.set_, "ability")]), "drought")) and ((JS.index_of(tiers, tier) > JS.index_of(tiers, "nubl")))):
			tier = "nubl"
		if ((JS.seq(JS.call_fn(battle.toID, battle, [JS.getp(target.set_, "item")]), "damprock")) and ((JS.index_of(tiers, tier) > JS.index_of(tiers, "publ")))):
			tier = "publ"
		if ((JS.seq(JS.call_fn(battle.toID, battle, [JS.getp(target.set_, "item")]), "unburden")) and ((JS.index_of(tiers, tier) > JS.index_of(tiers, "zubl")))):
			tier = "zubl"
	var pokemon: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	JS.setp(pokemon, "bst", JS.getp(JS.getp(pokemon, "baseStats"), "hp"))
	var boost: Variant = JS.getp(boosts, tier)
	var statName: Variant = null
	for _k1: Variant in JS.keys(JS.getp(pokemon, "baseStats")):
		statName = _k1
		if (statName == "hp"):
			continue
		JS.setp(JS.getp(pokemon, "baseStats"), statName, JS.call_fn(battle.clampIntRange, battle, [JS.add(JS.getp(JS.getp(pokemon, "baseStats"), statName), boost), 1, 255]))
		JS.setp(pokemon, "bst", JS.add(JS.getp(pokemon, "bst"), JS.getp(JS.getp(pokemon, "baseStats"), statName)))
	return pokemon

static func _revelationmonsmod_onBegin_148(battle: Variant) -> Variant:
	battle.add("rule", "Revelationmons Mod: The first moveslots have their types changed to match the Pokemon's types")
	return null

static func _revelationmonsmod_onValidateSet_149(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	var slotIndex: Variant = (JS.getp(species, "types").size() - 1)
	var problems: Variant = []
	var _it1: Variant = JS.iter(JS.entries_of(JS.getp(set_, "moves")))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var i: Variant = JS.getp(_t3, 0)
		var moveid: Variant = JS.getp(_t3, 1)
		_i2 += 1
		var move: Variant = JS.getp(battle, "dex").moves.get_(moveid)
		if not (JS.getp(battle, "ruleTable").isRestricted(("move:" + JS.string(JS.getp(move, "id"))))):
			continue
		if (i <= slotIndex):
			problems.append((JS.getp(move, "name") + " can't be in moveslot " + JS.string((i + 1)) + " because it's restricted from being in the first " + ((JS.string((slotIndex + 1)) + " slots") if ((slotIndex + 1) > 1) else "slot") + "."))
	return problems

static func _revelationmonsmod_onModifyMove_150(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	var types: Variant = pokemon.getTypes(true)
	var noModifyType: Variant = ["judgment", "multiattack", "naturalgift", "revelationdance", "technoblast", "terrainpulse", "weatherball"]
	if JS.includes(noModifyType, JS.getp(move, "id")):
		return null
	var _it1: Variant = JS.iter(JS.entries_of(types))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var i: Variant = JS.getp(_t3, 0)
		var type: Variant = JS.getp(_t3, 1)
		_i2 += 1
		if not (battle.dex.types.isName(type)):
			continue
		if JS.seq(JS.getp(move, "id"), (null if JS.nullish(JS.getp(pokemon.moveSlots, i)) else JS.getp(JS.getp(pokemon.moveSlots, i), "id"))):
			JS.setp(move, "type", type)
	return null

static func _reevolutionmod_onBegin_151(battle: Variant) -> Variant:
	battle.add("rule", "Re-Evolution Mod: Pokemon gain the boosts they would gain from evolving again")
	return null

static func _reevolutionmod_onModifySpecies_152(battle: Variant, species: Variant = null, target: Variant = null) -> Variant:
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	var _t1: Variant = ((JS.getp(JS.getp(species, "battleOnly"), 0) if (JS.getp(species, "battleOnly") is Array) else JS.getp(species, "battleOnly")))
	var _t2: Variant = (_t1 if (_t1) else JS.getp(species, "changesFrom"))
	var baseSpecies: Variant = battle.dex.species.get_((_t2 if (_t2) else JS.getp(species, "name")))
	if not (JS.truthy(JS.getp(newSpecies, "prevo"))):
		if not (JS.getp(baseSpecies, "prevo")):
			return null
		var prevoSpecies: Variant = battle.dex.species.get_(JS.getp(baseSpecies, "prevo"))
		var statid: Variant = null
		JS.setp(newSpecies, "bst", 0)
		for _k3: Variant in JS.keys(JS.getp(prevoSpecies, "baseStats")):
			statid = _k3
			var change: Variant = (JS.to_num(JS.getp(JS.getp(baseSpecies, "baseStats"), statid)) - JS.to_num(JS.getp(JS.getp(prevoSpecies, "baseStats"), statid)))
			var formeChange: Variant = (JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), statid)) - JS.to_num(JS.getp(JS.getp(baseSpecies, "baseStats"), statid)))
			JS.setp(JS.getp(newSpecies, "baseStats"), statid, JS.call_fn(battle.clampIntRange, battle, [JS.add(JS.getp(JS.getp(baseSpecies, "baseStats"), statid), change), 1, 255]))
			JS.setp(JS.getp(newSpecies, "baseStats"), statid, JS.call_fn(battle.clampIntRange, battle, [JS.add(JS.getp(JS.getp(newSpecies, "baseStats"), statid), formeChange), 1, 255]))
			JS.setp(newSpecies, "bst", JS.add(JS.getp(newSpecies, "bst"), JS.getp(JS.getp(newSpecies, "baseStats"), statid)))
		return newSpecies
	var prevoSpecies_2: Variant = battle.dex.species.get_(JS.getp(newSpecies, "prevo"))
	var statid_2: Variant = null
	JS.setp(newSpecies, "bst", 0)
	for _k4: Variant in JS.keys(JS.getp(prevoSpecies_2, "baseStats")):
		statid_2 = _k4
		var change_2: Variant = (JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), statid_2)) - JS.to_num(JS.getp(JS.getp(prevoSpecies_2, "baseStats"), statid_2)))
		JS.setp(JS.getp(newSpecies, "baseStats"), statid_2, JS.call_fn(battle.clampIntRange, battle, [JS.add(JS.getp(JS.getp(newSpecies, "baseStats"), statid_2), change_2), 1, 255]))
		JS.setp(newSpecies, "bst", JS.add(JS.getp(newSpecies, "bst"), JS.getp(JS.getp(newSpecies, "baseStats"), statid_2)))
	return newSpecies

static func _brokenrecordmod_onValidateSet_153(battle: Variant, set_: Variant = null) -> Variant:
	if not (JS.getp(set_, "item")):
		return null
	var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
	if not (JS.regex("^tr\\d\\d", "i").test(JS.getp(item, "name"))):
		return null
	var moveName: Variant = JS.getp(JS.split(JS.getp(JS.split(JS.getp(JS.call_method(JS.getp(battle, "dex").text, "get", [item]), "desc"), "move "), 1), "."), 0)
	if JS.includes(JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID")), JS.call_method(battle, "toID", [moveName])):
		return [(JS.getp(set_, "species") + " can't run " + JS.getp(item, "name") + " (" + moveName + ") as its item because it already has that move in its moveset.")]
	return null

static func _brokenrecordmod_onValidateTeam_154(battle: Variant, team: Variant = null) -> Variant:
	var trs: Variant = JSSet.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		if not (JS.getp(set_, "item")):
			continue
		var item: Variant = JS.getp(JS.getp(battle, "dex").items.get_(JS.getp(set_, "item")), "name")
		if not (JS.regex("^tr\\d\\d", "i").test(item)):
			continue
		if trs.has(item):
			return [("Your team already has a Pokemon with " + item + ".")]
		trs.add(item)
	return null

static func _brokenrecordmod_onTakeItem_155(battle: Variant, item: Variant = null) -> Variant:
	return (not JS.regex("^tr\\d\\d", "i").test(JS.getp(item, "name")))

static func _brokenrecordmod_onModifyMove_156(battle: Variant, move: Variant = null) -> Variant:
	if JS.seq(JS.getp(move, "id"), "knockoff"):
		var _f1: Variant = func(basePower: Variant = null, source: Variant = null, target: Variant = null, m: Variant = null) -> Variant:
			var item: Variant = target.getItem()
			if not (JS.truthy(battle.singleEvent("TakeItem", item, target.itemState, target, target, m, item))):
				return null
			if ((JS.truthy(JS.getp(item, "id"))) and (not (JS.regex("^tr\\d\\d", "i").test(JS.getp(item, "id"))))):
				return battle.chainModify(1.5)
			return null
		JS.setp(move, "onBasePower", _f1)
	elif JS.seq(JS.getp(move, "id"), "fling"):
		var _f3: Variant = func(target_2: Variant = null, source_2: Variant = null, m_2: Variant = null) -> Variant:
			if source_2.ignoringItem():
				return false
			var item_2: Variant = source_2.getItem()
			if not (JS.truthy(battle.singleEvent("TakeItem", item_2, source_2.itemState, source_2, source_2, m_2, item_2))):
				return false
			if not (JS.truthy(JS.getp(item_2, "fling"))):
				return false
			if JS.regex("^tr\\d\\d", "i").test(JS.getp(item_2, "id")):
				return false
			JS.setp(m_2, "basePower", JS.getp(JS.getp(item_2, "fling"), "basePower"))
			if JS.getp(item_2, "isBerry"):
				var _f2: Variant = func(foe: Variant = null) -> void:
					if JS.truthy(battle.singleEvent("Eat", item_2, JS.NULL, foe, JS.NULL, JS.NULL)):
						battle.runEvent("EatItem", foe, JS.NULL, JS.NULL, item_2)
						if JS.seq(JS.getp(item_2, "id"), "leppaberry"):
							foe.staleness = "external"
					if JS.truthy(JS.getp(item_2, "onEat")):
						foe.ateBerry = true
				JS.setp(m_2, "onHit", _f2)
			elif JS.truthy(JS.getp(JS.getp(item_2, "fling"), "effect")):
				JS.setp(m_2, "onHit", JS.getp(JS.getp(item_2, "fling"), "effect"))
			else:
				if not (JS.truthy(JS.getp(m_2, "secondaries"))):
					JS.setp(m_2, "secondaries", [])
				if JS.getp(JS.getp(item_2, "fling"), "status"):
					JS.getp(m_2, "secondaries").append({"status": JS.getp(JS.getp(item_2, "fling"), "status")})
				elif JS.getp(JS.getp(item_2, "fling"), "volatileStatus"):
					JS.getp(m_2, "secondaries").append({"volatileStatus": JS.getp(JS.getp(item_2, "fling"), "volatileStatus")})
			source_2.addVolatile("fling")
			return null
		JS.setp(move, "onPrepareHit", _f3)
	return null

static func _brokenrecordmod_onBegin_157(battle: Variant) -> Variant:
	var _it1: Variant = battle.getAllPokemon()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		var item: Variant = pokemon.getItem()
		if JS.regex("^tr\\d\\d", "i").test(JS.getp(item, "name")):
			var move: Variant = battle.dex.moves.get_(JS.getp(JS.split(JS.getp(JS.split(JS.getp(JS.call_method(battle.dex.text, "get", [item]), "desc"), "move "), 1), "."), 0))
			var pp: Variant = battle.calculatePP(move)
			JS.setp((pokemon), "baseMoveSlots", ([] + JS.iter(pokemon.baseMoveSlots) + [{"id": JS.getp(move, "id"), "move": JS.getp(move, "name"), "pp": pp, "maxpp": pp, "target": JS.getp(move, "target"), "disabled": false, "disabledSource": "", "used": false}]))
			pokemon.moveSlots = JS.getp((pokemon), "baseMoveSlots")
	return null

static func _forceofthefallenmod_onValidateSet_158(battle: Variant, set_: Variant = null, format: Variant = null, setHas: Variant = null, teamHas: Variant = null) -> Variant:
	var lastMoveslot: Variant = JS.getp(battle, "dex").moves.get_(JS.getp(JS.getp(set_, "moves"), (JS.getp(set_, "moves").size() - 1)))
	if JS.getp(battle, "ruleTable").isRestricted(("move:" + JS.string(JS.getp(lastMoveslot, "id")))):
		return [(JS.getp(set_, "species") + "'s move " + JS.getp(lastMoveslot, "name") + " cannot be placed in the last moveslot.")]
	return null

static func _forceofthefallenmod_onBegin_159(battle: Variant) -> Variant:
	battle.add("rule", "Force of the Fallen Mod: Pok&émon pass the move in their last moveslot to their allies when they're KOed")
	var _it1: Variant = battle.getAllPokemon()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		JS.setp(pokemon.m, "trueLastMoveSlot", JS.getp(pokemon.baseMoveSlots, (pokemon.baseMoveSlots.size() - 1)))
	return null

static func _forceofthefallenmod_onFaint_160(battle: Variant, target: Variant = null) -> Variant:
	var _f1: Variant = func(ally: Variant = null) -> Variant:
		return ((ally) and ((not JS.seq(target, ally))))
	var allies: Variant = JS.filter(target.side.pokemon, _f1)
	var _it2: Variant = allies
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var ally_2: Variant = _it2[_i3]
		_i3 += 1
		JS.setp((ally_2), "baseMoveSlots", ([] + JS.iter(ally_2.baseMoveSlots) + [JS.getp(target.m, "trueLastMoveSlot")]))
		ally_2.moveSlots = JS.getp((ally_2), "baseMoveSlots")
	return null

static func _categoryswapmod_onBegin_161(battle: Variant) -> Variant:
	battle.add("rule", "Category Swap Mod: All physical moves become special, and vice versa")
	return null

static func _categoryswapmod_onModifyMove_162(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if (JS.getp(move, "category") == "Status"):
		return null
	if (JS.getp(move, "category") == "Physical"):
		JS.setp(move, "category", "Special")
	elif (JS.getp(move, "category") == "Special"):
		JS.setp(move, "category", "Physical")
	var _sw1: Variant = JS.getp(move, "id")
	var _ft2: Variant = false
	var _cont3: Variant = false
	while true:
		if _ft2 or JS.seq(_sw1, "doomdesire"):
			_ft2 = true
			if true:
				var _f4: Variant = func(source: Variant = null, subtarget: Variant = null) -> Variant:
					if not (JS.truthy(subtarget.side.addSlotCondition(subtarget, "futuremove"))):
						return false
					JS.assign(JS.getp(JS.getp(subtarget.side.slotConditions, subtarget.position), "futuremove"), {"move": "doomdesire", "source": source, "moveData": {"id": "doomdesire", "name": "Doom Desire", "accuracy": 100, "basePower": 140, "category": "Physical", "priority": 0, "flags": {"futuremove": 1}, "effectType": "Move", "type": "Steel"}})
					battle.add("-start", source, "Doom Desire")
					return battle.NOT_FAIL
				JS.setp(move, "onTry", _f4)
				break
		if _ft2 or JS.seq(_sw1, "futuresight"):
			_ft2 = true
			if true:
				var _f5: Variant = func(source_2: Variant = null, subtarget_2: Variant = null) -> Variant:
					if not (JS.truthy(subtarget_2.side.addSlotCondition(subtarget_2, "futuremove"))):
						return false
					JS.assign(JS.getp(JS.getp(subtarget_2.side.slotConditions, subtarget_2.position), "futuremove"), {"duration": 3, "move": "futuresight", "source": source_2, "moveData": {"id": "futuresight", "name": "Future Sight", "accuracy": 100, "basePower": 120, "category": "Physical", "priority": 0, "flags": {"futuremove": 1}, "ignoreImmunity": false, "effectType": "Move", "type": "Psychic"}})
					battle.add("-start", source_2, "move: Future Sight")
					return battle.NOT_FAIL
				JS.setp(move, "onTry", _f5)
				break
		if _ft2 or JS.seq(_sw1, "lightthatburnsthesky") or JS.seq(_sw1, "photongeyser"):
			_ft2 = true
			if true:
				JS.setp(move, "category", "Special")
				if (pokemon.getStat("atk", false, true) > pokemon.getStat("spa", false, true)):
					JS.setp(move, "category", "Physical")
				break
		if _ft2 or JS.seq(_sw1, "shellsidearm"):
			_ft2 = true
			if true:
				if not (target):
					return null
				JS.setp(move, "category", "Special")
				var atk: Variant = pokemon.getStat("atk", false, true)
				var spa: Variant = pokemon.getStat("spa", false, true)
				var def: Variant = target.getStat("def", false, true)
				var spd: Variant = target.getStat("spd", false, true)
				var physical: Variant = JS.floor_(JS.div(JS.floor_(JS.div(JS.floor_(((JS.floor_((JS.div((2 * pokemon.level), 5) + 2)) * 90) * atk)), def)), 50))
				var special: Variant = JS.floor_(JS.div(JS.floor_(JS.div(JS.floor_(((JS.floor_((JS.div((2 * pokemon.level), 5) + 2)) * 90) * spa)), spd)), 50))
				if (((physical > special)) or (((JS.seq(physical, special)) and (battle.randomChance(1, 2))))):
					JS.setp(move, "category", "Physical")
					JS.setp(JS.getp(move, "flags"), "contact", 1)
				break
		break
	if _cont3:
		pass
	return null

static func _godlygiftmod_onValidateTeam_163(battle: Variant, team: Variant = null) -> Variant:
	var gods: Variant = JSSet.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		if (JS.type_of(JS.getp(species, "battleOnly")) == "string"):
			species = JS.getp(battle, "dex").species.get_(JS.getp(species, "battleOnly"))
		if (((((JS.getp(species, "baseSpecies") == "Zamazenta")) and (JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "item")]), "rustedshield")))) or ((((JS.getp(species, "baseSpecies") == "Zacian")) and (JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "item")]), "rustedsword"))))):
			species = JS.getp(battle, "dex").species.get_((JS.getp(species, "baseSpecies") + "-Crowned"))
		if JS.getp(set_, "item"):
			var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
			if (null if JS.nullish(JS.getp(item, "megaStone")) else JS.getp(JS.getp(item, "megaStone"), JS.getp(species, "name"))):
				species = JS.getp(battle, "dex").species.get_(JS.getp(JS.getp(item, "megaStone"), JS.getp(species, "name")))
		if ((JS.getp(battle, "ruleTable").isRestrictedSpecies(species)) or (((JS.getp(battle, "ruleTable").isRestricted("ability:powerconstruct")) and (JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "ability")]), "powerconstruct"))))):
			gods.add(JS.getp(species, "name"))
	if (JS.to_num(gods.size) > 1):
		return ["You have too many Gods.", ("(" + JS.join(JS.array_from(gods), ", ") + " are Gods.)")]
	return null

static func _godlygiftmod_onModifySpecies_164(battle: Variant, species: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if ((source) or (not ((null if JS.nullish(target) else target.side)))):
		return null
	var _f1: Variant = func(set_: Variant = null) -> Variant:
		var godSpecies: Variant = battle.dex.species.get_(JS.getp(set_, "species"))
		if ((JS.seq(JS.call_fn(battle.toID, battle, [JS.getp(set_, "ability")]), "powerconstruct")) and (battle.ruleTable.isRestricted("ability:powerconstruct"))):
			return true
		if JS.getp(set_, "item"):
			var item: Variant = battle.dex.items.get_(JS.getp(set_, "item"))
			if (null if JS.nullish(JS.getp(item, "megaStone")) else JS.getp(JS.getp(item, "megaStone"), JS.getp(set_, "species"))):
				godSpecies = battle.dex.species.get_(JS.getp(JS.getp(item, "megaStone"), JS.getp(set_, "species")))
			if ((JS.includes(["Zacian", "Zamazenta"], JS.getp(godSpecies, "baseSpecies"))) and (JS.call_method(JS.getp(item, "id"), "startsWith", ["rusted"]))):
				godSpecies = battle.dex.species.get_((JS.getp(set_, "species") + "-Crowned"))
		var isGod: Variant = battle.ruleTable.isRestrictedSpecies(godSpecies)
		return isGod
	var _t2: Variant = JS.find(target.side.team, _f1)
	var god: Variant = (_t2 if JS.truthy(_t2) else JS.getp(target.side.team, 0))
	var stat: Variant = JS.getp(battle.dex.stats.ids(), JS.index_of(target.side.team, target.set_))
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	var godSpecies_2: Variant = battle.dex.species.get_(JS.getp(god, "species"))
	if (JS.type_of(JS.getp(godSpecies_2, "battleOnly")) == "string"):
		godSpecies_2 = battle.dex.species.get_(JS.getp(godSpecies_2, "battleOnly"))
	JS.setp(newSpecies, "bst", JS.to_num(JS.getp(newSpecies, "bst")) - JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), stat)))
	JS.setp(JS.getp(newSpecies, "baseStats"), stat, JS.getp(JS.getp(godSpecies_2, "baseStats"), stat))
	if ((JS.seq(battle.gen, 1)) and ((((stat == "spa")) or ((stat == "spd"))))):
		JS.setp(JS.getp(newSpecies, "baseStats"), "spd", JS.getp(JS.getp(godSpecies_2, "baseStats"), stat))
		JS.setp(JS.getp(newSpecies, "baseStats"), "spa", JS.getp(JS.getp(newSpecies, "baseStats"), "spd"))
	JS.setp(newSpecies, "bst", JS.add(JS.getp(newSpecies, "bst"), JS.getp(JS.getp(newSpecies, "baseStats"), stat)))
	return newSpecies

static func _voltturnmayhemmod_onBegin_165(battle: Variant) -> Variant:
	battle.add("rule", "VoltTurn Mayhem Mod: Every move that targets a foe causes the user to switch out after use")
	return null

static func _voltturnmayhemmod_onModifyMove_166(battle: Variant, move: Variant = null, source: Variant = null, target: Variant = null) -> Variant:
	var validTargets: Variant = ["adjacentFoe", "allAdjacent", "allAdjacentFoes", "any", "normal", "randomNormal", "scripted"]
	if not (JS.includes(validTargets, JS.getp(move, "target"))):
		return null
	JS.setp(move, "selfSwitch", true)
	return null

static func _convergencelegality_onValidateSet_167(battle: Variant, set_: Variant = null, format: Variant = null) -> Variant:
	var curSpecies: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	var obtainableAbilityPool: Variant = JSSet.new()
	var _f2: Variant = func(species: Variant = null) -> Variant:
		var _f1: Variant = func(type: Variant = null) -> Variant:
			return JS.includes(JS.getp(curSpecies, "types"), type)
		return (((((((((not (JS.getp(species, "isNonstandard"))) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+tag:" + JS.string(JS.call_method(battle, "toID", [JS.getp(species, "isNonstandard")])))])))) and (JS.every(JS.getp(species, "types"), _f1)))) and (JS.seq(JS.getp(species, "types").size(), JS.getp(curSpecies, "types").size())))) and (not (JS.getp(battle, "ruleTable").isBannedSpecies(species)))))
	var matchingSpecies: Variant = JS.filter(JS.getp(battle, "dex").species.all(), _f2)
	var _it3: Variant = matchingSpecies
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var species_2: Variant = _it3[_i4]
		_i4 += 1
		var _it5: Variant = JS.values(JS.getp(species_2, "abilities"))
		var _i6: Variant = 0
		while _i6 < _it5.size():
			var abilityName: Variant = _it5[_i6]
			_i6 += 1
			var abilityid: Variant = JS.call_method(battle, "toID", [abilityName])
			obtainableAbilityPool.add(abilityid)
	if not (obtainableAbilityPool.has(JS.call_method(battle, "toID", [JS.getp(set_, "ability")]))):
		return [(JS.getp(curSpecies, "name") + " doesn't have access to " + JS.getp(JS.getp(battle, "dex").abilities.get_(JS.getp(set_, "ability")), "name") + ".")]
	return null

static func _convergencelegality_checkCanLearn_168(battle: Variant, move: Variant = null, species: Variant = null, setSources: Variant = null, set_: Variant = null) -> Variant:
	var _f2: Variant = func(s: Variant = null) -> Variant:
		var _f1: Variant = func(type: Variant = null) -> Variant:
			return JS.includes(JS.getp(species, "types"), type)
		return (((((((((not (JS.getp(s, "isNonstandard"))) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+tag:" + JS.string(JS.call_method(battle, "toID", [JS.getp(s, "isNonstandard")])))])))) and (JS.every(JS.getp(s, "types"), _f1)))) and (JS.seq(JS.getp(s, "types").size(), JS.getp(species, "types").size())))) and (not (JS.getp(battle, "ruleTable").isBannedSpecies(s)))))
	var matchingSpecies: Variant = JS.filter(JS.getp(battle, "dex").species.all(), _f2)
	var _f3: Variant = func(s_2: Variant = null) -> Variant:
		return JS.is_null(JS.call_method(battle, "checkCanLearn", [move, s_2, setSources, set_]))
	var someCanLearn: Variant = JS.some(matchingSpecies, _f3)
	if someCanLearn:
		return JS.NULL
	return JS.call_method(battle, "checkCanLearn", [move, species, setSources, set_])

static func _hackmonsformelegality_onChangeSet_169(battle: Variant, set_: Variant = null, format: Variant = null, setHas: Variant = null, teamHas: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	if (((((((JS.getp(species, "natDexTier") == "Illegal")) or (JS.getp(species, "forme").contains("Totem")))) and (not (JS.includes(["Eevee-Starter", "Floette-Eternal", "Greninja-Ash", "Pikachu-Starter", "Xerneas-Neutral"], JS.getp(species, "name")))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+pokemon:" + JS.string(JS.getp(species, "id")))])))):
		return [(JS.getp(species, "name") + " is illegal.")]
	var _f5: Variant = func(s: Variant = null) -> Variant:
		var _t1: Variant = (JS.getp(s, "name") == "Xerneas")
		var _t2: Variant = (_t1 if (_t1) else JS.getp(s, "battleOnly"))
		var _t3: Variant = ((_t2 if JS.truthy(_t2) else (JS.getp(s, "forme") == "Eternamax")))
		var _t4: Variant = ((not ((((JS.getp(s, "isMega")) or (JS.getp(s, "isPrimal")))) or (JS.includes(["Greninja-Ash", "Necrozma-Ultra"], JS.getp(s, "name"))))) if JS.truthy(_t3) else _t3)
		return (((not ((JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+pokemon:" + JS.string(JS.getp(s, "id")))])) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+basepokemon:" + JS.string(JS.call_method(battle, "toID", [JS.getp(s, "baseSpecies")])))])))) if (_t4) else _t4))
	var problemPokemon: Variant = JS.filter(JS.getp(battle, "dex").species.all(), _f5)
	if JS.includes(problemPokemon, species):
		if ((JS.getp(species, "requiredItem")) and ((not JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "item")]), JS.call_method(battle, "toID", [JS.getp(species, "requiredItem")]))))):
			return [(((JS.getp(set_, "name") + " (" + JS.getp(species, "name") + ")") if JS.getp(set_, "name") else JS.getp(species, "name")) + " is required to hold " + JS.getp(species, "requiredItem") + ".")]
		if ((JS.getp(species, "requiredMove")) and (not (JS.includes(JS.map(JS.getp(set_, "moves"), JS.getp(battle, "toID")), JS.call_method(battle, "toID", [JS.getp(species, "requiredMove")]))))):
			return [(((JS.getp(set_, "name") + " (" + JS.getp(species, "name") + ")") if JS.getp(set_, "name") else JS.getp(species, "name")) + " is required to have " + JS.getp(species, "requiredMove") + ".")]
		JS.setp(set_, "species", (("Xerneas-Neutral" if JS.seq(JS.getp(species, "id"), "xerneas") else (JS.getp(species, "battleOnly") if (JS.type_of(JS.getp(species, "battleOnly")) == "string") else (JS.getp(JS.getp(species, "battleOnly"), 0) if JS.truthy(JS.getp(species, "battleOnly")) else JS.getp(set_, "species"))))))
		species = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	var _it6: Variant = JS.getp(set_, "moves")
	var _i7: Variant = 0
	while _i7 < _it6.size():
		var moveid: Variant = _it6[_i7]
		_i7 += 1
		var move: Variant = JS.getp(battle, "dex").moves.get_(moveid)
		if ((((JS.getp(move, "isNonstandard")) and ((not (JS.getp(move, "isNonstandard") == "Unobtainable"))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+move:" + JS.string(JS.getp(move, "id")))])))):
			return [(JS.getp(move, "name") + " is illegal.")]
	var item: Variant = JS.getp(battle, "dex").items.get_(JS.getp(set_, "item"))
	if ((((JS.getp(item, "isNonstandard")) and ((not (JS.getp(item, "isNonstandard") == "Unobtainable"))))) and (not (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+item:" + JS.string(JS.getp(item, "id")))])))):
		return [(JS.getp(item, "name") + " is illegal.")]
	if (((JS.getp(species, "baseSpecies") == "Xerneas")) and ((not JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "ability")]), "fairyaura")))):
		return [(((JS.getp(set_, "name") + " (" + JS.getp(species, "name") + ")") if JS.getp(set_, "name") else JS.getp(species, "name")) + " is ability-locked into Fairy Aura.")]
	return null

static func _speciesrevealclause_onBegin_170(battle: Variant) -> Variant:
	battle.add("rule", "Species Reveal Clause: Reveals a Pokemon's true species in hackmons-based metagames.")
	return null

static func _franticfusionsmod_onBegin_171(battle: Variant) -> Variant:
	battle.add("rule", "Frantic Fusions Mod: Pokemon nicknamed after another Pokemon get buffed stats and more abilities.")
	return null

static func _franticfusionsmod_onValidateSet_172(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	var fusion: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "name"))
	var abilityPool: Variant = JSSet.new(JS.values(JS.getp(species, "abilities")))
	if JS.getp(fusion, "exists"):
		var _it1: Variant = JS.values(JS.getp(fusion, "abilities"))
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var ability: Variant = _it1[_i2]
			_i2 += 1
			abilityPool.add(ability)
	var ability_2: Variant = JS.getp(battle, "dex").abilities.get_(JS.getp(set_, "ability"))
	if not (abilityPool.has(JS.getp(ability_2, "name"))):
		return [(JS.getp(species, "name") + " only has access to the following abilities: " + JS.join(JS.array_from(abilityPool), ", ") + ".")]
	return null

static func _franticfusionsmod_onValidateTeam_173(battle: Variant, team: Variant = null, format: Variant = null) -> Variant:
	var donors: Variant = JS.getp(battle, "dex").Multiset.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		var fusion: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "name"))
		if JS.getp(fusion, "exists"):
			JS.setp(set_, "name", JS.getp(fusion, "name"))
		else:
			JS.setp(set_, "name", JS.getp(species, "baseSpecies"))
			if (JS.getp(species, "baseSpecies") == "Unown"):
				JS.setp(set_, "species", "Unown")
		if JS.seq(JS.getp(fusion, "name"), JS.getp(species, "name")):
			continue
		JS.call_method(donors, "add", [JS.getp(fusion, "name")])
	var _it3: Variant = JS.iter(donors)
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var _t5: Variant = _it3[_i4]
		var fusionName: Variant = JS.getp(_t5, 0)
		var number: Variant = JS.getp(_t5, 1)
		_i4 += 1
		if (number > 1):
			return ["You can only fuse with any Poké once.", ("(You have " + JS.string(number) + " Pokemon fused with " + fusionName + ".)")]
		var fusion_2: Variant = JS.getp(battle, "dex").species.get_(fusionName)
		if ((JS.getp(battle, "ruleTable").isBannedSpecies(fusion_2)) or (JS.truthy(JS.getp(fusion_2, "battleOnly")))):
			return ["Pokemon can't fuse with banned Pokemon.", ("(" + fusionName + " is banned.)")]
		if ((JS.getp(fusion_2, "isNonstandard")) and (not (((((JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+tag:" + JS.string(JS.call_method(battle, "toID", [JS.getp(fusion_2, "isNonstandard")])))])) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+pokemon:" + JS.string(JS.getp(fusion_2, "id")))])))) or (JS.call_method(JS.getp(battle, "ruleTable"), "has", [("+basepokemon:" + JS.string(JS.call_method(battle, "toID", [JS.getp(fusion_2, "baseSpecies")])))])))))):
			return [(JS.getp(fusion_2, "name") + " is marked as " + JS.getp(fusion_2, "isNonstandard") + ", which is banned.")]
	return null

static func _franticfusionsmod_onModifySpecies_174(battle: Variant, species: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if not (target):
		return null
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	var fusionName: Variant = JS.getp(target.set_, "name")
	if ((not (fusionName)) or (JS.seq(fusionName, JS.getp(newSpecies, "name")))):
		return null
	var fusionSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [battle.dex.species.get_(fusionName)])
	JS.setp(newSpecies, "bst", JS.getp(JS.getp(newSpecies, "baseStats"), "hp"))
	for _k1: Variant in JS.keys(JS.getp(newSpecies, "baseStats")):
		var stat: Variant = _k1
		if (stat == "hp"):
			continue
		var addition: Variant = JS.floor_(JS.div(JS.getp(JS.getp(fusionSpecies, "baseStats"), stat), 4))
		JS.setp(JS.getp(newSpecies, "baseStats"), stat, JS.call_fn(battle.clampIntRange, battle, [JS.add(JS.getp(JS.getp(newSpecies, "baseStats"), stat), addition), 1, 255]))
		JS.setp(newSpecies, "bst", JS.add(JS.getp(newSpecies, "bst"), JS.getp(JS.getp(newSpecies, "baseStats"), stat)))
	return newSpecies

static func _proteanpalacemod_onBegin_175(battle: Variant) -> Variant:
	battle.add("rule", "Protean Palace Mod: Pokemon become the type of the move they use.")
	return null

static func _proteanpalacemod_onPrepareHit_176(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.getp(move, "hasBounced")) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "futuremove"))))) or ((JS.getp(move, "sourceEffect") == "snatch"))):
		return null
	var type: Variant = JS.getp(move, "type")
	if ((((type) and ((not (type == "???"))))) and ((not JS.seq(JS.join(source.getTypes()), type)))):
		if not (source.setType(type)):
			return null
		battle.add("-start", source, "typechange", type, "[from] ability: Protean")
	return null

static func _bestof_onValidateRule_177(battle: Variant, value: Variant = null) -> Variant:
	var num: Variant = JS.to_num(value)
	if (((((num > 9)) or ((num < 3)))) or ((not JS.seq(JS.mod(num, 2), 1)))):
		JS.throw_error(JS.error("Series length must be an odd number between three and nine (inclusive).", "Error"))
		return null
	if (JS.to_num(JS.getp(JS.getp(battle, "format"), "playerCount")) > 2):
		JS.throw_error(JS.error("Free For All and Multi Battles cannot be a Best-of series.", "Error"))
		return null
	return value

static func _illusionlevelmod_onBegin_178(battle: Variant) -> Variant:
	battle.add("rule", "Illusion Level Mod: Illusion disguises the Pokemon's true level")
	return null

static func _allowedpokemoves_onValidateRule_179(battle: Variant, value: Variant = null) -> Variant:
	var num: Variant = JS.to_num(value)
	if (((num > JS.to_num(JS.getp(battle, "ruleTable").maxMoveCount))) or ((num < 1))):
		JS.throw_error(JS.error(("Allowed Pokemoves must be between 1 and " + JS.string(JS.getp(battle, "ruleTable").maxMoveCount) + "."), "Error"))
		return null
	return value

static func _uniquepokemoves_onValidateRule_180(battle: Variant, value: Variant = null) -> Variant:
	var num: Variant = JS.to_num(value)
	if (((num > JS.to_num(JS.getp(battle, "ruleTable").maxMoveCount))) or ((num < 1))):
		JS.throw_error(JS.error(("Unique Pokemoves must be between 1 and " + JS.string(JS.getp(battle, "ruleTable").maxMoveCount) + "."), "Error"))
		return null
	return value

static func _uniquepokemoves_onValidateTeam_181(battle: Variant, team: Variant = null, format: Variant = null, teamHas: Variant = null) -> Variant:
	var pokemoves: Variant = JS.getp(battle, "dex").Multiset.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy((null if JS.nullish(JS.getp(set_, "moves")) else JS.getp(set_, "moves").size())):
			var _it3: Variant = JS.getp(set_, "moves")
			var _i4: Variant = 0
			while _i4 < _it3.size():
				var moveid: Variant = _it3[_i4]
				_i4 += 1
				var pokemove: Variant = JS.getp(battle, "dex").species.get_(moveid)
				if not (JS.getp(pokemove, "exists")):
					continue
				JS.call_method(pokemoves, "add", [JS.getp(pokemove, "id")])
	var problems: Variant = []
	var _t5: Variant = JS.getp(battle, "ruleTable").valueRules.get_("uniquepokemoveclause")
	var uniquePokemoves: Variant = JS.to_num((_t5 if (_t5) else 1))
	var _it6: Variant = JS.iter(pokemoves)
	var _i7: Variant = 0
	while _i7 < _it6.size():
		var _t8: Variant = _it6[_i7]
		var moveid_2: Variant = JS.getp(_t8, 0)
		var num: Variant = JS.getp(_t8, 1)
		_i7 += 1
		if (num <= uniquePokemoves):
			continue
		JS.push(problems, [("You have " + JS.string(num) + " Pokemon with " + JS.getp(JS.getp(battle, "dex").species.get_(moveid_2), "name") + " as a Pokemove."), ("(Each Pokemon can only be used as a Pokemove " + JS.string(uniquePokemoves) + " time" + ("" if JS.seq(uniquePokemoves, 1) else "s") + " per team.)")])
	return problems

static func _ferventimpersonationmod_onValidateTeam_182(battle: Variant, team: Variant = null, format: Variant = null, teamHas: Variant = null) -> Variant:
	var exhaustedSpecies: Variant = JSSet.new()
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
		var impersonation: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "name"))
		if ((exhaustedSpecies.has(JS.getp(species, "baseSpecies"))) or (((exhaustedSpecies.has(JS.getp(impersonation, "baseSpecies"))) and ((not JS.seq(JS.getp(impersonation, "baseSpecies"), JS.getp(species, "baseSpecies"))))))):
			return [("You have more than one Pokemon nicknamed after " + JS.getp(impersonation, "baseSpecies") + ".")]
		exhaustedSpecies.add(JS.getp(species, "baseSpecies"))
		if ((JS.getp(impersonation, "exists")) and ((not JS.seq(JS.getp(impersonation, "baseSpecies"), JS.getp(species, "baseSpecies"))))):
			exhaustedSpecies.add(JS.getp(impersonation, "baseSpecies"))
	return null

static func _ferventimpersonationmod_onValidateSet_183(battle: Variant, set_: Variant = null) -> Variant:
	var species: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "species"))
	var impersonation: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "name"))
	if JS.getp(battle, "ruleTable").isRestrictedSpecies(species):
		return [(JS.getp(species, "name") + " can't be used as a base species."), "(Restricted Pokemon can only be used as impersonations.)"]
	var rt: Variant = JS.getp(battle, "ruleTable")
	if (((((not JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "name")]), JS.getp(species, "id")))) and ((not JS.seq(JS.call_method(battle, "toID", [JS.getp(set_, "name")]), JS.getp(impersonation, "id")))))) or (((JS.getp(impersonation, "isNonstandard")) and (not (((((JS.call_method(rt, "has", [("+tag:" + JS.string(JS.call_method(battle, "toID", [JS.getp(impersonation, "isNonstandard")])))])) or (JS.call_method(rt, "has", [("+pokemon:" + JS.string(JS.getp(impersonation, "id")))])))) or (JS.call_method(rt, "has", [("+basepokemon:" + JS.string(JS.call_method(battle, "toID", [JS.getp(impersonation, "baseSpecies")])))])))))))):
		return ["All Pokemon must either have no nickname or must be nicknamed after a Pokemon."]
	return null

static func _ferventimpersonationmod_checkCanLearn_184(battle: Variant, move: Variant = null, species: Variant = null, setSources: Variant = null, set_: Variant = null) -> Variant:
	var impersonation: Variant = JS.getp(battle, "dex").species.get_(JS.getp(set_, "name"))
	var baseCheckCanLearn: Variant = JS.call_method(battle, "checkCanLearn", [move, species, setSources, set_])
	if baseCheckCanLearn:
		return baseCheckCanLearn
	return JS.call_method(battle, "checkCanLearn", [move, impersonation, setSources, set_])

static func _ferventimpersonationmod_onResidual_185(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((pokemon.transformed) or (not (JS.truthy(pokemon.hp)))):
		return null
	var oldPokemon: Variant = pokemon.species
	var impersonation: Variant = battle.dex.species.get_(JS.getp(pokemon.set_, "name"))
	if ((JS.seq(JS.getp(pokemon.species, "baseSpecies"), JS.getp(impersonation, "baseSpecies"))) or ((JS.to_num(pokemon.hp) > JS.div(pokemon.maxhp, 2)))):
		return null
	battle.add("-activate", pokemon, "ability: Power Construct")
	var _f1: Variant = func(x: Variant = null) -> Variant:
		return (JS.seq(JS.getp((JS.getp(oldPokemon, "abilities")), x), JS.getp(pokemon.set_, "ability")))
	var _t2: Variant = JS.find(JS.keys(JS.getp(oldPokemon, "abilities")), _f1)
	var abilitySlot: Variant = (_t2 if (_t2) else "0")
	pokemon.formeChange(JS.getp(impersonation, "name"), battle.effect, true, abilitySlot)
	return null

static func _badnboostedmod_onBegin_186(battle: Variant) -> Variant:
	battle.add("rule", "Bad 'n Boosted Mod: All of a Pokemon's base stats below 70 are doubled.")
	return null

static func _badnboostedmod_onModifySpecies_187(battle: Variant, species: Variant = null) -> Variant:
	var newSpecies: Variant = JS.call_fn(battle.dex.deepClone, battle.dex, [species])
	JS.setp(newSpecies, "bst", 0)
	for _k1: Variant in JS.keys(JS.getp(newSpecies, "baseStats")):
		var stat: Variant = _k1
		if (JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), stat)) <= 70):
			JS.setp(JS.getp(newSpecies, "baseStats"), stat, JS.call_fn(battle.clampIntRange, battle, [(JS.to_num(JS.getp(JS.getp(newSpecies, "baseStats"), stat)) * 2), 1, 255]))
		JS.setp(newSpecies, "bst", JS.add(JS.getp(newSpecies, "bst"), JS.getp(JS.getp(newSpecies, "baseStats"), stat)))
	return newSpecies

static func _datapreview_onSwitchIn_188(battle: Variant, pokemon: Variant = null) -> Variant:
	var species: Variant = ((null if JS.nullish(pokemon.illusion) else pokemon.illusion.species) if ((null if JS.nullish(pokemon.illusion) else pokemon.illusion.species)) else pokemon.species)
	var gen: Variant = battle.gen
	if pokemon.illusion:
		JS.setp(pokemon.m, "revealed", false)
	var buf: Variant = "<li class=\"result\">"
	buf = buf + ("<span class=\"col numcol\">" + JS.getp(species, "tier") + "</span> ")
	buf = buf + ("<span class=\"col iconcol\"><psicon pokemon=\"" + JS.string(JS.getp(species, "id")) + "\"/></span> ")
	buf = buf + ("<span class=\"col pokemonnamecol\" style=\"white-space:nowrap\"><a href=\"https://dex.pokemonshowdown.com/pokemon/" + JS.string(JS.getp(species, "id")) + "\" target=\"_blank\">" + JS.getp(species, "name") + "</a></span> ")
	buf = buf + "<span class=\"col typecol\">"
	if JS.truthy(JS.getp(species, "types")):
		var _it1: Variant = JS.getp(species, "types")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var type: Variant = _it1[_i2]
			_i2 += 1
			buf = buf + ("<img src=\"https://play.pokemonshowdown.com/sprites/types/" + type + ".png\" alt=\"" + type + "\" height=\"14\" width=\"32\">")
	buf = buf + "</span> "
	if (gen >= 3):
		buf = buf + "<span style=\"float:left;min-height:26px\">"
		if ((JS.getp(JS.getp(species, "abilities"), "1")) and ((((gen >= 4)) or (JS.seq(JS.getp(battle.dex.abilities.get_(JS.getp(JS.getp(species, "abilities"), "1")), "gen"), 3))))):
			buf = buf + ("<span class=\"col twoabilitycol\">" + JS.getp(JS.getp(species, "abilities"), "0") + "<br />" + JS.getp(JS.getp(species, "abilities"), "1") + "</span>")
		else:
			buf = buf + ("<span class=\"col abilitycol\">" + JS.getp(JS.getp(species, "abilities"), "0") + "</span>")
		if ((JS.getp(JS.getp(species, "abilities"), "H")) and (JS.getp(JS.getp(species, "abilities"), "S"))):
			buf = buf + ("<span class=\"col twoabilitycol" + (" unreleasedhacol" if JS.getp(species, "unreleasedHidden") else "") + "\"><em>" + JS.getp(JS.getp(species, "abilities"), "H") + "<br />(" + JS.getp(JS.getp(species, "abilities"), "S") + ")</em></span>")
		elif JS.getp(JS.getp(species, "abilities"), "H"):
			buf = buf + ("<span class=\"col abilitycol" + (" unreleasedhacol" if JS.getp(species, "unreleasedHidden") else "") + "\"><em>" + JS.getp(JS.getp(species, "abilities"), "H") + "</em></span>")
		elif JS.getp(JS.getp(species, "abilities"), "S"):
			buf = buf + ("<span class=\"col abilitycol\"><em>(" + JS.getp(JS.getp(species, "abilities"), "S") + ")</em></span>")
		else:
			buf = buf + "<span class=\"col abilitycol\"></span>"
		buf = buf + "</span>"
	buf = buf + "<span style=\"float:left;min-height:26px\">"
	buf = buf + ("<span class=\"col statcol\"><em>HP</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "hp")) + "</span> ")
	buf = buf + ("<span class=\"col statcol\"><em>Atk</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "atk")) + "</span> ")
	buf = buf + ("<span class=\"col statcol\"><em>Def</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "def")) + "</span> ")
	if (gen <= 1):
		buf = buf + ("<span class=\"col statcol\"><em>Spc</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spa")) + "</span> ")
	else:
		buf = buf + ("<span class=\"col statcol\"><em>SpA</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spa")) + "</span> ")
		buf = buf + ("<span class=\"col statcol\"><em>SpD</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spd")) + "</span> ")
	buf = buf + ("<span class=\"col statcol\"><em>Spe</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spe")) + "</span> ")
	buf = buf + ("<span class=\"col bstcol\"><em>BST<br />" + JS.string(JS.getp(species, "bst")) + "</em></span> ")
	buf = buf + "</span>"
	buf = buf + "</li>"
	buf = ("<div class=\"message\"><ul class=\"utilichart\">" + buf + "<li style=\"clear:both\"></li></ul></div>")
	if pokemon.illusion:
		battle.add("-start", pokemon, "typechange", JS.join(pokemon.illusion.getTypes(true), "/"), "[silent]")
	else:
		battle.add("-start", pokemon, "typechange", JS.join(pokemon.getTypes(true), "/"), "[silent]")
	battle.add(("raw|" + buf))
	return null

static func _datapreview_onDamagingHit_189(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((target.hasAbility("illusion")) and (not (JS.truthy(JS.getp(target.m, "revealed"))))):
		var species: Variant = target.species
		var gen: Variant = battle.gen
		var buf: Variant = "<li class=\"result\">"
		buf = buf + ("<span class=\"col numcol\">" + JS.getp(species, "tier") + "</span> ")
		buf = buf + ("<span class=\"col iconcol\"><psicon pokemon=\"" + JS.string(JS.getp(species, "id")) + "\"/></span> ")
		buf = buf + ("<span class=\"col pokemonnamecol\" style=\"white-space:nowrap\"><a href=\"https://dex.pokemonshowdown.com/pokemon/" + JS.string(JS.getp(species, "id")) + "\" target=\"_blank\">" + JS.getp(species, "name") + "</a></span> ")
		buf = buf + "<span class=\"col typecol\">"
		if JS.truthy(JS.getp(species, "types")):
			var _it1: Variant = JS.getp(species, "types")
			var _i2: Variant = 0
			while _i2 < _it1.size():
				var type: Variant = _it1[_i2]
				_i2 += 1
				buf = buf + ("<img src=\"https://play.pokemonshowdown.com/sprites/types/" + type + ".png\" alt=\"" + type + "\" height=\"14\" width=\"32\">")
		buf = buf + "</span> "
		if (gen >= 3):
			buf = buf + "<span style=\"float:left;min-height:26px\">"
			if ((JS.getp(JS.getp(species, "abilities"), "1")) and ((((gen >= 4)) or (JS.seq(JS.getp(battle.dex.abilities.get_(JS.getp(JS.getp(species, "abilities"), "1")), "gen"), 3))))):
				buf = buf + ("<span class=\"col twoabilitycol\">" + JS.getp(JS.getp(species, "abilities"), "0") + "<br />" + JS.getp(JS.getp(species, "abilities"), "1") + "</span>")
			else:
				buf = buf + ("<span class=\"col abilitycol\">" + JS.getp(JS.getp(species, "abilities"), "0") + "</span>")
			if ((JS.getp(JS.getp(species, "abilities"), "H")) and (JS.getp(JS.getp(species, "abilities"), "S"))):
				buf = buf + ("<span class=\"col twoabilitycol" + (" unreleasedhacol" if JS.getp(species, "unreleasedHidden") else "") + "\"><em>" + JS.getp(JS.getp(species, "abilities"), "H") + "<br />(" + JS.getp(JS.getp(species, "abilities"), "S") + ")</em></span>")
			elif JS.getp(JS.getp(species, "abilities"), "H"):
				buf = buf + ("<span class=\"col abilitycol" + (" unreleasedhacol" if JS.getp(species, "unreleasedHidden") else "") + "\"><em>" + JS.getp(JS.getp(species, "abilities"), "H") + "</em></span>")
			elif JS.getp(JS.getp(species, "abilities"), "S"):
				buf = buf + ("<span class=\"col abilitycol\"><em>(" + JS.getp(JS.getp(species, "abilities"), "S") + ")</em></span>")
			else:
				buf = buf + "<span class=\"col abilitycol\"></span>"
			buf = buf + "</span>"
		buf = buf + "<span style=\"float:left;min-height:26px\">"
		buf = buf + ("<span class=\"col statcol\"><em>HP</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "hp")) + "</span> ")
		buf = buf + ("<span class=\"col statcol\"><em>Atk</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "atk")) + "</span> ")
		buf = buf + ("<span class=\"col statcol\"><em>Def</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "def")) + "</span> ")
		if (gen <= 1):
			buf = buf + ("<span class=\"col statcol\"><em>Spc</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spa")) + "</span> ")
		else:
			buf = buf + ("<span class=\"col statcol\"><em>SpA</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spa")) + "</span> ")
			buf = buf + ("<span class=\"col statcol\"><em>SpD</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spd")) + "</span> ")
		buf = buf + ("<span class=\"col statcol\"><em>Spe</em><br />" + JS.string(JS.getp(JS.getp(species, "baseStats"), "spe")) + "</span> ")
		buf = buf + ("<span class=\"col bstcol\"><em>BST<br />" + JS.string(JS.getp(species, "bst")) + "</em></span> ")
		buf = buf + "</span>"
		buf = buf + "</li>"
		buf = ("<div class=\"message\"><ul class=\"utilichart\">" + buf + "<li style=\"clear:both\"></li></ul></div>")
		battle.add("-start", target, "typechange", JS.join(target.getTypes(true), "/"), "[silent]")
		battle.add(("raw|" + buf))
		JS.setp(target.m, "revealed", true)
	return null

static func _rebalancelevels_onBegin_190(battle: Variant) -> Variant:
	var _f1: Variant = func(oldSpecies: Variant = null, set_: Variant = null, newSpecies: Variant = null) -> Variant:
		var oldLevel: Variant = JS.getp(set_, "level")
		var newStats: Variant = battle.spreadModify(JS.getp(newSpecies, "baseStats"), set_)
		var oldStats: Variant = battle.spreadModify(JS.getp(oldSpecies, "baseStats"), set_)
		if JS.seq(JS.json_stringify(newStats), JS.json_stringify(oldStats)):
			return oldLevel
		var statRatios: Variant = {"power": 0, "bulk": 0, "speed": 0}
		var statRatioTotal: Variant = 0
		JS.setp(statRatios, "power", JS.num(log(JS.div(((JS.getp(oldStats, "atk") + JS.getp(oldStats, "spa"))), ((JS.getp(newStats, "atk") + JS.getp(newStats, "spa")))))))
		statRatioTotal = statRatioTotal + JS.getp(statRatios, "power")
		JS.setp(statRatios, "bulk", ((JS.num(log(JS.div(((JS.getp(oldStats, "hp") * JS.getp(oldStats, "def")) * JS.getp(oldStats, "spd")), ((JS.getp(oldStats, "def") + JS.getp(oldStats, "spd")))))) - JS.num(log(JS.div(((JS.getp(newStats, "hp") * JS.getp(newStats, "def")) * JS.getp(newStats, "spd")), ((JS.getp(newStats, "def") + JS.getp(newStats, "spd")))))))))
		statRatioTotal = statRatioTotal + JS.getp(statRatios, "bulk")
		JS.setp(statRatios, "speed", JS.div(JS.num(log(JS.div(JS.getp(oldStats, "spe"), JS.getp(newStats, "spe")))), 2))
		statRatioTotal = statRatioTotal + JS.getp(statRatios, "speed")
		var newLevel: Variant = JS.min_(JS.floor_((JS.num(pow(exp(1.0), (JS.div(statRatioTotal, 5)))) * oldLevel)), battle.ruleTable.maxLevel)
		var overestimate: Variant = (newLevel > oldLevel)
		while (not JS.seq(newLevel, oldLevel)):
			newStats = battle.spreadModify(JS.getp(newSpecies, "baseStats"), set_)
			statRatioTotal = 0
			JS.setp(statRatios, "power", JS.num(log(JS.div(((JS.getp(oldStats, "atk") + JS.getp(oldStats, "spa"))), ((JS.getp(newStats, "atk") + JS.getp(newStats, "spa")))))))
			statRatioTotal = statRatioTotal + JS.getp(statRatios, "power")
			JS.setp(statRatios, "bulk", ((JS.num(log(JS.div(((JS.getp(oldStats, "hp") * JS.getp(oldStats, "def")) * JS.getp(oldStats, "spd")), ((JS.getp(oldStats, "def") + JS.getp(oldStats, "spd")))))) - JS.num(log(JS.div(((JS.getp(newStats, "hp") * JS.getp(newStats, "def")) * JS.getp(newStats, "spd")), ((JS.getp(newStats, "def") + JS.getp(newStats, "spd")))))))))
			statRatioTotal = statRatioTotal + JS.getp(statRatios, "bulk")
			JS.setp(statRatios, "speed", JS.div(JS.num(log(JS.div(JS.getp(oldStats, "spe"), JS.getp(newStats, "spe")))), 2))
			statRatioTotal = statRatioTotal + JS.getp(statRatios, "speed")
			if ((((overestimate) and ((statRatioTotal >= 0)))) or (((not (overestimate)) and ((statRatioTotal <= 0))))):
				break
			if overestimate:
				newLevel = newLevel - 1
			else:
				newLevel = newLevel + 1
		return newLevel
	var rebalanceLevel: Variant = _f1
	var _it2: Variant = battle.getAllPokemon()
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var poke: Variant = _it2[_i3]
		_i3 += 1
		var oldSpecies_2: Variant = battle.dex.species.get_(JS.getp(poke.set_, "species"))
		var newSpecies_2: Variant = poke.species
		JS.setp((poke), "level", JS.invoke(rebalanceLevel, [oldSpecies_2, poke.set_, newSpecies_2]))
		JS.setp(poke.set_, "level", JS.getp((poke), "level"))
		var stats: Variant = battle.spreadModify(JS.getp(poke.species, "baseStats"), poke.set_)
		if JS.truthy(JS.getp(poke.species, "maxHP")):
			JS.setp(stats, "hp", JS.getp(poke.species, "maxHP"))
		poke.baseMaxhp = JS.getp(stats, "hp")
		poke.maxhp = JS.getp(stats, "hp")
		poke.hp = JS.getp(stats, "hp")
		poke.baseStoredStats = stats
		var statName: Variant = null
		for _k4: Variant in JS.keys(poke.storedStats):
			statName = _k4
			JS.setp(poke.storedStats, statName, JS.getp(stats, statName))
		poke.speed = JS.getp(poke.storedStats, "spe")
		poke.details = poke.getUpdatedDetails()
	return null

static func _rebalancelevels_onValidateRule_191(battle: Variant) -> Variant:
	if not (JS.getp(JS.getp(battle, "format"), "team")):
		JS.throw_error(JS.error("The Rebalance Levels rule is only intended to work with randomized teams.", "Error"))
		return null
	if JS.truthy(JS.getp(battle, "ruleTable").adjustLevel):
		JS.throw_error(JS.error(("This format's rules force Pokemon to be level " + JS.string(JS.getp(battle, "ruleTable").adjustLevel) + ", so they can't be rebalanced."), "Error"))
		return null
	var _f1: Variant = func(r: Variant = null) -> Variant:
		return JS.getp(JS.getp(JS.getp(battle, "dex").data, "Rulesets"), r)
	var _f2: Variant = func(r_2: Variant = null) -> Variant:
		return (null if JS.nullish(r_2) else JS.getp(r_2, "onModifySpecies"))
	var speciesMods: Variant = JS.filter(JS.map(([] + JS.iter(JS.call_method(JS.getp(battle, "ruleTable"), "keys", []))), _f1), _f2)
	if not (JS.truthy(speciesMods.size())):
		JS.throw_error(JS.error("This format has no rules that modify base stats.", "Error"))
		return null
	return null
