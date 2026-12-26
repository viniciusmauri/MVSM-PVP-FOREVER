# MVSM UI Forever

Addon tudo em um de interface e utilidades para o WoW Forever (1.60.1, Interface 16001): PvP em campo de batalha, frames de cura, bolsas, casa de leilões, guia, farm, mapa e visual único em todas as janelas.

**Português** | [English](README.en.md)

Autor: Mauri. Versão: 1.6.1.

**Estado:** a API usada foi conferida no código do cliente do Forever e tudo foi testado em simulação. Ainda não foi testado dentro do jogo.

## Telas

Fotos tiradas no MVSM UI do Retail, com o tema Quadrinhos. O visual é o mesmo; o conteúdo e a disposição de algumas telas mudam no Forever.

![Interface](media/01-interface.jpg)

| | |
|---|---|
| ![Molduras de janelas e retratos](media/02-molduras.jpg)<br>Molduras de janelas e retratos | ![Tema, fonte e texturas](media/03-visual.jpg)<br>Tema, fonte e texturas |
| ![Personagem](media/04-personagem.jpg)<br>Personagem (atributos e disposição são outros no Forever) | ![Conjuntos de transmog](media/05-conjuntos.jpg)<br>Conjuntos de transmog |
| ![Bolsas](media/06-bolsas.jpg)<br>Bolsas (o filtro e a sigla de expansão são só do Retail) |   |

## Novidades da 1.6.1

- Recarregar agora voltou a funcionar: o jogo bloqueava o recarregar pedido pelo addon.

## Novidades da 1.6.0

- Guia de level refeito: rota numerada a partir de onde você está, por distância, XP, entregas e campanha, com as próximas missões da mesma história logo abaixo.
- O guia começa ao aceitar uma missão, e a seta passa sozinha ao próximo passo quando você completa ou entrega. Se você marcar outra missão, ele espera.
- Aba Zonas no guia: as zonas do continente com nível, história e missões para pegar. Quando a zona acaba, o guia aponta a próxima.

## Novidades da 1.5.1

- As molduras do MVSM UI (Tinta, Quadrinho, Metal, Ouro, Pedra, Neon, Cantos, Espinhos e Aliança) agora também nas barras: aba Frames, opção Moldura, em meu frame, alvo, foco, party e raid. A do retrato se escolhe na mesma aba.
- Moldura nova, Aliança: azul com frisos de ouro. Serve às barras, janelas, retratos e minimapa.
- Letras dos frames mais legíveis, com contorno, sombra e tamanho maior. A aba Frames > Letras muda fonte, contorno, tamanho e o quanto a barra escurece atrás delas.
- Barra de recurso: a vida usa a cor da sua classe, e um botão põe a barra no centro, embaixo do personagem. Quem nunca a moveu recebe a pergunta ao entrar.
- Animação de crítico: a chave que desliga tudo e a que tira só a animação ficaram com nome claro, em PvP > Abates e crítico.

## Novidades da 1.5.0

- Aba Frames em Interface: tamanho e estilo do seu frame, alvo, foco, party e raid, tudo no mesmo lugar.
- Alvo e foco têm barras próprias como as suas, com botão para deixar igual ao seu frame. Quem já usava o Meu frame ganha os dois assim. A opção Vida grande no alvo e foco virou isto.
- Party e raid do jogo aceitam de 72 × 36 a 144 × 72, limite do próprio jogo. Para o grupo, os quadros do MVSM UI vão de 80 × 28 a 300 × 120.
- Nome com sobrenome nos frames, nas nameplates e no cast do grupo: antes aparecia só o primeiro nome.

## Novidades da 1.4.0

- Sequência de abates: Double Kill, Triple Kill, Multi Kill e Monster Kill quando o golpe final em um jogador é seu, com estouro na tela e locutor. Fica em PvP, aba Abates.
- Aviso de crítico no estilo gibi, com um grito. Dá para tirar o som, o estouro ou o aviso inteiro na mesma aba.

## Novidades da 1.3.2

- Segundos do cooldown nos botões das barras: a opção do próprio jogo agora vem ligada. Para desligar: Options > Action Bars > Show Numbers for Cooldowns.
- Opções do jogo: a prévia do quadro de raide tem espaço próprio, sem as linhas passando por trás dela.

## Novidades da 1.3.1

- Meu frame, em Interface: barras de vida e recurso do seu retrato no tamanho que você quiser, puxando o canto na tela, com escolha de moldura, cor, texto e retrato.
- O guia abre sozinho quando você aceita uma missão. Em combate, espera a luta acabar; dá para desligar na aba Guia.
- Molduras também no minimapa: os oito desenhos, em Interface moderna > Moldura do minimapa.
- Correção dos erros de ação bloqueada e de vida dos frames em combate: menu do jogo, dicas e tela do personagem não são mais tocados pelo código do addon.
- Clicar na honra ou nas moedas da barra de informações abre a tela do personagem, não mais direto a aba de moedas.

## Novidades da 1.3.0

- Copiar perfil: cada personagem tem um perfil por conjunto de talentos que se salva sozinho, e um clique copia a interface inteira, com barras, teclas e macros, em outro. As mudanças valem só para ele ou para a conta.
- Barra de recurso da classe, a do próprio jogo com o visual do addon.
- Botões das barras mudam de cor fora de alcance ou sem recurso.
- Anel no cursor com o global cooldown e a sua conjuração.
- Patches do jogo (`/mvsm patch`): o que mudou no Forever desde o lançamento, com o PvP e as classes primeiro.
- Barra de informações: aviso de sussurro novo, que abre a conversa com um clique.
- Gráficos por local: a sugestão agora usa o perfil leve também em dungeon.
- Página Sobre (`/mvsm sobre`) e menu novo Barras de ação, com tudo o que é das barras.

## O que faz

### PvP

- Tab só em jogadores em campos de batalha e em combate PvP no mundo.
- Fila: tempo de espera na tela, contagem para aceitar e som ao abrir e perto do fim.
- Debuffs grandes: controle (CC) em ícone grande em você e no grupo.
- Frames de cura para grupos de até 5, na função de healer: vida, cura a caminho, escudo, seus HoTs, o que você dissipa e alcance. Para curar com o clique, use o Click Casting do próprio jogo.
- Ordem do grupo: você em cima, no meio ou embaixo, com teclas para mirar cada posição.
- Talentos: escolhe qual conjunto (principal ou secundário) usar em campo de batalha, dungeon e mundo, lembra ao entrar no lugar e troca com um clique.
- Nameplates: textura, cor, vida, marca de alvo e foco, ícone de classe, totens importantes, cast colorido e debuffs por ID da magia.
- Brilho no trinket pronto.

### PvE e farm

- Guia (`/mvsm guide`): rota numerada das missões, com as próximas da mesma história e a próxima zona do seu nível, receitas que ainda sobem a profissão e onde você já coletou cada material. Tudo vem dos dados do jogo, sem roteiro pronto. Abre sozinho quando você aceita uma missão, fora de combate e de instância (dá para desligar).
- Farm de gold (`/mvsm farm`): sessão com ouro, saque e valor por hora, pontos de plantas e minérios no mapa e no minimapa e rota da zona.
- Viagem rápida (`/mvsm viagem`): pedra de regresso, aparelhos de engenharia e teleportes e portais de mago, xamã e druida, com a recarga.
- Reputação (`/mvsm rep`): quanto falta em cada facção e no posto de PvP, e as missões diárias e semanais em aberto.
- Conversa e missões: respostas numeradas, uma tecla para aceitar e entregar, letra maior e recompensas comparadas.
- Filtro de grupos, ao lado da lista do Group Finder: idade, vaga para você, healer, tank, classe e jogador sozinho.

### Itens e personagem

- Melhoria de itens: compara a peça com a que você usa, para a função escolhida, com os atributos do Forever e o espaço de arma à distância. Avisa ao coletar e marca nas bolsas e no tooltip. Os pesos iniciais são estimativa e podem ser mudados ou colados.
- Bolsas em janela única, com busca e itens dos outros personagens.
- Reagentes: mostra no tooltip as profissões que usam o item. Abra cada profissão uma vez para ele aprender.
- Casa de leilões: busca completa, histórico de preço, listas de compras, venda, venda em lote, meus leilões e custo das receitas.
- Personagens (`/mvsm chars`): nível, nível de item, posto de PvP, Honor e ouro de cada um.
- Personagem: atributos, nível e durabilidade em cada peça e brilho na cor da raridade.
- Ouro alvo: ao abrir o banco, guarda o que passa do valor escolhido e saca o que falta, quando o jogo libera o banco da conta.
- Conveniências: vende o lixo, repara, saque rápido, missões e duelos.
- Coleções e conjuntos de transmog: montarias de PvP, brinquedos favoritos primeiro, filtros e lista de coleta.

### Interface

- Visual moderno em todas as janelas do jogo, com cor de destaque, fonte e textura à escolha. Dá para desligar por grupo de janelas.
- Temas: MVSM, Quadrinhos (com texturas próprias de gibi) e Pixel.
- Textura de fundo das janelas, no botão Interface moderna: 20 texturas próprias em miniatura, na cor de destaque e em três intensidades. Vale na hora em todas as janelas que o addon veste, inclusive a do personagem (tecla C). De início acompanha a textura das barras.
- Molduras, na aba Molduras do mesmo botão: nove desenhos próprios para as janelas e, em separado, para os retratos do jogador, do alvo e do foco e para o minimapa. Vêm desligadas.
- Linhas e colunas separadas: cada linha de lista vira um bloco com contorno, o menu da esquerda ganha cor e margem próprias e o item escolhido fica na cor de destaque. Na tela do personagem, cada atributo tem o seu bloco.
- Frames, em Interface > Frames: barras próprias de vida e recurso no seu retrato, no alvo e no foco, com largura e altura à escolha (nos botões ou puxando o canto na tela), moldura, cor, textos e retrato opcional. Os frames de party e de raid também mudam de tamanho e moldura ali; os do próprio jogo aceitam de 72 × 36 a 144 × 72 e ficam gravados no Modo de Edição. As barras do jogo continuam por baixo, transparentes, e recebem o clique. A área de clique só muda fora de combate. Só testado em simulação.
- Retratos do jogo: cor de classe, textura, layout sem retrato, tempo de cast e barras de cast do grupo e do pet.
- Barras de ação, aviso de cooldown pronto, texto de combate e medidor de dano do jogo com o mesmo visual.
- Copiar perfil: cada personagem e conjunto de talentos tem um perfil que se salva sozinho alguns segundos depois de cada mudança. Um clique copia para outro personagem a configuração do addon, o layout do Modo de Edição, os ajustes do jogo mexidos pelo addon, as barras, as teclas e as macros, e dá para escolher o que vai. Na mesma classe a cópia é exata, com cada magia no rank que o personagem tem; em outra, kick, defensivos, stun, CC, mobilidade, dispel, purge e burst vão para os mesmos botões (a lista de magias foi escrita à mão e ainda não foi conferida no jogo: a que estiver errada só não é movida). Desfazer volta ao que havia antes. As mudanças podem valer só para um personagem ou para a conta inteira.
- Abates e crítico: conta os seus golpes finais em jogadores até você morrer (ou só os seguidos, com até 15 segundos entre eles) e avisa os críticos no alvo. O combat log é fechado para addons: em grupo, o crítico é atribuído a você quando chega logo depois de uma magia sua, e pode errar. Só testado em simulação.
- Cor dos botões: o ícone fica vermelho fora de alcance e azul sem recurso, nas barras 1 a 8, com cores à sua escolha.
- Barra de recurso: a barra pessoal do próprio jogo (vida, mana, raiva ou energia e os combo points de Rogue e Druid), com a textura e a fonte do addon. É ligada uma vez; depois vale a sua escolha.
- Anel no cursor: círculo para achar o mouse na luta, com o global cooldown e a sua conjuração em volta.
- Barra de informações: ouro, aviso de sussurro novo (clique para abrir a conversa), Honor, moedas, bolsas, durabilidade, local, FPS e latência, experiência e relógio.
- Patches do jogo (`/mvsm patch`, ou o botão no menu lateral): resumo próprio das notas e hotfixes oficiais do Forever, com PvP e classes primeiro e o link para copiar. Vem dentro do addon e é atualizado a cada versão.
- Modo de edição (`/mvsm unlock`), mover janelas do jogo e cadeado nas janelas do addon.
- Chat com links clicáveis, cópia e nomes curtos de canal ([2] no lugar de [2. Comércio]; vem desligado), sussurros guardados e amigos em grupos.
- Waypoints (`/way x y nome`) com seta.
- Gráficos por local, perfis de um clique, erros de addons (`/mvsm bugs`), ícone no minimapa e lista de addons ordenada.

Cada módulo liga e desliga, e para sozinho quando há outro addon conhecido ativo com a mesma função.

## O que existe no MVSM UI do Retail e não veio

| Módulo | Motivo |
|---|---|
| Avisos por voz, healer fora de alcance, frames de arena, DR, burst, kicks e trinket dos aliados, tempo de arena, combat log de arena, painel de rating, `/gg` | O Forever não tem arena nem PvP ranqueado. |
| Análise das partidas ranqueadas | O Forever não tem arena nem PvP ranqueado. |
| Preço do WoW Token | O Forever não tem WoW Token. |
| Cronômetro de Mítica+, Delves e missões mundiais | Esse conteúdo não existe no Forever. |
| Great Vault, Conquest, gemas e nível de item de PvP | Esses sistemas não existem no Forever. |
| Região dos grupos | O Forever não informa o nome do reino. |
| Builds por código e copiar o build do alvo | O Forever usa dois conjuntos de talentos. O módulo foi refeito para isso. |
| Expansão dos itens | Há uma expansão só. Ficou a parte dos reagentes. |

## Complementos

| Pasta | O que é | Licença |
|---|---|---|
| `MVSM-UI_BGE` | cópia do BattleGroundEnemiesFixed, de RBGDEV (`/bge`), com os textos em português do Brasil completados | GPL (`LICENSE` e `CREDITS-MVSM.txt`) |
| `MVSM-UI_Waypoint` | cópia do WaypointUI, de AdaptiveX | GPLv3 (`CREDITS-MVSM.txt`) |

O MVSM UI Forever é de Mauri, sob a GPLv3. Bibliotecas e fontes de terceiros: `Libs/LICENCAS.txt` e `Fonts/LICENCAS.txt` na pasta do addon.

## Instalação

1. Copie `MVSM-UI-FOREVER`, `MVSM-UI_BGE` e `MVSM-UI_Waypoint` para `World of Warcraft\_forever_\Interface\AddOns`.
2. Feche e abra o jogo. Um `/reload` não basta para arquivos novos.

## Comandos

| Comando | O que faz |
|---|---|
| `/mvsm` | Abre ou fecha a janela (na primeira vez, a escolha de módulos). |
| `/mvsm install` | Escolhe os módulos. |
| `/mvsm unlock` | Modo de edição. |
| `/mvsm bags` | Abre a janela de bolsas. |
| `/mvsm guide` | Abre o guia de level, profissão e farm. |
| `/mvsm farm` | Abre a sessão de farm. |
| `/mvsm viagem` | Abre a viagem rápida. |
| `/mvsm rep` | Abre a reputação e as diárias. |
| `/mvsm chars` | Abre o painel de personagens. |
| `/mvsm bugs` | Abre os erros de addons. |
| `/mvsm patch` | Abre o resumo dos patches do jogo. |
| `/mvsm sobre` | Abre a página Sobre: ideia do projeto, versão, novidades e créditos. |
| `/mvsm módulo` | Liga ou desliga um módulo; dê `/reload` depois. `/mvsm ajuda` mostra os nomes. |
| `/way x y nome` | Marca um local. |
| `/bge` | Abre as opções do MVSM BGE. |
