"""Gera Sounds/pt/<nome>.mp3 com a voz online da Microsoft. Uso: pip install edge-tts; python gerar-sons-pt.py"""
import asyncio
import os
import re

import edge_tts

VOZ = "pt-BR-FranciscaNeural"
# nome em inglês no Voice.lua -> o que é falado
NOMES = {
    "Recklessness": "Temeridade", "Avatar": "Avatar", "Avenging Wrath": "Ira Vingativa",
    "Pillar of Frost": "Pilar de Gelo", "Army of the Dead": "Exército dos Mortos", "Metamorphosis": "Metamorfose",
    "Berserk": "Berserk", "Celestial Alignment": "Alinhamento Celestial", "Incarnation": "Encarnação",
    "Deep Breath": "Sopro Profundo", "Bestial Wrath": "Ira Bestial", "Trueshot": "Tiro Certeiro",
    "Combustion": "Combustão", "Icy Veins": "Veias Gélidas", "Power Infusion": "Infusão de Poder",
    "Ascendance": "Ascendência", "Malevolence": "Malevolência", "Adrenaline Rush": "Adrenalina",
    "Shadow Blades": "Lâminas Sombrias", "Shadow Dance": "Dança das Sombras", "Deathmark": "Marca da Morte",
    "Arcane Surge": "Surto Arcano", "Dragonrage": "Fúria Dracônica", "Voidform": "Forma do Vazio",
    "Doom Winds": "Ventos da Ruína", "Zenith": "Zênite", "Ice Block": "Bloco de Gelo",
    "Divine Shield": "Escudo Divino", "Protection": "Proteção", "Sacrifice": "Sacrifício", "Turtle": "Tartaruga",
    "Dispersion": "Dispersão", "Pain Suppression": "Supressão de Dor", "Guardian Spirit": "Espírito Guardião",
    "Ironbark": "Casca de Ferro", "Survival Instincts": "Instintos de Sobrevivência", "Barkskin": "Pele de Árvore",
    "Anti Magic Shell": "Carapaça Antimagia", "Icebound Fortitude": "Fortitude Gélida", "Lichborne": "Lich",
    "Cloak of Shadows": "Manto das Sombras", "Evasion": "Evasão", "Die by the Sword": "Morrer pela Espada",
    "Enraged Regeneration": "Regeneração Enfurecida", "Shield Wall": "Muralha", "Unending Resolve": "Determinação",
    "Dark Pact": "Pacto Sombrio", "Astral Shift": "Transferência Astral", "Blur": "Borrão", "Darkness": "Escuridão",
    "Fortifying Brew": "Cerveja Fortificante", "Touch of Karma": "Toque do Karma",
}


async def main():
    pasta = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(pasta, "Voice.lua"), encoding="utf-8") as arquivo:
        nomes = sorted(set(re.findall(r'\[\d+\] = "([^"]+)"', arquivo.read())))
    faltando = [n for n in nomes if n not in NOMES]
    assert not faltando, f"sem tradução: {faltando}"
    destino = os.path.join(pasta, "Sounds", "pt")
    os.makedirs(destino, exist_ok=True)
    for nome in nomes:
        caminho = os.path.join(destino, re.sub("[^A-Za-z]", "", nome) + ".mp3")
        await edge_tts.Communicate(NOMES[nome], VOZ, rate="+20%").save(caminho)
    print(f"{len(nomes)} sons em {destino}")


asyncio.run(main())
