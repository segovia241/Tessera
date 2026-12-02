#!/usr/bin/env python3
"""Saves PokéAPI's answers for some species, trimmed to what TSpeciesBuilder reads, as test fixtures.

For each species number: its pokemon-species, every variety (pokemon), the forms of those varieties,
its evolution chain and the chain's species, from TPokeApi's cache (the folder of the answers, named
as TPokeApi keeps them: pokemon-species_6.json, pokemon_10034.json...). A variety keeps only the
moves of the newest main game it learns by level in (TPokeApi.LEARNSET_GAMES), the one the builder
reads. Usage: make_pokeapi_fixtures.py <cache folder> <out folder> <number>...
"""
import json
import os
import sys

LEARNSET_GAMES = [["scarlet-violet", "the-teal-mask", "the-indigo-disk"],
    ["sword-shield", "the-isle-of-armor", "the-crown-tundra"], ["brilliant-diamond-shining-pearl"], ["ultra-sun-ultra-moon"],
    ["sun-moon"], ["omega-ruby-alpha-sapphire"], ["x-y"], ["black-2-white-2"], ["black-white"], ["heartgold-soulsilver"],
    ["platinum"], ["diamond-pearl"], ["emerald"], ["firered-leafgreen"], ["ruby-sapphire"], ["crystal"], ["gold-silver"],
    ["yellow"], ["red-blue"]]
SPECIES_KEYS = ["id", "name", "names", "varieties", "evolution_chain", "evolves_from_species", "gender_rate", "capture_rate",
    "growth_rate", "egg_groups", "color", "is_legendary", "is_mythical", "genera", "forms_switchable", "flavor_text_entries", "shape"]
## The languages kept of the texts (names, genera, Pokédex texts).
LANGUAGES = ["en", "es"]
POKEMON_KEYS = ["id", "name", "types", "stats", "abilities", "height", "weight", "base_experience", "forms", "moves"]
FORM_KEYS = ["id", "name", "form_name", "is_battle_only", "is_mega", "is_default", "trigger_conditions", "types", "version_group"]


def last(url):
    return url.rstrip("/").split("/")[-1]


def read(cache, name):
    with open(os.path.join(cache, name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def write(out, name, data):
    with open(os.path.join(out, name + ".json"), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))


def trim_pokemon(pokemon):
    out = {k: pokemon[k] for k in POKEMON_KEYS if k in pokemon}
    present = {d["version_group"]["name"] for m in pokemon.get("moves", []) for d in m["version_group_details"]
        if d["move_learn_method"]["name"] == "level-up"}
    game = next((g for g in LEARNSET_GAMES if present & set(g)), [])
    moves = []
    for move in pokemon.get("moves", []):
        details = [d for d in move["version_group_details"] if d["version_group"]["name"] in game]
        if details:
            moves.append({"move": move["move"], "version_group_details": details})
    out["moves"] = moves
    return out


def main():
    cache, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    for number in sys.argv[3:]:
        species = read(cache, "pokemon-species_" + number)
        trimmed = {k: species[k] for k in SPECIES_KEYS if k in species}
        trimmed["names"] = [n for n in species["names"] if n["language"]["name"] == "en"]
        trimmed["genera"] = [g for g in species.get("genera", []) if g["language"]["name"] in LANGUAGES]
        trimmed["flavor_text_entries"] = [{"flavor_text": e["flavor_text"], "language": {"name": e["language"]["name"]},
            "version": {"name": e["version"]["name"]}} for e in species.get("flavor_text_entries", []) if e["language"]["name"] in LANGUAGES]
        write(out, "pokemon-species_" + number, trimmed)
        chain_name = "evolution-chain_" + last(species["evolution_chain"]["url"])
        chain = read(cache, chain_name)
        write(out, chain_name, chain)
        pending = [chain["chain"]]
        while pending:
            node = pending.pop()
            other = "pokemon-species_" + last(node["species"]["url"])
            if not os.path.exists(os.path.join(out, other + ".json")):
                data = read(cache, other)
                write(out, other, {"id": data["id"], "name": data["name"],
                    "names": [n for n in data["names"] if n["language"]["name"] == "en"]})
            pending.extend(node["evolves_to"])
        for variety in species["varieties"]:
            pokemon_name = "pokemon_" + last(variety["pokemon"]["url"])
            pokemon = read(cache, pokemon_name)
            write(out, pokemon_name, trim_pokemon(pokemon))
            for form in pokemon["forms"]:
                form_name = "pokemon-form_" + last(form["url"])
                if os.path.exists(os.path.join(cache, form_name + ".json")):
                    data = read(cache, form_name)
                    write(out, form_name, {k: data[k] for k in FORM_KEYS if k in data})


if __name__ == "__main__":
    main()
