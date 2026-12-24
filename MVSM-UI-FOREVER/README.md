# MVSM UI Forever

Addon tudo em um de interface e utilidades de PvP para o WoW Forever (1.60.1, Interface 16001): Tab em jogadores, debuffs grandes, retratos e nameplates, visual na cor da classe, bolsas, amigos, mensagens e waypoints. Ainda não foi testado dentro do jogo.

**Português** | [English](README.en.md)

Autor: Mauri. Versão: 1.0.0.

## O que faz

- Tab só em jogadores em campos de batalha e em combate PvP no mundo.
- Debuffs grandes: controle (CC) em ícone grande em você e no grupo.
- Retratos do jogo: cor de classe, textura, moldura escura, ícone de classe e escala.
- Nameplates: textura, cor, vida e marca de alvo e foco.
- Barras de ação, modo de edição da interface (`/mvsm unlock`) e identidade visual na cor da classe.
- Interface moderna nas janelas do jogo.
- Personagem: atributos, nível e durabilidade em cada peça e brilho na cor da raridade.
- Conjuntos de transmog, bolsas em janela única, amigos em grupos e mensagens de sussurro.
- Waypoints (`/way x y nome`), aviso de cooldown pronto, texto de combate e barra de informações.
- Erros de addons, ícone no minimapa e lista de addons ordenada.

Cada módulo desliga sozinho quando há outro addon ativo com a mesma função.

Não há arena nem PvP ranqueado no Forever, por isso este projeto não tem avisos por voz, healer fora de alcance, frames de arena, DR, combat log de arena nem painel de rating.

## Complementos

| Pasta | O que é | Licença |
|---|---|---|
| `MVSM-UI_BGE` | cópia do BattleGroundEnemiesFixed, de RBGDEV (`/bge`), com os textos em português do Brasil completados | GPL (`LICENSE` e `CREDITS-MVSM.txt`) |
| `MVSM-UI_Waypoint` | cópia do WaypointUI, de AdaptiveX | GPLv3 (`CREDITS-MVSM.txt`) |

Bibliotecas de terceiros: ver `Libs/LICENCAS.txt` na pasta do addon.

## Instalação

1. Copie `MVSM-UI-FOREVER`, `MVSM-UI_BGE` e `MVSM-UI_Waypoint` para `World of Warcraft\_forever_\Interface\AddOns`.
2. Feche e abra o jogo.

## Comandos

| Comando | O que faz |
|---|---|
| `/mvsm` | Abre ou fecha a janela (na primeira vez, a escolha de módulos). |
| `/mvsm install` | Escolhe os módulos. |
| `/mvsm unlock` | Modo de edição. |
| `/mvsm bags` | Abre a janela de bolsas. |
| `/mvsm bugs` | Abre os erros de addons. |
| `/way x y nome` | Marca um local. |
