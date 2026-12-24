# MVSM-PVP-FOREVER

Addon para WoW Forever (1.60.1, Interface 16001). Avisa por voz buffs de inimigos de arena, avisa quando o healer do grupo está fora de alcance, abre um painel de rating e MMR dos seus personagens, mostra frames dos três inimigos da arena e restringe a tecla Tab a jogadores em PvP.

Veja também a versão em inglês: README.en.md

Autor: Mauri. Versão: 1.0.0.

## Sobre este projeto

Esta é a versão do MVSM-PVP-FOREVER para o WoW Forever, separada da versão do Retail. Não há arena anunciada no Forever, então voz, healer fora de alcance, frames de arena, DR e combat log de arena começam desligados, e Maestria e Versatilidade ficam ocultos. Ainda não foi testada dentro do jogo. As funções de arena descritas abaixo só valem se houver arena no Forever.

## Pacotes companheiros

- `MVSM-PVP_Waypoint`: cópia do WaypointUI 1.7.7 (AdaptiveX, GPLv3). Botão de opções na aba Waypoints.
- `MVSM-PVP_BGE`: cópia do BattleGroundEnemiesFixed 12.1.7.3 (RBGDEV, GPL v2/v3). Botão na aba Frames, ou /bge.
- Não ligue junto com os originais. Eles não recebem atualização pelo CurseForge.
- A lista de addons do jogo aparece ordenada.
- Menu de instalação: no primeiro `/mvsm` você escolhe os módulos; depois, o botão "Escolher módulos" ou `/mvsm install`.
- Conjuntos de transmog: botão "Conjuntos MVSM" em Coleções e no transmogrificador, ou Abrir conjuntos na aba Conjuntos. Filtros (PvP, PvE, coletados, favoritos), busca, ordem, lista de coleta com aviso (Shift+clique), favorito (botão direito) e modelo 3D com as peças. Só os conjuntos do próprio jogo.

## O que o addon faz

- Avisos por voz: quando um inimigo da arena ganha um buff importante (ofensivo ou defensivo), toca o som correspondente, falado em português ou em inglês (escolha na aba Voz). Só anuncia auras aplicadas; não anuncia casts, kicks nem trinket. Os sons ficam na pasta Sounds\ e são gerados pelo script gerar-sons.ps1 (gerar-sons-pt.py para o português).
- Healer fora de alcance: escreve HEALER FORA DE ALCANCE no centro da tela quando o healer do grupo de arena está fora de alcance. Só funciona na arena e só se você não for o healer. Fica desligado sozinho se houver outro addon ativo com a mesma função.
- Painel de rating e MMR: rating, MMR e histórico das suas partidas (2v2, 3v3, Solo Shuffle, Blitz, RBG) por personagem, além do último rating visto de quem apareceu no placar das suas partidas (aliados e inimigos) ou de quem você inspecionou. Abre com /mvsm sem argumentos.
- Frames de arena: vida, spec, cast e trinket dos três inimigos. Clique esquerdo seleciona, direito põe em foco. Teste com /mvsm test e trave com /mvsm lock. Fica desligado sozinho se houver outro addon ativo com a mesma função.
- Tab restrito: na arena, em campos de batalha e em combate PvP aberto no mundo, Tab e Shift-Tab miram apenas jogadores; fora disso, miram qualquer inimigo. Não grava nada nos seus atalhos de tecla. Fica desligado sozinho se houver outro addon ativo com a mesma função.
- Combat log de arena: se a opção log estiver ligada, liga o combat log ao entrar na arena e, ao sair, desliga o que o próprio addon ligou. A opção advancedCombatLogging do jogo continua ativada depois.
- Ícone no minimapa: clique abre a janela, botão direito abre a bolsa que junta os botões de minimapa dos outros addons (fica desligada sozinha com outro addon de mesma função). O ícone pode ser arrastado.
- Nameplates: ajustes do jogo (placas, cor de classe, pets, totens, escalas) e, por cima das placas, textura, cor, vida, número de arena e marca de alvo e foco. Não tem auras, filtros, ícones nem cast, e desliga sozinho com outro addon de nameplates ativo.
- Waypoints: /way x y nome, /way clear, até 8 locais salvos, seta com distância e coordenadas. Fica desligado sozinho com outro addon de mesma função ativo.
- Aviso de cooldown pronto: o ícone da habilidade pisca no meio da tela quando volta do cooldown, inclusive as do pet. Tamanho, duração, opacidade, posição, nome e lista de ignoradas. Trinkets e itens não são acompanhados.
- Mensagens: guarda até 30 conversas de sussurro (personagem e Battle.net) e responde pela janela. Textos que o jogo esconde dentro de instâncias não são guardados. Desliga sozinho com outro addon de mesma função ativo.
- Amigos: lista por grupos, usando a anotação "texto#Grupo", com sussurrar, convidar e editar grupos. Desliga sozinho com outro addon de mesma função ativo.
- Debuffs grandes: CC em ícone grande em você, no grupo e nos frames de arena, e o defensivo grande do inimigo. Desliga sozinho com outro addon de mesma função ativo.
- Bolsas: busca itens e ouro de todos os personagens, contagem no tooltip e atalho para as bolsas combinadas do jogo. Tem janela única de bolsas (abre sempre que a bolsa abriria, ou com /mvsm bags), com busca, organizar, ouro, espaços livres e consulta do banco, da Brigada e das bolsas dos outros personagens. O banco de guilda não entra. Desliga sozinho com outro addon de mesma função ativo.
- DR da arena: mostra os diminishing returns dos inimigos sobre as placas deles e, se você ligar, em barras de alvo e foco, com ½ ou imune, contagem e o trinket na placa. Meus DRs mostra o controle aplicado em você. Aba DR da arena, com botão de teste. Os dados dos inimigos vêm dos frames de arena do próprio jogo, que precisam ficar ligados.
- Modo de edição (/mvsm unlock): arraste os elementos do addon pela tela, com grade. Retratos, barras de ação, grupo, minimapa e outros elementos do jogo também se movem: a posição é gravada em um layout MVSM-PVP-FOREVER do Modo de Edição, copiado do atual (botão Layout original do jogo volta ao anterior). Tamanho desses elementos continua em Esc > Modo de Edição.
- Lista de amigos do jogo separada pelos grupos (abre e fecha cada um), com o personagem atual na cor da classe, nível, ícones de classe e facção, servidor, status, zona, raça e anotação. Clique num amigo para sussurrar, convidar ou editar os grupos. O botão Filtrar mostra só quem está online e ordena por nome, status ou jogo.
- Atributos do personagem: painel ao lado da janela, escolha do que aparece, casas decimais, índice, e nível, durabilidade, barra e custo de reparo em cada peça. Desliga sozinho com outro addon de mesma função ativo. A tecla C abre a tela do próprio jogo, sem os ornamentos e com os títulos na cor de destaque; o botão » na barra de título abre o painel lateral. Itens de incomum para cima ganham um brilho na cor da raridade, também na janela de bolsas (opção na tela Interface moderna).
- Retratos do jogo: cor de classe na vida, textura, moldura escura, ícone de classe, escala, esconder enfeites e tempo nas barras de cast. Desliga sozinho com outro addon de mesma função ativo.
- Barra de informações no topo ou no rodapé: ouro, Honor, Conquest, moedas marcadas na mochila, bolsas, durabilidade, local, FPS e latência, experiência e relógio. Desliga sozinho com outro addon de mesma função ativo.
- Erros de addons: guarda o erro com a pilha, avisa no chat e com som, ícone no minimapa e janela com busca, por sessão (/mvsm bugs). Desliga sozinho com outro addon de mesma função ativo. Não envia erros a outro jogador.
- Identidade visual: estilos prontos, fonte, textura das barras, molduras escuras e cor de destaque. Desliga sozinho com outro addon de mesma função ativo.
- Texturas de barra próprias e as compartilhadas por bibliotecas, em retratos, recurso, grupo e raide, ajudante, alvo do alvo, casts, nameplates e frames de arena.
- Texto de combate: fonte, tamanho e movimento dos números e o que aparece. Fontes suas em Fonts\custom1.ttf a custom3.ttf.
- Clicar na aba Amigos, Bolsas ou Personagem abre junto a tela do jogo.
- Inclui bibliotecas de terceiros (licenças em Libs\LICENCAS.txt).

Textura, cor da vida e moldura escura são escolhidas uma vez só, na aba Identidade visual, e valem para frames de arena, retratos e nameplates.

## Interface moderna

O botão Interface moderna, no topo da janela do addon, deixa escuras e lisas as janelas de Personagem, Grupo e PvP, Coleções, Amigos, Talentos e Comércio, além do menu do jogo. Dá para escolher a cor de destaque e a transparência.

## Requisitos

- WoW Forever, versão 1.60.1 (Interface 16001).
- O cliente precisa expor C_UnitAuras.AddAuraSound para os avisos de voz; se não expor, a voz fica desligada com uma mensagem no chat.
- Pasta Sounds\ com os arquivos .mp3 (gerados por gerar-sons.ps1).

## Como instalar

1. Copie a pasta MVSM-PVP-FOREVER para _forever_\Interface\AddOns\ do World of Warcraft.
2. Os sons já vêm na pasta Sounds\. Só rode powershell -File gerar-sons.ps1 (com a pasta Sounds\ existente) se mudar a lista de nomes no Voice.lua.
3. Feche e abra o jogo (um /reload não basta para arquivos novos).

## Como usar

O comando principal é /mvsm.

| Comando | O que faz |
|---|---|
| /mvsm | Abre ou fecha a janela, com o fundo na cor da sua classe. Há uma aba por módulo (voz, healer, frames, barras, Tab, minimapa, combat log), cada uma com liga/desliga, ajustes e teste, além das abas Geral (idioma) e Estatísticas. Na aba Frames você escolhe tamanho, letra, cor do cast e o que aparece escrito nas barras dos inimigos; textura e cor da vida ficam em Identidade visual. No healer você escolhe mensagem, tamanho, altura e cor. Posição, tamanho e linhas das barras continuam no Modo de Edição do jogo. |
| /mvsm test | Liga ou desliga o modo de teste dos frames de arena. |
| /mvsm lock | Trava a posição dos frames e sai do modo de teste. |
| /mvsm inspect | Pede ao servidor o rating PvP do alvo selecionado (precisa ser da sua facção, perto e fora de combate). |
| /mvsm som | Toca um aviso de exemplo de voz (Ice Block) para conferir o volume. |
| /mvsm voice | Liga ou desliga os avisos por voz. |
| /mvsm healer | Liga ou desliga o aviso de healer fora de alcance. |
| /mvsm frames | Liga ou desliga os frames de arena. |
| /mvsm tab | Liga ou desliga o alvo por Tab restrito. |
| /mvsm log | Liga ou desliga o combat log automático de arena. |
| /mvsm install | Abre o menu de instalação para escolher os módulos. |
| /mvsm unlock | Abre o modo de edição para mover os elementos da tela. |
| /mvsm way x y nome | Adiciona um waypoint (ex.: /mvsm way 45.2 60.1 Nome). |
| /mvsm bars | Liga ou desliga os ajustes das barras de ação. |
| /mvsm plates | Liga ou desliga as nameplates. |
| /mvsm pulse | Liga ou desliga o aviso de cooldown pronto. |
| /mvsm chat | Liga ou desliga o guardador de mensagens. |
| /mvsm friends | Liga ou desliga os grupos de amigos. |
| /mvsm debuffs | Liga ou desliga os debuffs grandes. |
| /mvsm bags | Abre a janela única de bolsas. |
| /mvsm character | Liga ou desliga os atributos e o nível nas peças. |
| /mvsm gameframes | Liga ou desliga os retratos do jogo. |
| /mvsm infobar | Liga ou desliga a barra de informações. |
| /mvsm bugs | Abre a janela de erros de addons. |

Depois de ligar ou desligar um módulo com /mvsm <modulo>, dê /reload para aplicar.

O painel mostra, por personagem: rating atual, melhor rating, vitórias e partidas, percentual de vitórias e as últimas partidas com rating, delta, MMR e vitórias sobre partidas (no Solo Shuffle, sobre rounds). O tooltip de um jogador mostra o último rating visto dele em PvP.

## Limitações (conferidas no código)

- Foi pouco testado dentro do jogo: a maior parte só em simulação, e o DR ainda não foi visto numa arena.
- Healer, frames e Tab ficam desligados enquanto outro addon com a mesma função estiver ativo.
- A voz (português ou inglês) só anuncia buffs (auras aplicadas); não anuncia casts, kicks nem trinket.
- Não guarda dados de jogadores que você nunca encontrou: só registra rating de quem apareceu no placar de partidas que você jogou ou de quem você inspecionou com /mvsm inspect, e rating/MMR só dos seus próprios personagens.
- Os sons de voz exigem a pasta Sounds\ gerada por gerar-sons.ps1.

## Solução de problemas

- Não aparece nada ou o painel não abre: verifique se o addon está ativo na tela de complementos do personagem e dê /reload.
- Voz não toca: confirme que Sounds\ contém os .mp3 gerados e que o cliente tem C_UnitAuras.AddAuraSound (caso contrário, o addon avisa no chat). Use /mvsm som para testar o volume.
- Frames de arena não aparecem: com outro addon de frames de arena ativo, os deste ficam desligados. Desative o outro e dê /reload.
- Healer não avisa: com outro addon de mesma função ativo, o módulo fica desligado. Além disso, o aviso só aparece na arena e só se você não for o healer.
- Tab não restringe alvos: com outro addon de alvo por Tab ativo, o módulo fica desligado.
- Mudança de módulo não surtiu efeito: dê /reload depois de /mvsm voice|healer|frames|tab|log.

## Créditos

Os complementos são cópias de addons GPL, com os avisos em CREDITS-MVSM.txt: WaypointUI (AdaptiveX) e BattleGroundEnemiesFixed (RBGDEV).
