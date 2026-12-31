#!/usr/bin/env python3
"""Reject simulator hold-tap fixtures that differ from the production keymap."""

import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent


def source(path):
    """Read a devicetree file without its comments."""
    return re.sub(r"/\*.*?\*/|//[^\n]*", "", (REPO / path).read_text(), flags=re.S)


def property_set(body):
    """Return a flat node's properties independent of order and spacing."""
    return {re.sub(r"\s+", "", prop) for prop in body.split(";") if prop.strip()}


def hold_taps(path):
    """Read flat hold-tap nodes, comparing all properties independent of spacing."""
    text = source(path)
    nodes = {}
    for label, body in re.findall(r"(\w+)\s*:\s*[\w-]+\s*\{([^{}]*)\}", text):
        properties = property_set(body)
        if 'compatible="zmk,behavior-hold-tap"' in properties:
            nodes[label] = properties
    if not nodes:
        raise ValueError(f"No hold-taps found in {path}")
    return nodes


def main():
    production = hold_taps("config/tomahawk56.keymap")
    fixtures = hold_taps("tests/hold-taps.dtsi")
    mismatches = [
        label
        for label in sorted(production.keys() | fixtures.keys())
        if production.get(label) != fixtures.get(label)
    ]
    if mismatches:
        sys.exit("Simulator hold-taps differ from production: " + ", ".join(mismatches))
    print(f"Simulator hold-taps match production ({len(production)} behaviors).")
    check_interaction_bindings()


def cells(node, name):
    """Return the text inside a node's `name = <...>` property."""
    match = re.search(rf"\b{name}\s*=\s*<([^>]*)>", node)
    if match is None:
        sys.exit(f"Missing property: {name}")
    return " ".join(match[1].split())


def nodes(text, name_pattern):
    """Map each innermost node whose name matches to its body."""
    return dict(re.findall(rf"\b({name_pattern})\s*\{{([^{{}}]*)\}}", text))


def defined_numbers(text, name):
    """Return the numbers in a `#define`, which may continue over several lines."""
    match = re.search(rf"^#define\s+{name}\b((?:.*\\\n)*.*)", text, flags=re.M)
    if match is None:
        sys.exit(f"Missing definition: {name}")
    return [int(value) for value in re.findall(r"\d+", match[1])]


def check_interaction_bindings():
    production = source("config/tomahawk56.keymap")
    fixture = source("tests/keymap-interactions/behavior_keymap.dtsi")
    layer_defines = r"^#define\s+(L_\w+)\s+(\d+)\s*$"
    production_layers = dict(re.findall(layer_defines, production, flags=re.M))
    for name, value in re.findall(layer_defines, fixture, flags=re.M):
        if production_layers.get(name) != value:
            sys.exit(f"Interaction layer constant differs from production: {name}")
    positions = [int(value) for value in cells(fixture, "test-key-positions").split()]

    for layer in ("base_layer", "symbols_layer", "functional_layer"):
        expected, actual = (
            re.findall(r"&[^&]*[^&\s]", cells(nodes(text, layer).get(layer, ""), "bindings"))
            for text in (production, fixture)
        )
        if actual != [expected[position] for position in positions]:
            sys.exit(f"Interaction bindings differ from production: {layer}")

    # Only the Space thumbs may stop a layer letter from becoming a hold.
    base = re.findall(r"&[^&]+", cells(nodes(production, "base_layer")["base_layer"], "bindings"))
    hold_keys = [i for i, binding in enumerate(base) if not binding.startswith("&safe_space_mt")]
    if defined_numbers(production, "LAYER_HOLD_KEYS") != hold_keys:
        sys.exit("LAYER_HOLD_KEYS must list every key except the Space thumbs")
    if defined_numbers(fixture, "LAYER_HOLD_KEYS") != [
        i for i, position in enumerate(positions) if position in hold_keys
    ]:
        sys.exit("Interaction LAYER_HOLD_KEYS differs from production")

    expected, actual = (nodes(text, r"settings_(?:left|right)") for text in (production, fixture))
    for name in ("settings_left", "settings_right"):
        if name not in expected or name not in actual:
            sys.exit(f"Missing combo: {name}")
        keys = cells(actual[name], "key-positions")
        production_keys = " ".join(str(positions[int(key)]) for key in keys.split())
        mapped = actual[name].replace(f"<{keys}>", f"<{production_keys}>")
        if property_set(mapped) != property_set(expected[name]):
            sys.exit(f"Interaction combo differs from production: {name}")
    print("Interaction bindings match production (Base, Symbols, Functional, Settings combos).")


if __name__ == "__main__":
    main()
