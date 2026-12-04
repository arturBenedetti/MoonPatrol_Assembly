; ============================================================
; MOON PATROL - TDE B
; Etapa 2: Menu inicial com cores e acesso direto a VRAM (A000h)
; Ambiente: GUI Turbo Assembler / TASM 4.1
; Arquitetura: Intel 8086
; Modo de Video: 13h (320x200 pixels, 256 cores)
; ============================================================

.MODEL SMALL
.STACK 100h

.DATA

; ---------------- Tempo de jogo ----------------
TEMPO_INICIAL  EQU 60       ; duracao da partida em segundos
COL_TEMPO      EQU 33       ; coluna de texto do contador de tempo (x = 33*8 = 264)
tempoRestante  DW 60        ; segundos que faltam (chega a 0 = GAME OVER)
ultimoTick     DW 0         ; ultimo valor lido do relogio da BIOS (18,2 ticks/s)

; ---------------- Jipe: posicao e movimento ----------------
jipeX   DW 0                ; posicao X atual do jipe (px)
jipeY   DW 160              ; posicao Y atual do jipe (px, topo do sprite)
VELOCIDADE EQU 3            ; pixels andados por toque nas setas esquerda/direita
LIMITE_X   EQU 140          ; X maximo do jipe: metade da tela (160) - largura do jipe (20)

; ---------------- Jipe: salto ----------------
CHAO         EQU 183        ; Y do jipe quando esta no chao
ALTURA_PULO  EQU 15         ; altura maxima do salto (px acima do chao)
VEL_PULO     EQU 1          ; px por quadro na subida e na descida
DESLOC_TOPO  EQU 5          ; px de cenario que o jipe fica parado no topo do salto
estadoPulo   DB 0           ; fase do salto: 0 = chao, 1 = subindo, 2 = topo, 3 = descendo
deslocTopo   DW 0           ; px de cenario ja passados enquanto esta no topo
oldX         DW 0           ; X do jipe no quadro anterior (para apagar)
oldY         DW 0           ; Y do jipe no quadro anterior (para apagar)

; ---------------- Tiros do jipe ----------------
LIMITE_SUP       EQU 15     ; linha onde o tiro superior desaparece (limite do espaco lunar)
TIRO_SUP_ALT     EQU 4      ; altura do tiro superior (largura fixa de 2 px)
VEL_TIRO_SUP     EQU 4      ; px por quadro do tiro superior (sobe)
VEL_TIRO_FRENTE  EQU 4      ; px por quadro do tiro frontal (vai para a direita)
ALCANCE_FRENTE   EQU 50     ; distancia maxima do tiro frontal (px)
COR_TIRO_SUP     EQU 0Eh    ; cor do tiro superior (amarelo)
COR_TIRO_FRENTE  EQU 0Ch    ; cor do tiro frontal (vermelho)

pedidoTiro   DB 0           ; 1 = barra de espaco apertada neste quadro
tiroSupAtivo DB 0           ; 1 = existe um tiro superior no ar
tiroSupX     DW 0           ; X do tiro superior
tiroSupY     DW 0           ; Y (linha do topo) do tiro superior
tiroFrAtivo  DB 0           ; 1 = existe um tiro frontal no ar
tiroFrX      DW 0           ; X do tiro frontal
tiroFrY      DW 0           ; Y do tiro frontal
tiroFrDist   DW 0           ; px que o tiro frontal ja percorreu (para no ALCANCE_FRENTE)

; ---------------- Naves alienigenas ----------------
MAX_NAVES   EQU 3           ; maximo de naves por grupo (tamanho dos arrays)
NAVE_W      EQU 14          ; largura da nave (px)
NAVE_H      EQU 14          ; altura da nave (px)
NAVE_Y_MIN  EQU 15          ; linha minima onde uma nave pode aparecer
NAVE_Y_MAX  EQU 100         ; linha maxima onde uma nave pode aparecer
NAVE_DIST   EQU 30          ; distancia vertical minima entre naves do mesmo grupo (px)
VEL_NAVE    EQU 1           ; px por quadro (movimento para a esquerda)
ESPERA_NAVE EQU 140         ; quadros entre a entrada de uma nave e a proxima do grupo (~2 s)

naveAtiva   DW 0, 0, 0      ; 1 = a nave esta na tela
naveEspera  DW 0, 0, 0      ; quadros que faltam para a nave entrar na tela
naveX       DW 0, 0, 0      ; X de cada nave
naveY       DW 0, 0, 0      ; Y de cada nave
tipoGrupo   DW 0            ; tipo do grupo: 0, 2 ou 4 (indice em bytes na tabNaves)
qtdGrupo    DW 0            ; quantidade de naves do grupo atual (1 a 3)
yMinProx    DW 0            ; menor Y permitido para a proxima nave (anterior + NAVE_DIST)
navesVivas  DW 0            ; naves do grupo ainda ativas ou esperando para entrar
apagarFlag  DB 0            ; 0 = a rotina de nave desenha, 1 = apaga
semente     DW 1234h        ; semente do gerador de numeros aleatorios

; ---------------- Bombas das naves ----------------
BOMBA_W     EQU 2           ; largura da bomba (px)
BOMBA_H     EQU 4           ; altura da bomba (px)
VEL_BOMBA   EQU 2           ; px por quadro (cai para baixo)
SOLO        EQU 193         ; linha do solo (topo do piso = CHAO + altura do jipe)
COR_BOMBA   EQU 0Fh         ; cor da bomba (branco)

bombaAtiva  DW 0, 0, 0      ; 1 = a nave de mesmo indice tem uma bomba no ar
bombaX      DW 0, 0, 0      ; X de cada bomba
bombaY      DW 0, 0, 0      ; Y de cada bomba
naveTimer   DW 0, 0, 0      ; quadros ate o proximo disparo de cada nave
vidas       DB 3            ; vidas restantes (0 = GAME OVER)

; ---------------- Pontuacao ----------------
COL_PONTOS     EQU 17       ; coluna de texto do placar (x = 17*8 = 136)
PONTOS_NAVE    EQU 100      ; pontos por nave destruida
pontos         DW 0         ; pontuacao atual

; ---------------- Piso ----------------
COR_PISO    EQU 0Eh         ; cor do piso (amarelo)
PISO_ALT    EQU 200 - SOLO  ; altura do piso: da linha SOLO ate o fim da tela (30 px)

; ---------------- Crateras ----------------
MAX_CRAT    EQU 3           ; maximo de crateras ao mesmo tempo (tamanho dos arrays)
CRAT_W      EQU 14          ; largura da cratera (px)
CRAT_H      EQU 7           ; altura da cratera (px)
CRAT_DIST   EQU 150         ; distancia horizontal minima entre crateras (px)
VEL_CHAO    EQU 1           ; px por quadro que o cenario anda para a esquerda
PONTOS_CRAT EQU 50          ; pontos por cratera superada (e por rocha destruida/superada)
CRAT_FOLGA  EQU 3           ; tolerancia: jipe conta como "no ar" se jipeY <= CHAO - CRAT_FOLGA

crateraAtiva  DW 0, 0, 0    ; 1 = cratera ativa na tela
crateraX      DW 0, 0, 0    ; X de cada cratera
crateraTipo   DW 0, 0, 0    ; tipo: 0, 2 ou 4 (indice em bytes na tabCrat)
gapCrat       DW 0          ; px de cenario ate nascer a proxima cratera
modoCrat      DB 0          ; 0 = rotina de cratera desenha, 1 = apaga
crateraEstado DW 0, 0, 0    ; 0 = pendente (ainda vale pontos/dano), 1 = ja resolvida

; ---------------- Rochas ----------------
MAX_ROCHAS   EQU 4          ; maximo de rochas ao mesmo tempo (tamanho dos arrays)
ROCHA_W      EQU 12         ; largura da rocha (px)
ROCHA_H      EQU 10         ; altura da rocha (px)
ROCHA_Y      EQU SOLO - ROCHA_H ; Y do topo da rocha (apoiada no piso = 160)
ROCHA_MARGEM EQU 30         ; folga minima entre a rocha e as crateras vizinhas (px)
ROCHA_FOLGA  EQU 5          ; tolerancia na colisao: jipe conta como "no ar" mais cedo
JIPE_H       EQU 10         ; altura do jipe (px)
JIPE_W       EQU 20         ; largura do jipe (px)
JIPE_X_INI   EQU 0          ; coluna onde o jipe (re)nasce

rochaAtiva   DW 0, 0, 0, 0  ; 1 = rocha ativa na tela
rochaX       DW 0, 0, 0, 0  ; X de cada rocha
rochaTipo    DW 0, 0, 0, 0  ; tipo: 0, 2, 4 ou 6 (indice em bytes na tabRocha)
rochaHits    DW 0, 0, 0, 0  ; tiros recebidos (so a rocha 4 precisa de 2)
rochaEstado  DW 0, 0, 0, 0  ; 0 = pendente, 1 = resolvida (superada ou colidiu)
modoRocha    DB 0           ; 0 = rotina de rocha desenha, 1 = apaga

; Titulos sem espacos desnecessarios nas pontas (Carregamento ultra-rapido)
titulo1  DB '__  __', '$'
titulo2  DB '|  \/  |', '$'
titulo3  DB '| \  / | ___   ___  _ __', '$'
titulo4  DB '| |\/| |/ _ \ / _ \|  _ \', '$'
titulo5  DB '| |  | | (_) | (_) | | | |', '$'
titulo6  DB '|_|__|_|\___/ \___/|_| |_|_', '$'
titulo7  DB '|  __ \    | |           | |', '$'
titulo8  DB '| |__) |_ _| |_ _ __ ___ | |', '$'
titulo9  DB '|  ___/ _` | __| __//_  \| |', '$'
titulo10 DB '| |  | (_| | |_| | | (_) | |', '$'
titulo11 DB '|_|   \__,_|\__|_|  \___/|_|', '$'

goG1  DB '  ___   _   __  __ ___ ', '$'
goG2  DB ' / __| /_\ |  \/  | __|', '$'
goG3  DB '| (_ |/ _ \| |\/| | _| ', '$'
goG4  DB ' \___/_/ \_\_|  |_|___|', '$'

goO1  DB '   _____   _____ ___ ', '$'
goO2  DB '  / _ \ \ / / __| _ \', '$'
goO3  DB ' | (_) \ V /| _||   /', '$'
goO4  DB '  \___/ \_/ |___|_|_\', '$'

GO_COL_G   EQU 8     ; (40 - 23) / 2
GO_COL_O   EQU 9     ; (40 - 21) / 2
GO_LIN_G   EQU 8     ; GAME nas linhas de texto 8 a 11
GO_LIN_O   EQU 13    ; OVER nas linhas de texto 13 a 16

jogarTxt  DB 'JOGAR', '$'
sairTxt   DB 'SAIR', '$'
msgSair   DB 'Obrigado por jogar!', '$'
msgScore       DB 'SCORE: ', '$'

relogio_map DB 0, 0, 0Eh, 0Eh, 0Eh, 0, 0
            DB 0, 0Eh, 0Eh, 00h, 0Eh, 0Eh, 0
            DB 0Eh, 0Eh, 0Eh, 00h, 0Eh, 0Eh, 0Eh
            DB 0Eh, 0Eh, 0Eh, 00h, 00h, 00h, 0Eh
            DB 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh
            DB 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh
            DB 0, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0
            DB 0, 0, 0Eh, 0Eh, 0Eh, 0, 0
            
vida1_map DB 0, 0, 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 0, 0, 4, 4, 0, 0, 0, 0, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 0, 0, 4, 4, 0, 0, 0, 0, 0, 0, 0, 0
          
vida2_map DB 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0
          DB 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0
          DB 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0
          DB 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0
          DB 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 0, 0
          DB 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0, 0, 0
          DB 0, 0, 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0, 0, 0
          
vida3_map DB 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0
          DB 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0
          DB 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
          DB 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
          DB 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
          DB 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
          DB 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0
          DB 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0
          DB 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 4, 4, 4, 4, 0, 0
          DB 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0
          DB 0, 0, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 4, 4, 0, 0, 0, 0
          
jipe_map DB 7, 7, 7, 7, 7, 7, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 7, 7, 7, 7, 7, 7, 7, 7
         DB 7, 7, 7, 7, 0Ch, 0Ch, 0Ch, 0Ch, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Ch, 7, 7, 7, 7, 7, 7
         DB 7, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Bh, 0Bh, 0Bh, 0Bh, 0Ch, 0Ch, 0Ch, 0Ch, 7, 7, 7
         DB 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 7
         DB 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 1, 1, 1, 1
         DB 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 0Ch, 7, 7, 7
         DB 7, 0Bh, 1, 1, 1, 0Bh, 7, 1, 1, 1, 0Bh, 7, 7, 7, 0Bh, 1, 1, 1, 0Bh, 7
         DB 7, 1, 1, 1, 1, 1, 7, 1, 1, 1, 1, 1, 7, 7, 1, 1, 1, 1, 1, 7
         DB 7, 1, 1, 1, 1, 1, 7, 1, 1, 1, 1, 1, 7, 7, 1, 1, 1, 1, 1, 7
         DB 7, 0Bh, 1, 1, 1, 0Bh, 7, 0Bh, 1, 1, 1, 0Bh, 7, 7, 0Bh, 1, 1, 1, 0Bh, 7
         
nave1_map DB 7, 7, 7, 7, 7, 7, 0Bh, 0Bh, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7, 7, 7
          DB 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7
          DB 7, 0Bh, 0Bh, 0Bh, 0Ch, 0Ch, 0Bh, 0Bh, 0Ch, 0Ch, 0Bh, 0Bh, 0Bh, 7
          DB 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7
          DB 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7
          DB 0Eh, 0Eh, 0Eh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Eh, 0Eh, 0Eh
          DB 0Eh, 0Eh, 0Eh, 0Eh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Eh, 0Eh, 0Eh, 0Eh
          DB 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh
          DB 7, 7, 0Ch, 0Ch, 7, 7, 7, 7, 7, 7, 0Ch, 0Ch, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          
nave2_map DB 7, 7, 7, 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7, 7, 7, 7
          DB 7, 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7, 7
          DB 7, 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Ch, 0Bh, 0Bh, 0Bh, 7, 7, 7
          DB 7, 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7, 7
          DB 7, 7, 7, 7, 0Bh, 0Bh, 7, 7, 0Bh, 0Bh, 7, 7, 7, 7
          DB 0Bh, 0Bh, 0Bh, 0Bh, 0Ch, 7, 7, 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 7
          DB 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7, 0Ch, 0Ch, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh
          DB 0Bh, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7, 0Ch, 7, 0Bh, 0Bh, 0Bh, 0Bh, 0Bh
          DB 7, 0Bh, 0Bh, 0Bh, 0Bh, 7, 7, 7, 7, 0Bh, 0Bh, 0Bh, 0Bh, 7
          DB 7, 7, 0Bh, 0Bh, 7, 7, 7, 7, 7, 7, 0Bh, 0Bh, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          
nave3_map DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 7, 7, 7, 7, 7
          DB 7, 7, 7, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 7, 7, 7, 7
          DB 7, 7, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 7, 7
          DB 7, 0Eh, 0Eh, 0Eh, 0Ch, 0Ch, 0Ch, 0Eh, 0Ch, 0Eh, 0Eh, 0Eh, 0Eh, 7
          DB 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh
          DB 7, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 7
          DB 7, 7, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 0Eh, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
          
rocha1_map DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 7, 6, 2, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 6, 6, 2, 7, 7, 7, 7, 7, 7, 7
           DB 7, 6, 6, 2, 2, 7, 7, 7, 7, 7, 7, 7
           DB 7, 6, 2, 6, 2, 7, 7, 7, 7, 7, 7, 7
           DB 7, 6, 6, 6, 6, 6, 7, 7, 7, 7, 7, 7
           DB 6, 6, 6, 6, 6, 6, 2, 7, 7, 7, 7, 7

rocha2_map DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 7, 6, 2, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 6, 6, 6, 6, 7, 2, 2, 7, 7, 7
           DB 7, 7, 6, 6, 6, 6, 2, 2, 2, 7, 7, 7
           DB 7, 7, 6, 6, 6, 6, 2, 2, 2, 7, 7, 7
           DB 7, 6, 6, 6, 6, 2, 2, 2, 2, 7, 7, 7
           DB 7, 6, 6, 2, 2, 6, 6, 6, 2, 2, 7, 7
           DB 6, 6, 2, 6, 6, 6, 2, 2, 6, 2, 7, 7
           DB 6, 2, 6, 6, 6, 2, 6, 6, 6, 2, 2, 7

rocha3_map DB 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
           DB 7, 7, 7, 7, 7, 2, 2, 2, 7, 7, 7, 7
           DB 7, 7, 7, 7, 7, 6, 2, 2, 2, 7, 7, 7
           DB 7, 7, 7, 7, 6, 6, 6, 2, 2, 7, 7, 7
           DB 7, 7, 7, 2, 6, 6, 6, 6, 2, 7, 7, 7
           DB 7, 7, 6, 6, 6, 6, 6, 2, 6, 2, 7, 7
           DB 7, 7, 6, 6, 6, 6, 6, 6, 6, 2, 7, 7
           DB 7, 6, 6, 6, 2, 6, 6, 6, 2, 7, 7, 7
           DB 6, 6, 6, 6, 6, 6, 6, 6, 2, 2, 7, 7
           DB 2, 6, 6, 6, 6, 6, 6, 2, 2, 2, 2, 7

rocha4_map DB 7, 7, 7, 7, 7, 2, 2, 7, 7, 7, 7, 7
           DB 7, 7, 7, 7, 6, 6, 2, 2, 7, 7, 7, 7
           DB 7, 7, 7, 6, 6, 2, 2, 2, 7, 7, 7, 7
           DB 7, 7, 6, 6, 6, 6, 6, 2, 7, 7, 7, 7
           DB 7, 7, 6, 6, 6, 6, 2, 2, 2, 2, 7, 7
           DB 7, 7, 6, 6, 6, 6, 2, 6, 6, 2, 2, 7
           DB 7, 7, 6, 6, 6, 2, 6, 6, 6, 2, 2, 7
           DB 7, 6, 6, 6, 6, 6, 6, 6, 6, 6, 2, 7
           DB 7, 6, 6, 6, 2, 6, 6, 6, 2, 6, 6, 2
           DB 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6

cratera1_map DB 4, 4, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 4, 4
             DB 4, 4, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 4, 6
             DB 6, 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 4, 4, 6
             DB 6, 6, 6, 4, 4, 7, 7, 7, 7, 7, 7, 4, 4, 6
             DB 6, 6, 6, 6, 4, 4, 7, 7, 7, 7, 4, 4, 6, 6
             DB 6, 6, 6, 4, 6, 6, 4, 7, 7, 4, 6, 6, 6, 6
             DB 6, 6, 6, 6, 6, 4, 4, 4, 4, 6, 6, 6, 6, 6

cratera2_map DB 4, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 4, 4, 4
             DB 6, 4, 7, 7, 7, 7, 7, 7, 7, 7, 7, 4, 6, 6
             DB 6, 6, 6, 4, 4, 7, 7, 7, 7, 7, 7, 4, 6, 6
             DB 6, 6, 6, 6, 4, 4, 7, 7, 7, 7, 4, 4, 6, 6
             DB 6, 6, 6, 6, 6, 4, 4, 7, 7, 4, 4, 6, 6, 6
             DB 6, 6, 6, 6, 6, 6, 4, 4, 4, 4, 6, 6, 6, 6
             DB 6, 6, 6, 6, 6, 6, 6, 6, 4, 6, 6, 6, 6, 6

cratera3_map DB 4, 4, 4, 7, 7, 7, 7, 7, 7, 7, 7, 4, 4, 4
             DB 6, 6, 6, 4, 7, 7, 7, 7, 7, 7, 7, 4, 6, 6
             DB 6, 6, 6, 4, 7, 7, 7, 7, 7, 7, 4, 4, 6, 6
             DB 6, 6, 6, 6, 4, 7, 7, 7, 7, 4, 6, 6, 6, 6
             DB 6, 6, 6, 4, 4, 7, 7, 7, 7, 4, 4, 6, 6, 6
             DB 6, 6, 6, 6, 4, 4, 7, 7, 4, 4, 6, 6, 6, 6
             DB 6, 6, 6, 4, 6, 4, 4, 4, 4, 6, 6, 6, 6, 6
           
tabNaves    DW OFFSET nave1_map, OFFSET nave2_map, OFFSET nave3_map
tabCrat     DW OFFSET cratera1_map, OFFSET cratera2_map, OFFSET cratera3_map
tabRocha    DW OFFSET rocha1_map, OFFSET rocha2_map, OFFSET rocha3_map, OFFSET rocha4_map

; ---------------- Animacao do menu ----------------
MENU_Y       EQU 100        ; linha (Y) dos elementos animados, entre titulo e menu
MENU_VEL     EQU 1          ; px por quadro da animacao
MENU_N       EQU 4          ; quantidade de elementos animados (jipe + 3 naves)
MENU_REINI   EQU -20        ; X onde reaparecem, fora da tela pela esquerda

menuX        DW 10, 60, 100, 140                                          ; X de cada elemento
menuW        DW 20, 14, 14, 14                                            ; largura de cada elemento
menuH        DW 10, 14, 14, 14                                            ; altura de cada elemento
menuMap      DW OFFSET jipe_map, OFFSET nave1_map, OFFSET nave2_map, OFFSET nave3_map ; sprite de cada um
spriteApagar DB 0           ; 1 = a rotina de sprite apaga em vez de desenhar

selecao DB 0                ; opcao do menu: 0 = JOGAR, 1 = SAIR
animX   DW 10               ; (nao usada mais; pode apagar)

; ---------------- Fundo (montanhas) ----------------
BG_W         EQU 256        ; largura dos mapas de montanha (px; precisa ser 256)
BG_H         EQU 64         ; altura dos mapas de montanha (px)
BG_Y         EQU SOLO - BG_H ; linha onde a faixa de montanhas comeca (106)
AZUL_DIV     EQU 2          ; o fundo azul anda 1 px a cada AZUL_DIV quadros (parallax)

scrollAzul   DW 0           ; coluna do mapa azul exibida na borda esquerda
scrollVerde  DW 0           ; coluna do mapa verde exibida na borda esquerda
azulCnt      DB 0           ; contador de quadros para o azul andar mais devagar
fundoAtivo   DB 0           ; 1 = apagar sprites repondo a cor do fundo (nao preto)
bgLinha      DW 0           ; linha atual do desenho completo do fundo
bgOff        DW 0           ; offset da linha atual nos mapas

tabPronta    DB 0           ; 1 = tabelas chV/chA ja calculadas
tabCol       DW 0           ; coluna em processamento no calculo das tabelas
tabBase      DW 0           ; offset da tabela que esta sendo preenchida
rfX          DW 0           ; coluna da tela em repintura
rfIdx        DB 0           ; coluna do mapa (byte) correspondente a rfX
rfTab        DW 0           ; tabela da camada que andou (chV ou chA)
chV          DB 512 DUP(0)  ; verde: [0..255] = 1a linha que muda, [256..511] = ultima
chA          DB 512 DUP(0)  ; azul: igual ao verde

INCLUDE azul.inc
INCLUDE verde.inc

.CODE

; ============================================================
; Programa principal
; ============================================================

MAIN PROC NEAR

    MOV AX, @data
    MOV DS, AX

MENU_PRINCIPAL:

    ; Ativa Modo Grafico VGA 320x200 (Modo 13h)
    MOV AX, 0013h
    INT 10h

    ; Desenha o titulo FIXO uma unica vez
    CALL DESENHAR_TITULO
    CALL DESENHAR_OPCOES
    
    ; posicoes iniciais dos elementos animados
    MOV menuX, 10
    MOV menuX + 2, 60
    MOV menuX + 4, 100
    MOV menuX + 6, 140

CICLO_MENU:

    CALL ANIMAR_ELEMENTOS

    ; Verifica se existe tecla disponivel sem bloquear a animacao
    MOV AH, 01h
    INT 16h
    JZ CICLO_MENU       ; Se nao houver tecla, continua a animacao

    ; Le a tecla do buffer (AH = Scan Code, AL = ASCII)
    XOR AH, AH
    INT 16h

    ; Seta para cima (Scan code 48h)
    CMP AH, 48h
    JE TECLA_CIMA

    ; Seta para baixo (Scan code 50h)
    CMP AH, 50h
    JE TECLA_BAIXO

    ; ENTER (ASCII 13)
    CMP AL, 13
    JE TECLA_ENTER

    ; ESC (ASCII 27)
    CMP AL, 27
    JE IR_ENCERRAR

    JMP CICLO_MENU

IR_ENCERRAR:
    JMP ENCERRAR

TECLA_CIMA:
    MOV selecao, 0
    CALL DESENHAR_OPCOES
    JMP ESPERA_LIBERAR_TECLA

TECLA_BAIXO:
    MOV selecao, 1
    CALL DESENHAR_OPCOES
    JMP ESPERA_LIBERAR_TECLA

ESPERA_LIBERAR_TECLA:
    ; Pequena pausa para evitar leitura repetida da mesma tecla em ms
    MOV CX, 2000
PAUSA_TECLA:
    LOOP PAUSA_TECLA
    JMP CICLO_MENU

TECLA_ENTER:
    CMP selecao, 0
    JE ABRIR_JOGO
    JMP ENCERRAR

; ============================================================
; Tela provisoria do jogo
; ============================================================

ABRIR_JOGO:

    MOV AX, 0013h
    INT 10h
    
    MOV scrollAzul, 0
    MOV scrollVerde, 0
    MOV azulCnt, 0
    MOV fundoAtivo, 1
    CMP tabPronta, 0
    JNE TAB_OK
    CALL CALC_TABELAS          ; so na primeira partida
    MOV tabPronta, 1
TAB_OK:
    CALL DESENHAR_FUNDO

    ; Desenha 3 coracoes de vida
    MOV CX, 0
    MOV DX, 0
    MOV BX, 18
    MOV SI, 11
    MOV DI, OFFSET vida3_map
    CALL DESENHAR_SPRITE

    ; Desenha relogio
    MOV CX, 250
    MOV DX, 0
    MOV BX, 7
    MOV SI, 8
    MOV DI, OFFSET relogio_map
    CALL DESENHAR_SPRITE
    
    ; Desenha o piso amarelo (largura total da tela)
    MOV CX, 0
    MOV DX, SOLO
    MOV BX, 320
    MOV SI, PISO_ALT
    MOV AL, COR_PISO
    CALL PREENCHER_RETANGULO
    
    MOV crateraAtiva, 0
    MOV crateraAtiva + 2, 0
    MOV crateraAtiva + 4, 0
    MOV rochaAtiva, 0
    MOV rochaAtiva + 2, 0
    MOV rochaAtiva + 4, 0
    MOV rochaAtiva + 6, 0
    MOV gapCrat, 60            ; primeira cratera aparece logo

    ; Estado inicial
    MOV jipeX, JIPE_X_INI
    MOV jipeY, CHAO
    MOV estadoPulo, 0
    MOV deslocTopo, 0
    CALL DESENHAR_JIPE
    
    MOV tempoRestante, TEMPO_INICIAL
    MOV AH, 00h                ; le o contador de ticks da BIOS
    INT 1Ah
    MOV ultimoTick, DX
    MOV semente, DX            ; semente aleatoria vinda do relogio
    MOV naveAtiva, 0           ; nenhuma nave ativa
    MOV naveAtiva + 2, 0
    MOV naveAtiva + 4, 0
    MOV naveEspera, 0
    MOV naveEspera + 2, 0
    MOV naveEspera + 4, 0
    MOV bombaAtiva, 0
    MOV bombaAtiva + 2, 0
    MOV bombaAtiva + 4, 0
    MOV vidas, 3
    MOV pontos, 0
    CALL DESENHAR_PONTOS
    CALL DESENHAR_TEMPO
    
    MOV pedidoTiro, 0
    MOV tiroSupAtivo, 0
    MOV tiroFrAtivo, 0

LOOP_JOGO:
    CALL ESPERA_VSYNC
    CALL ATUALIZAR_FUNDO

    ; Guarda posicao anterior
    MOV AX, jipeX
    MOV oldX, AX
    MOV AX, jipeY
    MOV oldY, AX

; ---------- Leitura das teclas (esvazia o buffer) ----------
LER_TECLAS:
    MOV AH, 01h
    INT 16h
    JZ FIM_TECLAS

    XOR AH, AH
    INT 16h

    CMP AL, 27                 ; ESC volta ao menu
    JNE NAO_ESC
    JMP MENU_PRINCIPAL
    
NAO_ESC:
    CMP AL, 20h                ; barra de espaco
    JNE NAO_ESPACO
    MOV pedidoTiro, 1
    JMP LER_TECLAS
    
NAO_ESPACO:
    CMP AH, 4Bh                ; seta esquerda
    JE TECLA_ESQ
    CMP AH, 4Dh                ; seta direita
    JE TECLA_DIR
    CMP AH, 48h                ; seta cima
    JE TECLA_PULO
    JMP LER_TECLAS

TECLA_ESQ:
    MOV AX, jipeX
    SUB AX, VELOCIDADE
    JNC ESQ_OK
    XOR AX, AX                 ; trava em 0
ESQ_OK:
    MOV jipeX, AX
    JMP LER_TECLAS

TECLA_DIR:
    MOV AX, jipeX
    ADD AX, VELOCIDADE
    CMP AX, LIMITE_X
    JBE DIR_OK
    MOV AX, LIMITE_X           ; trava na metade esquerda
DIR_OK:
    MOV jipeX, AX
    JMP LER_TECLAS

TECLA_PULO:
    CMP estadoPulo, 0          ; so pula se estiver no chao
    JNE LER_TECLAS
    MOV estadoPulo, 1
    JMP LER_TECLAS

; ---------- Atualiza o pulo (1 passo por quadro) ----------
FIM_TECLAS:
    CMP estadoPulo, 1
    JE PULO_SUBINDO
    CMP estadoPulo, 2
    JE PULO_TOPO
    CMP estadoPulo, 3
    JE PULO_DESCENDO
    JMP REDESENHAR

PULO_SUBINDO:
    SUB jipeY, VEL_PULO
    CMP jipeY, CHAO - ALTURA_PULO
    JA REDESENHAR              ; ainda nao chegou ao topo
    MOV jipeY, CHAO - ALTURA_PULO
    MOV estadoPulo, 2
    MOV deslocTopo, 0
    JMP REDESENHAR

PULO_TOPO:
    ADD deslocTopo, VEL_CHAO   ; o cenario andou VEL_CHAO px neste quadro
    CMP deslocTopo, DESLOC_TOPO
    JB REDESENHAR              ; ainda nao andou 5 px: continua no topo
    MOV estadoPulo, 3          ; completou 5 px: desce no proximo quadro
    JMP REDESENHAR

PULO_DESCENDO:
    ADD jipeY, VEL_PULO
    CMP jipeY, CHAO
    JB REDESENHAR
    MOV jipeY, CHAO            ; pousou
    MOV estadoPulo, 0

; ---------- Redesenha so se mudou ----------
REDESENHAR:
    MOV AX, jipeX
    CMP AX, oldX
    JNE PRECISA_REDESENHAR
    MOV AX, jipeY
    CMP AX, oldY
    JE  FIM_QUADRO

PRECISA_REDESENHAR:
    MOV CX, oldX               ; apaga na posicao antiga
    MOV DX, oldY
    MOV BX, 20
    MOV SI, 10
    CALL APAGAR_RETANGULO
    CALL DESENHAR_JIPE         ; desenha na nova

FIM_QUADRO:
    CALL ATUALIZAR_TIROS
    CALL ATUALIZAR_NAVES
    CALL ATUALIZAR_BOMBAS
    CALL ATUALIZAR_TEMPO
    CALL VERIFICAR_CRATERAS
    CALL VERIFICAR_ROCHAS
    CALL ATUALIZAR_CRATERAS
    CALL ATUALIZAR_ROCHAS
    CALL DESENHAR_JIPE         ; repinta o jipe por cima das rochas
    CMP vidas, 0
    JNE TEM_VIDA
    JMP GAME_OVER
TEM_VIDA:
    CMP tempoRestante, 0
    JNE CONTINUA_JOGO
    JMP GAME_OVER
CONTINUA_JOGO:
    JMP LOOP_JOGO
    
GAME_OVER:
    MOV fundoAtivo, 0
    
    ; limpa a area central (x=56..263, y=56..155)
    MOV CX, 56
    MOV DX, 56
    MOV BX, 208
    MOV SI, 100
    XOR AL, AL
    CALL PREENCHER_RETANGULO

    MOV BL, 0Ch                ; vermelho

    MOV DL, GO_COL_G
    MOV DH, GO_LIN_G
    MOV SI, OFFSET goG1
    CALL IMPRIMIR_TEXTO_COR
    MOV DH, GO_LIN_G + 1
    MOV SI, OFFSET goG2
    CALL IMPRIMIR_TEXTO_COR
    MOV DH, GO_LIN_G + 2
    MOV SI, OFFSET goG3
    CALL IMPRIMIR_TEXTO_COR
    MOV DH, GO_LIN_G + 3
    MOV SI, OFFSET goG4
    CALL IMPRIMIR_TEXTO_COR

    MOV DL, GO_COL_O
    MOV DH, GO_LIN_O
    MOV SI, OFFSET goO1
    CALL IMPRIMIR_TEXTO_COR
    MOV DH, GO_LIN_O + 1
    MOV SI, OFFSET goO2
    CALL IMPRIMIR_TEXTO_COR
    MOV DH, GO_LIN_O + 2
    MOV SI, OFFSET goO3
    CALL IMPRIMIR_TEXTO_COR
    MOV DH, GO_LIN_O + 3
    MOV SI, OFFSET goO4
    CALL IMPRIMIR_TEXTO_COR

    CALL DESENHAR_SCORE_FINAL

    ; descarta teclas apertadas durante o jogo
GO_LIMPA_TECLADO:
    MOV AH, 01h
    INT 16h
    JZ GO_ESPERA
    XOR AH, AH
    INT 16h
    JMP GO_LIMPA_TECLADO

GO_ESPERA:
    XOR AH, AH                 ; espera uma tecla
    INT 16h
    JMP MENU_PRINCIPAL

; ============================================================
; Encerramento
; ============================================================

ENCERRAR:

    ; Retorna ao modo texto padrao ao sair
    MOV AX, 0003h
    INT 10h

    MOV DX, OFFSET msgSair
    MOV AH, 09h
    INT 21h

    MOV AX, 4C00h
    INT 21h

MAIN ENDP


; ============================================================
; Rotina: PLOT_PIXEL
; Entrada: CX = X (0..319), DX = Y (0..199), AL = Cor
; Escreve diretamente no segmento A000h
; ============================================================

PLOT_PIXEL PROC NEAR
    PUSH AX
    PUSH BX
    PUSH DI
    PUSH ES
    OR AL, AL
    JNZ PP_OK
    CMP fundoAtivo, 0
    JE PP_OK
    CMP DX, BG_Y
    JB PP_OK
    CMP DX, SOLO
    JAE PP_OK
    CALL COR_FUNDO             ; preto dentro da faixa = cor do fundo
PP_OK:
    MOV BX, 0A000h
    MOV ES, BX
    MOV BX, DX
    MOV DI, DX
    SHL BX, 8
    SHL DI, 6
    ADD DI, BX
    ADD DI, CX
    MOV ES:[DI], AL
    POP ES
    POP DI
    POP BX
    POP AX
    RET
PLOT_PIXEL ENDP

; ============================================================
; Rotina: POSICIONAR_CURSOR
; Entrada: DH = linha, DL = coluna
; ============================================================

POSICIONAR_CURSOR PROC NEAR

    PUSH AX
    PUSH BX

    MOV AH, 02h
    MOV BH, 0
    INT 10h

    POP BX
    POP AX

    RET

POSICIONAR_CURSOR ENDP


; ============================================================
; Rotina: DESENHAR_CARACTERE_COR
; Entrada: DH = linha, DL = coluna, AL = caractere, BL = cor
; ============================================================

DESENHAR_CARACTERE_COR PROC NEAR

    PUSH AX
    PUSH BX
    PUSH CX

    CALL POSICIONAR_CURSOR

    MOV AH, 09h
    MOV BH, 0
    MOV CX, 1
    INT 10h

    POP CX
    POP BX
    POP AX

    RET

DESENHAR_CARACTERE_COR ENDP


; ============================================================
; Rotina: DESENHAR_LINHA_HORIZ_COR
; Entrada: DH = linha, DL = coluna, AL = caractere, BL = cor, CX = qtd
; ============================================================

DESENHAR_LINHA_HORIZ_COR PROC NEAR

    PUSH AX
    PUSH BX
    PUSH CX         ; Salva o CX (quantidade) na pilha

    CALL POSICIONAR_CURSOR

    POP CX          ; Recupera o CX com a quantidade correta para a INT 10h
    PUSH CX         ; Guarda novamente para restaurar no final

    MOV AH, 09h
    MOV BH, 0
    INT 10h

    POP CX          ; Limpa a pilha
    POP BX
    POP AX

    RET

DESENHAR_LINHA_HORIZ_COR ENDP  


; ============================================================
; Rotina: IMPRIMIR_TEXTO_COR
; Entrada: DH = linha, DL = coluna, SI = string ($), BL = cor
; ============================================================

IMPRIMIR_TEXTO_COR PROC NEAR

    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

PROXIMO_CHAR:
    MOV AL, [SI]
    CMP AL, '$'
    JE FIM_TEXTO

    CALL DESENHAR_CARACTERE_COR
    INC DL              ; Avanca coluna
    INC SI              ; Proximo caractere
    JMP PROXIMO_CHAR

FIM_TEXTO:
    POP SI
    POP DX
    POP BX
    POP AX

    RET

IMPRIMIR_TEXTO_COR ENDP


; ============================================================
; Rotina: DESENHAR_TITULO
; Funcao: Desenha as 11 linhas do titulo alinhadas
; ============================================================

DESENHAR_TITULO PROC NEAR

    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

    MOV BL, 0Ah         ; Verde claro

    ; Linha 1
    MOV DH, 0
    MOV DL, 6
    MOV SI, OFFSET titulo1
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 2
    MOV DH, 1
    MOV DL, 5
    MOV SI, OFFSET titulo2
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 3
    MOV DH, 2
    MOV DL, 5
    MOV SI, OFFSET titulo3
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 4
    MOV DH, 3
    MOV DL, 5
    MOV SI, OFFSET titulo4
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 5
    MOV DH, 4
    MOV DL, 5
    MOV SI, OFFSET titulo5
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 6
    MOV DH, 5
    MOV DL, 5
    MOV SI, OFFSET titulo6
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 7
    MOV DH, 6
    MOV DL, 5
    MOV SI, OFFSET titulo7
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 8
    MOV DH, 7
    MOV DL, 5
    MOV SI, OFFSET titulo8
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 9
    MOV DH, 8
    MOV DL, 5
    MOV SI, OFFSET titulo9
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 10
    MOV DH, 9
    MOV DL, 5
    MOV SI, OFFSET titulo10
    CALL IMPRIMIR_TEXTO_COR

    ; Linha 11
    MOV DH, 10
    MOV DL, 5
    MOV SI, OFFSET titulo11
    CALL IMPRIMIR_TEXTO_COR

    POP SI
    POP DX
    POP BX
    POP AX

    RET

DESENHAR_TITULO ENDP


; ============================================================
; Rotina: DESENHAR_OPCOES
; Funcao: Desenha/Atualiza as caixas JOGAR e SAIR
; ============================================================

DESENHAR_OPCOES PROC NEAR

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    ; ---------------- CAIXA JOGAR ----------------
    MOV BL, 0Fh              ; Branco por padrao
    CMP selecao, 0
    JNE JOGAR_COR_OK
    MOV BL, 0Ch              ; Vermelho claro se selecionado

JOGAR_COR_OK:

    MOV DH, 15
    MOV DL, 14
    MOV AL, 218
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 15
    MOV DL, 15
    MOV AL, 196
    MOV CX, 10
    CALL DESENHAR_LINHA_HORIZ_COR

    MOV DH, 15
    MOV DL, 25
    MOV AL, 191
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 16
    MOV DL, 14
    MOV AL, 179
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 16
    MOV DL, 17
    MOV SI, OFFSET jogarTxt
    CALL IMPRIMIR_TEXTO_COR

    MOV DH, 16
    MOV DL, 25
    MOV AL, 179
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 17
    MOV DL, 14
    MOV AL, 192
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 17
    MOV DL, 15
    MOV AL, 196
    MOV CX, 10
    CALL DESENHAR_LINHA_HORIZ_COR

    MOV DH, 17
    MOV DL, 25
    MOV AL, 217
    CALL DESENHAR_CARACTERE_COR


    ; ---------------- CAIXA SAIR ----------------
    MOV BL, 0Fh              ; Branco por padrao
    CMP selecao, 1
    JNE SAIR_COR_OK
    MOV BL, 0Ch              ; Vermelho claro se selecionado

SAIR_COR_OK:

    MOV DH, 18
    MOV DL, 14
    MOV AL, 218
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 18
    MOV DL, 15
    MOV AL, 196
    MOV CX, 10
    CALL DESENHAR_LINHA_HORIZ_COR

    MOV DH, 18
    MOV DL, 25
    MOV AL, 191
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 19
    MOV DL, 14
    MOV AL, 179
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 19
    MOV DL, 17
    MOV SI, OFFSET sairTxt
    CALL IMPRIMIR_TEXTO_COR

    MOV DH, 19
    MOV DL, 25
    MOV AL, 179
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 20
    MOV DL, 14
    MOV AL, 192
    CALL DESENHAR_CARACTERE_COR

    MOV DH, 20
    MOV DL, 15
    MOV AL, 196
    MOV CX, 10
    CALL DESENHAR_LINHA_HORIZ_COR

    MOV DH, 20
    MOV DL, 25
    MOV AL, 217
    CALL DESENHAR_CARACTERE_COR

    POP DX
    POP CX
    POP BX
    POP AX

    RET

DESENHAR_OPCOES ENDP

; ============================================================
; Rotina: ANIMAR_ELEMENTOS
; Funcao: anima o jipe e as 3 naves do menu, da esquerda para a
;         direita; ao sair pela direita, reaparecem pela esquerda
; Entrada: menuX/menuW/menuH/menuMap (tabelas), MENU_Y, MENU_VEL
; Saida: menuX atualizado e elementos redesenhados na tela
; ============================================================
ANIMAR_ELEMENTOS PROC NEAR
    PUSH BX

    CALL ESPERA_VSYNC          ; ritmo da animacao

    XOR BX, BX                 ; indice em bytes (0, 2, 4, 6)
AE_LOOP:
    MOV spriteApagar, 1        ; apaga na posicao atual
    CALL DESENHAR_ELEM_MENU

    ADD menuX[BX], MENU_VEL
    CMP menuX[BX], 320
    JL AE_DESENHA              ; ainda na tela
    MOV menuX[BX], MENU_REINI  ; saiu pela direita: volta pela esquerda

AE_DESENHA:
    MOV spriteApagar, 0        ; desenha na nova posicao
    CALL DESENHAR_ELEM_MENU

    ADD BX, 2
    CMP BX, MENU_N * 2
    JB AE_LOOP

    POP BX
    RET
ANIMAR_ELEMENTOS ENDP

; ============================================================
; Rotina: DESENHAR_ELEM_MENU
; Funcao: desenha (ou apaga) um elemento da tabela do menu
; Entrada: BX = indice em bytes (0, 2, 4, 6); spriteApagar
; Saida: nenhuma (BX preservado)
; ============================================================
DESENHAR_ELEM_MENU PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CX, menuX[BX]
    MOV DX, MENU_Y
    MOV SI, menuH[BX]
    MOV DI, menuMap[BX]
    MOV BX, menuW[BX]
    CALL DESENHAR_SPRITE_CLIP

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_ELEM_MENU ENDP

; ============================================================
; Rotina: DESENHAR_SPRITE_CLIP
; Funcao: desenha um sprite (cor 7 = transparente) recortando as
;         bordas esquerda e direita da tela. Com spriteApagar = 1,
;         pinta de preto os pixels que o sprite ocuparia.
; Entrada: CX = X (pode ser negativo), DX = Y, BX = largura,
;          SI = altura, DI = offset do mapa, spriteApagar
; Saida: nenhuma
; ============================================================
DESENHAR_SPRITE_CLIP PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

DSC_LINHA:
    PUSH CX
    PUSH BX
DSC_COL:
    MOV AL, [DI]
    CMP AL, 7                  ; transparente
    JE DSC_PULA
    CMP CX, 320                ; fora da tela (negativo ou >= 320)
    JAE DSC_PULA
    CMP spriteApagar, 0
    JE DSC_PLOT
    XOR AL, AL                 ; apagando: preto
DSC_PLOT:
    CALL PLOT_PIXEL
DSC_PULA:
    INC CX
    INC DI
    DEC BX
    JNZ DSC_COL
    POP BX
    POP CX
    INC DX
    DEC SI
    JNZ DSC_LINHA

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_SPRITE_CLIP ENDP

; ============================================================
; Rotina: DESENHAR_SPRITE
; Entrada: CX = X, DX = Y, BX = Largura, SI = Altura, DI = Offset do Mapa
; ============================================================
DESENHAR_SPRITE PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

DESENHAR_LINHA_SPRITE:
    PUSH CX
    PUSH BX             ; Salva a largura inicial da linha

COLUNA_SPRITE:
    MOV AL, [DI]        ; L? a cor atual do pixel no mapa
    CMP AL, 7           ; Se for 7 (cinza de fundo), n?o desenha (transparente)
    JE PULAR_PIXEL_TRANSPARENTE
    CALL PLOT_PIXEL     ; Desenha o pixel na tela

PULAR_PIXEL_TRANSPARENTE:
    INC CX              ; Avan?a o pixel na tela (X)
    INC DI              ; Avan?a para o pr?ximo byte no mapa de dados
    DEC BX              ; Decrementa o contador de largura
    JNZ COLUNA_SPRITE

    POP BX              ; Recupera a largura original
    POP CX              ; Recupera o X inicial
    INC DX              ; Vai para a pr?xima linha na tela (Y)
    
    ; O DI j? avan?ou a largura exata da linha anterior, ent?o n?o precisa recalcular
    DEC SI              ; Decrementa o contador de altura
    JNZ DESENHAR_LINHA_SPRITE

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_SPRITE ENDP

; ============================================================
; Rotina: DESENHAR_JIPE
; Desenha o jipe em (jipeX, jipeY)
; ============================================================
DESENHAR_JIPE PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CX, jipeX
    MOV DX, jipeY
    MOV BX, 20
    MOV SI, 10
    MOV DI, OFFSET jipe_map
    CALL DESENHAR_SPRITE

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET
DESENHAR_JIPE ENDP

; ============================================================
; Rotina: APAGAR_JIPE
; Pinta de preto o retangulo 20x10 do jipe
; ============================================================
APAGAR_JIPE PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV CX, jipeX
    MOV DX, jipeY
    MOV BX, 20
    MOV SI, 10
    CALL APAGAR_RETANGULO

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
APAGAR_JIPE ENDP

; ============================================================
; Rotina: APAGAR_RETANGULO
; Entrada: CX = X, DX = Y, BX = Largura, SI = Altura
; Pinta de preto (cor 0)
; ============================================================
APAGAR_RETANGULO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    XOR AL, AL              ; cor preta

APAGAR_LINHA:
    PUSH CX
    PUSH BX

APAGAR_COLUNA:
    CALL PLOT_PIXEL
    INC CX
    DEC BX
    JNZ APAGAR_COLUNA

    POP BX
    POP CX
    INC DX
    DEC SI
    JNZ APAGAR_LINHA

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
APAGAR_RETANGULO ENDP

; ============================================================
; Rotina: ESPERA_VSYNC
; Aguarda o retrace vertical da VGA (porta 3DAh, bit 3)
; ============================================================
ESPERA_VSYNC PROC NEAR
    PUSH AX
    PUSH DX

    MOV DX, 3DAh
VS_FIM:
    IN AL, DX
    TEST AL, 08h
    JNZ VS_FIM              ; espera sair do retrace atual
VS_INICIO:
    IN AL, DX
    TEST AL, 08h
    JZ VS_INICIO            ; espera comecar o proximo

    POP DX
    POP AX
    RET
ESPERA_VSYNC ENDP

; ============================================================
; Rotina: LER_PIXEL
; Entrada: CX = X, DX = Y     Saida: AL = cor do pixel
; ============================================================
LER_PIXEL PROC NEAR
    PUSH BX
    PUSH DI
    PUSH ES
    MOV AX, 0A000h
    MOV ES, AX
    MOV BX, DX
    MOV DI, DX
    SHL BX, 8
    SHL DI, 6
    ADD DI, BX
    ADD DI, CX
    MOV AL, ES:[DI]
    POP ES
    POP DI
    POP BX
    RET
LER_PIXEL ENDP

; ============================================================
; Rotina: EH_ROCHA   (CX = X, DX = Y)  ->  AL = 1 se for rocha (cor 6 ou 2)
; ============================================================
EH_ROCHA PROC NEAR
    CALL LER_PIXEL
    CMP AL, 6
    JE ER_SIM
    CMP AL, 2
    JE ER_SIM
    XOR AL, AL
    RET
ER_SIM:
    MOV AL, 1
    RET
EH_ROCHA ENDP

; ============================================================
; Rotina: EH_NAVE   (CX = X, DX = Y)  ->  AL = 1 se for nave (cor 0Bh, 0Ch ou 0Eh)
; ============================================================
EH_NAVE PROC NEAR
    CALL LER_PIXEL
    CMP AL, 0Bh
    JE EN_SIM
    CMP AL, 0Ch
    JE EN_SIM
    CMP AL, 0Eh
    JE EN_SIM
    XOR AL, AL
    RET
EN_SIM:
    MOV AL, 1
    RET
EH_NAVE ENDP

; ============================================================
; Rotina: PREENCHER_RETANGULO
; Entrada: CX = X, DX = Y, BX = Largura, SI = Altura, AL = Cor
; ============================================================
PREENCHER_RETANGULO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP
    PUSH ES

    MOV BP, BX                 ; BP = largura
    MOV BL, AL                 ; BL = cor
    OR BL, BL
    JNZ PRE_RAPIDO
    CMP fundoAtivo, 0
    JE PRE_RAPIDO
    MOV AX, DX
    ADD AX, SI
    CMP AX, BG_Y
    JBE PRE_RAPIDO             ; termina acima da faixa
    CMP DX, SOLO
    JAE PRE_RAPIDO             ; comeca abaixo da faixa
    JMP PRE_LENTO

PRE_RAPIDO:
    MOV AX, 0A000h
    MOV ES, AX
    MOV DI, DX
    SHL DI, 6
    MOV AX, DX
    SHL AX, 8
    ADD DI, AX
    ADD DI, CX                 ; DI = Y*320 + X
    MOV AL, BL
    CLD
PRE_L:
    MOV CX, BP
    REP STOSB
    SUB DI, BP
    ADD DI, 320
    DEC SI
    JNZ PRE_L
    JMP PRE_SAIR

PRE_LENTO:                     ; "apagar" sobre as montanhas
    MOV BX, SI                 ; BX = altura
PL_LIN:
    PUSH CX
    MOV DI, BP
PL_COL:
    XOR AL, AL
    CALL PLOT_PIXEL
    INC CX
    DEC DI
    JNZ PL_COL
    POP CX
    INC DX
    DEC BX
    JNZ PL_LIN

PRE_SAIR:
    POP ES
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PREENCHER_RETANGULO ENDP

; ============================================================
; Rotina: ATUALIZAR_TIROS
; Cria os tiros (se espaco foi apertado) e move os ativos
; ============================================================
ATUALIZAR_TIROS PROC NEAR
    PUSH AX

    CMP pedidoTiro, 0
    JE AT_MOVER
    MOV pedidoTiro, 0

    ; ---- canhao superior (sai do meio do jipe, por cima) ----
    CMP tiroSupAtivo, 0
    JNE AT_NOVO_FRENTE
    MOV AX, jipeX
    ADD AX, 9
    MOV tiroSupX, AX
    MOV AX, jipeY
    SUB AX, TIRO_SUP_ALT
    MOV tiroSupY, AX
    MOV tiroSupAtivo, 1

    ; ---- canhao frontal (sai da frente do jipe) ----
AT_NOVO_FRENTE:
    CMP tiroFrAtivo, 0
    JNE AT_MOVER
    MOV AX, jipeX
    ADD AX, 20
    MOV tiroFrX, AX
    MOV AX, jipeY
    ADD AX, 3
    MOV tiroFrY, AX
    MOV tiroFrDist, 0
    MOV tiroFrAtivo, 1

AT_MOVER:
    CMP tiroSupAtivo, 0
    JE AT_FRENTE
    CALL MOVER_TIRO_SUP
AT_FRENTE:
    CMP tiroFrAtivo, 0
    JE AT_FIM
    CALL MOVER_TIRO_FRENTE
AT_FIM:
    POP AX
    RET
ATUALIZAR_TIROS ENDP

; ============================================================
; Rotina: MOVER_TIRO_SUP
; Sobe ate acertar uma nave ou chegar na linha LIMITE_SUP
; ============================================================
MOVER_TIRO_SUP PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; apaga na posicao atual
    MOV CX, tiroSupX
    MOV DX, tiroSupY
    MOV BX, 2
    MOV SI, TIRO_SUP_ALT
    XOR AL, AL
    CALL PREENCHER_RETANGULO

    MOV BX, VEL_TIRO_SUP        ; passos restantes neste quadro
MTS_PASSO:
    CMP tiroSupY, LIMITE_SUP
    JBE MTS_DESATIVA            ; chegou na linha 15

    MOV CX, tiroSupX            ; olha a linha logo acima (2 pixels)
    MOV DX, tiroSupY
    DEC DX
    CALL EH_NAVE
    CMP AL, 1
    JE MTS_ACERTOU
    INC CX
    CALL EH_NAVE
    CMP AL, 1
    JE MTS_ACERTOU

    DEC tiroSupY
    DEC BX
    JNZ MTS_PASSO

    ; ainda esta voando: desenha na nova posicao
    MOV CX, tiroSupX
    MOV DX, tiroSupY
    MOV BX, 2
    MOV SI, TIRO_SUP_ALT
    MOV AL, COR_TIRO_SUP
    CALL PREENCHER_RETANGULO
    JMP MTS_FIM

MTS_ACERTOU:
    CALL DESTRUIR_NAVE_EM      ; apaga a nave que contem o pixel (CX, DX)
MTS_DESATIVA:
    MOV tiroSupAtivo, 0
MTS_FIM:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
MOVER_TIRO_SUP ENDP

; ============================================================
; Rotina: MOVER_TIRO_FRENTE
; Anda para a direita ate 50 px ou ate bater em uma rocha
; ============================================================
MOVER_TIRO_FRENTE PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; apaga na posicao atual (4x2)
    MOV CX, tiroFrX
    MOV DX, tiroFrY
    MOV BX, 4
    MOV SI, 2
    XOR AL, AL
    CALL PREENCHER_RETANGULO

    MOV BX, VEL_TIRO_FRENTE
MTF_PASSO:
    CMP tiroFrDist, ALCANCE_FRENTE
    JAE MTF_DESATIVA            ; percorreu 50 px

    MOV CX, tiroFrX             ; coluna logo a frente (2 pixels)
    ADD CX, 4
    MOV DX, tiroFrY
    CALL ACERTAR_ROCHA
    CMP AL, 1
    JE MTF_ACERTOU
    INC DX
    CALL ACERTAR_ROCHA
    CMP AL, 1
    JE MTF_ACERTOU

    INC tiroFrX
    INC tiroFrDist
    DEC BX
    JNZ MTF_PASSO

    ; ainda esta voando: desenha
    MOV CX, tiroFrX
    MOV DX, tiroFrY
    MOV BX, 4
    MOV SI, 2
    MOV AL, COR_TIRO_FRENTE
    CALL PREENCHER_RETANGULO
    JMP MTF_FIM

MTF_ACERTOU:
    ; AQUI entra a destruicao da rocha atingida
MTF_DESATIVA:
    MOV tiroFrAtivo, 0
MTF_FIM:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
MOVER_TIRO_FRENTE ENDP

; ============================================================
; Rotina: ATUALIZAR_TEMPO
; A cada 18 ticks da BIOS (~1 s) diminui tempoRestante
; ============================================================
ATUALIZAR_TEMPO PROC NEAR
    PUSH AX
    PUSH CX
    PUSH DX

    MOV AH, 00h
    INT 1Ah                    ; CX:DX = ticks
    MOV AX, DX
    SUB AX, ultimoTick
    CMP AX, 18
    JB ATE_FIM                 ; ainda nao passou 1 segundo

    ADD ultimoTick, 18
    CMP tempoRestante, 0
    JE ATE_FIM
    DEC tempoRestante
    CALL DESENHAR_TEMPO

ATE_FIM:
    POP DX
    POP CX
    POP AX
    RET
ATUALIZAR_TEMPO ENDP

; ============================================================
; Rotina: DESENHAR_TEMPO
; Escreve tempoRestante (2 digitos, vermelho) ao lado do relogio
; ============================================================
DESENHAR_TEMPO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; apaga os 2 digitos anteriores (16x8 px a partir de x=264)
    MOV CX, COL_TEMPO * 8
    XOR DX, DX
    MOV BX, 16
    MOV SI, 8
    XOR AL, AL
    CALL PREENCHER_RETANGULO

    MOV AX, tempoRestante
    MOV CL, 10
    DIV CL                     ; AL = dezenas, AH = unidades
    MOV CH, AH                 ; guarda as unidades

    ADD AL, '0'
    MOV BL, 0Ch                ; vermelho
    MOV DH, 0
    MOV DL, COL_TEMPO
    CALL DESENHAR_CARACTERE_COR

    MOV AL, CH
    ADD AL, '0'
    MOV DL, COL_TEMPO + 1
    CALL DESENHAR_CARACTERE_COR

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_TEMPO ENDP

; ============================================================
; Rotina: RANDOM
; Entrada: CX = limite (1..255)     Saida: AX = 0..CX-1
; ============================================================
RANDOM PROC NEAR
    PUSH BX
    PUSH DX

    MOV AX, semente
    MOV BX, 25173
    MUL BX
    ADD AX, 13849
    MOV semente, AX

    MOV AL, AH                 ; usa o byte alto (mais aleatorio)
    XOR AH, AH
    XOR DX, DX
    DIV CX
    MOV AX, DX

    POP DX
    POP BX
    RET
RANDOM ENDP

; ============================================================
; Rotina: DESENHAR_NAVE_IDX
; Entrada: BX = indice da nave (0, 2, 4)
; Desenha (apagarFlag = 0) ou apaga (apagarFlag = 1) a nave,
; com recorte nas bordas esquerda e direita da tela
; ============================================================
DESENHAR_NAVE_IDX PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CX, naveX[BX]
    MOV DX, naveY[BX]
    MOV SI, tipoGrupo
    MOV DI, tabNaves[SI]
    MOV SI, NAVE_H

DN_LINHA:
    PUSH CX
    MOV BX, NAVE_W
DN_COLUNA:
    MOV AL, [DI]
    CMP AL, 7                  ; transparente
    JE DN_PULA
    CMP CX, 320                ; fora da tela (negativo ou >= 320)
    JAE DN_PULA
    CMP apagarFlag, 0
    JE DN_PLOT
    XOR AL, AL                 ; apagando: pinta de preto
DN_PLOT:
    CALL PLOT_PIXEL
DN_PULA:
    INC CX
    INC DI
    DEC BX
    JNZ DN_COLUNA
    POP CX
    INC DX
    DEC SI
    JNZ DN_LINHA

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_NAVE_IDX ENDP

; ============================================================
; Rotina: GERAR_GRUPO
; Cria 1 a 3 naves do mesmo tipo, com Y aleatorio entre
; NAVE_Y_MIN e NAVE_Y_MAX e distancia minima NAVE_DIST
; ============================================================
GERAR_GRUPO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CX, 3                  ; tipo aleatorio (0..2)
    CALL RANDOM
    SHL AX, 1
    MOV tipoGrupo, AX

    MOV CX, 3                  ; quantidade aleatoria (1..3)
    CALL RANDOM
    INC AX
    MOV qtdGrupo, AX

    MOV yMinProx, NAVE_Y_MIN
    XOR SI, SI                 ; i = 0
    XOR BX, BX                 ; indice em bytes

GG_LOOP:
    ; max_y = NAVE_Y_MAX - NAVE_DIST * (naves que ainda faltam depois desta)
    MOV AX, qtdGrupo
    DEC AX
    SUB AX, SI
    MOV CX, NAVE_DIST
    MUL CX
    MOV CX, NAVE_Y_MAX
    SUB CX, AX
    SUB CX, yMinProx
    INC CX                     ; CX = quantidade de valores possiveis
    CALL RANDOM
    ADD AX, yMinProx

    MOV naveY[BX], AX
    MOV naveX[BX], 320         ; entra pela direita
    MOV naveAtiva[BX], 0       ; ainda nao esta na tela

    ADD AX, NAVE_DIST          ; a proxima precisa estar 30 px abaixo
    MOV yMinProx, AX

    MOV CX, 60                 ; primeiro disparo entre 40 e 99 quadros
    CALL RANDOM
    ADD AX, 40
    MOV naveTimer[BX], AX

    MOV AX, SI                 ; espera = i * ESPERA_NAVE + 1
    MOV CX, ESPERA_NAVE
    MUL CX
    INC AX
    MOV naveEspera[BX], AX

    ADD BX, 2
    INC SI
    CMP SI, qtdGrupo
    JB GG_LOOP

    ; ---- embaralha os Y (Fisher-Yates), mantendo os 30 px entre eles ----
    MOV SI, qtdGrupo
    DEC SI                     ; i = qtd - 1
GG_SORT:
    CMP SI, 0
    JE GG_FIM
    MOV CX, SI
    INC CX
    CALL RANDOM                ; AX = j (0..i)
    MOV BX, AX
    SHL BX, 1                  ; BX = j * 2
    MOV DI, SI
    SHL DI, 1                  ; DI = i * 2
    MOV AX, naveY[BX]
    XCHG AX, naveY[DI]
    MOV naveY[BX], AX
    DEC SI
    JMP GG_SORT

GG_FIM:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
GERAR_GRUPO ENDP

; ============================================================
; Rotina: ATUALIZAR_NAVES
; Move as naves ativas e gera novo grupo quando nao sobrar nenhuma
; ============================================================
ATUALIZAR_NAVES PROC NEAR
    PUSH BX

    MOV navesVivas, 0
    XOR BX, BX

AN_LOOP:
    CMP naveAtiva[BX], 0
    JNE AN_ATIVA

    ; nave ainda esperando para entrar
    CMP naveEspera[BX], 0
    JE AN_PROX                 ; nao existe (destruida ou ja saiu)
    INC navesVivas             ; conta como viva: o proximo grupo espera
    DEC naveEspera[BX]
    JNZ AN_PROX
    MOV naveAtiva[BX], 1       ; chegou a hora: entra pela direita (X = 320)
    JMP AN_PROX

AN_ATIVA:
    MOV apagarFlag, 1          ; apaga na posicao antiga
    CALL DESENHAR_NAVE_IDX

    SUB naveX[BX], VEL_NAVE
    CMP naveX[BX], -NAVE_W     ; saiu totalmente pela esquerda?
    JLE AN_SAIU

    MOV apagarFlag, 0          ; desenha na nova
    CALL DESENHAR_NAVE_IDX
    INC navesVivas
    JMP AN_PROX

AN_SAIU:
    MOV naveAtiva[BX], 0

AN_PROX:
    ADD BX, 2
    CMP BX, MAX_NAVES * 2
    JB AN_LOOP

    CMP navesVivas, 0
    JNE AN_FIM
    CALL GERAR_GRUPO           ; grupo anterior acabou: gera o proximo
AN_FIM:
    POP BX
    RET
ATUALIZAR_NAVES ENDP

; ============================================================
; Rotina: DESTRUIR_NAVE_EM
; Entrada: CX = X, DX = Y de um pixel atingido
; Apaga e desativa a nave que contem esse pixel
; ============================================================
DESTRUIR_NAVE_EM PROC NEAR
    PUSH AX
    PUSH BX

    XOR BX, BX
DNE_LOOP:
    CMP naveAtiva[BX], 0
    JE DNE_PROX

    MOV AX, naveX[BX]
    CMP CX, AX
    JL DNE_PROX
    ADD AX, NAVE_W
    CMP CX, AX
    JGE DNE_PROX

    MOV AX, naveY[BX]
    CMP DX, AX
    JL DNE_PROX
    ADD AX, NAVE_H
    CMP DX, AX
    JGE DNE_PROX

    MOV apagarFlag, 1          ; acertou esta nave
    CALL DESENHAR_NAVE_IDX
    MOV naveAtiva[BX], 0
    ADD pontos, PONTOS_NAVE
    CALL DESENHAR_PONTOS
    JMP DNE_FIM

DNE_PROX:
    ADD BX, 2
    CMP BX, MAX_NAVES * 2
    JB DNE_LOOP

DNE_FIM:
    POP BX
    POP AX
    RET
DESTRUIR_NAVE_EM ENDP

; ============================================================
; Rotina: APAGAR_BOMBA   (CX = X, DX = Y)
; Apaga so os pixels da cor da bomba, sem estragar jipe ou naves
; ============================================================
APAGAR_BOMBA PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV SI, BOMBA_H
APB_LINHA:
    PUSH CX
    MOV BX, BOMBA_W
APB_COLUNA:
    CALL LER_PIXEL
    CMP AL, COR_BOMBA
    JNE APB_PULA
    XOR AL, AL
    CALL PLOT_PIXEL
APB_PULA:
    INC CX
    DEC BX
    JNZ APB_COLUNA
    POP CX
    INC DX
    DEC SI
    JNZ APB_LINHA

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
APAGAR_BOMBA ENDP

; ============================================================
; Rotina: PERDER_VIDA
; Tira uma vida e redesenha os coracoes do HUD
; ============================================================
; ============================================================
; Rotina: PERDER_VIDA
; Funcao: tira uma vida, atualiza os coracoes do HUD e, se ainda
;         houver vidas, recria o jipe na coluna 0 (JIPE_X_INI)
; Entrada: nenhuma (usa vidas, jipeX, jipeY)
; Saida: vidas decrementada; jipeX/jipeY/estadoPulo reiniciados
; ============================================================
PERDER_VIDA PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CMP vidas, 0
    JE PV_FIM
    DEC vidas

    ; ---- apaga o jipe destruido (posicao atual) ----
    MOV CX, jipeX
    MOV DX, jipeY
    MOV BX, JIPE_W
    MOV SI, JIPE_H
    CALL APAGAR_RETANGULO

    ; ---- reposiciona o novo jipe na coluna 0, no chao ----
    MOV jipeX, JIPE_X_INI
    MOV jipeY, CHAO
    MOV estadoPulo, 0
    MOV deslocTopo, 0
    MOV oldX, JIPE_X_INI        ; evita apagar posicao antiga no proximo quadro
    MOV oldY, CHAO
    MOV pedidoTiro, 0

    ; ---- atualiza os coracoes ----
    XOR CX, CX
    XOR DX, DX
    MOV BX, 18
    MOV SI, 11
    CALL APAGAR_RETANGULO

    CMP vidas, 0
    JE PV_FIM                   ; sem vidas: GAME OVER sera chamado no quadro

    MOV DI, OFFSET vida1_map
    CMP vidas, 1
    JE PV_DESENHA
    MOV DI, OFFSET vida2_map    ; vidas = 2
PV_DESENHA:
    XOR CX, CX
    XOR DX, DX
    MOV BX, 18
    MOV SI, 11
    CALL DESENHAR_SPRITE

    CALL DESENHAR_JIPE          ; novo jipe na coluna 0

PV_FIM:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PERDER_VIDA ENDP

; ============================================================
; Rotina: ATUALIZAR_BOMBAS
; Para cada nave: conta o timer e dispara; move as bombas ativas
; ============================================================
ATUALIZAR_BOMBAS PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    XOR BX, BX

AB_LOOP:
    ; ---------- disparo ----------
    CMP naveAtiva[BX], 0
    JE AB_MOVER
    DEC naveTimer[BX]
    JNZ AB_MOVER

    MOV CX, 60                 ; reinicia o timer (40 a 99 quadros)
    CALL RANDOM
    ADD AX, 40
    MOV naveTimer[BX], AX

    CMP bombaAtiva[BX], 0      ; so uma bomba por nave
    JNE AB_MOVER
    CMP naveX[BX], 0           ; so atira se a nave estiver na tela
    JL AB_MOVER
    CMP naveX[BX], 300
    JG AB_MOVER

    MOV AX, naveX[BX]
    ADD AX, 6                  ; meio da nave
    MOV bombaX[BX], AX
    MOV AX, naveY[BX]
    ADD AX, 10                 ; logo abaixo do sprite visivel
    MOV bombaY[BX], AX
    MOV bombaAtiva[BX], 1

    ; ---------- movimento ----------
AB_MOVER:
    CMP bombaAtiva[BX], 0
    JE AB_PROX

    MOV CX, bombaX[BX]         ; apaga na posicao atual
    MOV DX, bombaY[BX]
    CALL APAGAR_BOMBA

    MOV SI, VEL_BOMBA
AB_PASSO:
    INC bombaY[BX]
    MOV AX, bombaY[BX]
    ADD AX, BOMBA_H            ; AX = linha logo abaixo da bomba
    CMP AX, SOLO
    JGE AB_SOLO                ; chegou no solo

    ; colisao com o jipe (retangulos 2x4 e 20x10)
    MOV CX, bombaX[BX]
    ADD CX, BOMBA_W
    CMP CX, jipeX
    JLE AB_LIVRE
    MOV CX, bombaX[BX]
    MOV DX, jipeX
    ADD DX, 20
    CMP CX, DX
    JGE AB_LIVRE
    CMP AX, jipeY
    JLE AB_LIVRE
    MOV AX, bombaY[BX]
    MOV DX, jipeY
    ADD DX, 10
    CMP AX, DX
    JGE AB_LIVRE
    JMP AB_ACERTOU

AB_LIVRE:
    DEC SI
    JNZ AB_PASSO

    ; ainda cai: desenha na nova posicao
    MOV CX, bombaX[BX]
    MOV DX, bombaY[BX]
    PUSH BX
    MOV BX, BOMBA_W
    MOV SI, BOMBA_H
    MOV AL, COR_BOMBA
    CALL PREENCHER_RETANGULO
    POP BX
    JMP AB_PROX

AB_ACERTOU:
    MOV bombaAtiva[BX], 0
    CALL PERDER_VIDA
    JMP AB_PROX

AB_SOLO:
    MOV bombaAtiva[BX], 0

AB_PROX:
    ADD BX, 2
    CMP BX, MAX_NAVES * 2
    JAE AB_FIM
    JMP AB_LOOP

AB_FIM:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
ATUALIZAR_BOMBAS ENDP

; ============================================================
; Rotina: DESENHAR_PONTOS
; Escreve "pontos" com 5 digitos, em branco, no topo e centralizado
; ============================================================
DESENHAR_PONTOS PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; apaga os 5 digitos anteriores (40x8 px)
    MOV CX, COL_PONTOS * 8
    XOR DX, DX
    MOV BX, 40
    MOV SI, 8
    XOR AL, AL
    CALL PREENCHER_RETANGULO

    ; separa os digitos (o ultimo sai primeiro, por isso usa a pilha)
    MOV AX, pontos
    MOV BX, 10
    MOV CX, 5
DP_DIV:
    XOR DX, DX
    DIV BX                     ; DX = digito
    PUSH DX
    LOOP DP_DIV

    ; imprime do mais significativo ao menos
    MOV DH, 0                  ; linha 0
    MOV DL, COL_PONTOS
    MOV CX, 5
DP_PRINT:
    POP AX
    ADD AL, '0'
    MOV BL, 0Fh                ; branco
    CALL DESENHAR_CARACTERE_COR
    INC DL
    LOOP DP_PRINT

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_PONTOS ENDP

; ============================================================
; Rotina: DESENHAR_SCORE_FINAL
; Escreve "SCORE: 00000" em branco, na linha 18, centralizado
; (12 caracteres = 96 px, de x=112 a x=207, centro exato em 160)
; ============================================================
DESENHAR_SCORE_FINAL PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; limpa a area do score (96x8 px na linha 18)
    MOV CX, 112
    MOV DX, 144
    MOV BX, 96
    MOV SI, 8
    XOR AL, AL
    CALL PREENCHER_RETANGULO

    ; rotulo "SCORE: "
    MOV BL, 0Fh                ; branco
    MOV DH, 18
    MOV DL, 14
    MOV SI, OFFSET msgScore
    CALL IMPRIMIR_TEXTO_COR

    ; separa os 5 digitos (o ultimo sai primeiro, por isso usa a pilha)
    MOV AX, pontos
    MOV BX, 10
    MOV CX, 5
DSF_DIV:
    XOR DX, DX
    DIV BX
    PUSH DX
    LOOP DSF_DIV

    ; imprime do mais significativo ao menos, apos o rotulo (coluna 21)
    MOV DH, 18
    MOV DL, 21
    MOV CX, 5
DSF_PRINT:
    POP AX
    ADD AL, '0'
    MOV BL, 0Fh                ; branco
    CALL DESENHAR_CARACTERE_COR
    INC DL
    LOOP DSF_PRINT

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_SCORE_FINAL ENDP

; ============================================================
; Rotina: DESENHAR_CRATERA_IDX   (BX = indice 0, 2, 4)
; modoCrat = 0: desenha (cor 7 vira buraco preto)
; modoCrat = 1: apaga, repintando com a cor do piso
; Recorta nas bordas da tela
; ============================================================
DESENHAR_CRATERA_IDX PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CX, crateraX[BX]
    MOV DX, SOLO               ; topo da cratera no nivel do piso
    MOV SI, crateraTipo[BX]
    MOV DI, tabCrat[SI]
    MOV SI, CRAT_H

DC_LINHA:
    PUSH CX
    MOV BX, CRAT_W
DC_COL:
    CMP CX, 320                ; fora da tela (negativo ou >= 320)
    JAE DC_PULA
    CMP modoCrat, 0
    JNE DC_APAGA
    MOV AL, [DI]
    CMP AL, 7
    JNE DC_PLOT
    XOR AL, AL                 ; interior da cratera: buraco preto
    JMP DC_PLOT
DC_APAGA:
    MOV AL, COR_PISO
DC_PLOT:
    CALL PLOT_PIXEL
DC_PULA:
    INC CX
    INC DI
    DEC BX
    JNZ DC_COL
    POP CX
    INC DX
    DEC SI
    JNZ DC_LINHA

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_CRATERA_IDX ENDP

; ============================================================
; Rotina: ATUALIZAR_CRATERAS
; Move as crateras ativas e cria uma nova quando gapCrat chega a 0
; ============================================================
ATUALIZAR_CRATERAS PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX

    XOR BX, BX
AC_LOOP:
    CMP crateraAtiva[BX], 0
    JE AC_PROX

    MOV modoCrat, 1            ; apaga na posicao antiga
    CALL DESENHAR_CRATERA_IDX

    SUB crateraX[BX], VEL_CHAO
    CMP crateraX[BX], -CRAT_W  ; saiu totalmente pela esquerda?
    JLE AC_SAIU

    MOV modoCrat, 0            ; desenha na nova
    CALL DESENHAR_CRATERA_IDX
    JMP AC_PROX

AC_SAIU:
    CALL PONTUAR_CRATERA
    MOV crateraAtiva[BX], 0

AC_PROX:
    ADD BX, 2
    CMP BX, MAX_CRAT * 2
    JB AC_LOOP

    ; ---------- criacao ----------
    SUB gapCrat, VEL_CHAO
    CMP gapCrat, 0
    JG AC_FIM                  ; ainda nao e hora

    XOR BX, BX
AC_BUSCA:                      ; procura uma vaga livre
    CMP crateraAtiva[BX], 0
    JE AC_ACHOU
    ADD BX, 2
    CMP BX, MAX_CRAT * 2
    JB AC_BUSCA
    JMP AC_FIM                 ; sem vaga: tenta de novo no proximo quadro

AC_ACHOU:
    MOV CX, 3                  ; tipo aleatorio (0..2)
    CALL RANDOM
    SHL AX, 1
    MOV crateraTipo[BX], AX
    MOV crateraX[BX], 320      ; entra pela direita
    MOV crateraAtiva[BX], 1
    MOV crateraEstado[BX], 0

    MOV CX, 100                ; folga aleatoria (0..99)
    CALL RANDOM
    ADD AX, CRAT_W + CRAT_DIST
    MOV gapCrat, AX
    CALL CRIAR_ROCHA

AC_FIM:
    POP CX
    POP BX
    POP AX
    RET
ATUALIZAR_CRATERAS ENDP

; ============================================================
; Rotina: PONTUAR_CRATERA   (BX = indice da cratera)
; Da 50 pontos uma unica vez (so se o estado for 0)
; ============================================================
PONTUAR_CRATERA PROC NEAR
    CMP crateraEstado[BX], 0
    JNE PCR_FIM
    MOV crateraEstado[BX], 1
    ADD pontos, PONTOS_CRAT
    CALL DESENHAR_PONTOS
PCR_FIM:
    RET
PONTUAR_CRATERA ENDP

; ============================================================
; Rotina: VERIFICAR_CRATERAS
; Para cada cratera pendente: pontua se o jipe ja passou,
; ou tira uma vida se ele esta sobre ela sem ter saltado
; ============================================================
VERIFICAR_CRATERAS PROC NEAR
    PUSH AX
    PUSH BX

    XOR BX, BX
VC_LOOP:
    CMP crateraAtiva[BX], 0
    JE VC_PROX
    CMP crateraEstado[BX], 0
    JNE VC_PROX                ; ja resolvida

    MOV AX, crateraX[BX]
    ADD AX, 7                  ; borda direita do buraco (+11) - margem do jipe (4)
    CMP AX, jipeX
    JG VC_AINDA
    CALL PONTUAR_CRATERA       ; passou sem bater: +50
    JMP VC_PROX

VC_AINDA:
    MOV AX, jipeX
    ADD AX, 13                 ; frente do corpo (+16) - borda do buraco (3)
    CMP AX, crateraX[BX]
    JLE VC_PROX                ; jipe ainda antes do buraco

    CMP jipeY, CHAO - CRAT_FOLGA
    JBE VC_PROX                ; no ar: passa por cima

    MOV crateraEstado[BX], 1   ; colidiu
    CALL PERDER_VIDA

VC_PROX:
    ADD BX, 2
    CMP BX, MAX_CRAT * 2
    JB VC_LOOP

    POP BX
    POP AX
    RET
VERIFICAR_CRATERAS ENDP

; ============================================================
; CRIAR_ROCHA: sorteia tipo e posicao entre esta cratera (X=320)
; e a proxima (X = 320 + gapCrat). Usa gapCrat ja sorteado.
; ============================================================
CRIAR_ROCHA PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX

    XOR BX, BX
CR_BUSCA:
    CMP rochaAtiva[BX], 0
    JE CR_ACHOU
    ADD BX, 2
    CMP BX, MAX_ROCHAS * 2
    JB CR_BUSCA
    JMP CR_FIM                 ; sem vaga: nao cria

CR_ACHOU:
    MOV CX, 4                  ; tipo aleatorio (0..3)
    CALL RANDOM
    SHL AX, 1
    MOV rochaTipo[BX], AX
    MOV rochaHits[BX], 0
    MOV rochaEstado[BX], 0

    MOV CX, gapCrat            ; posicoes possiveis na faixa plana
    SUB CX, CRAT_W + ROCHA_W + 2 * ROCHA_MARGEM
    CALL RANDOM                ; AX = 0..CX-1
    ADD AX, 320 + CRAT_W + ROCHA_MARGEM
    MOV rochaX[BX], AX
    MOV rochaAtiva[BX], 1

CR_FIM:
    POP CX
    POP BX
    POP AX
    RET
CRIAR_ROCHA ENDP

; ============================================================
; DESENHAR_ROCHA_IDX (BX = indice 0, 2, 4, 6)
; modoRocha = 0: desenha | 1: apaga so os pixels de cor 6 ou 2
; (assim nao estraga o jipe quando ele esta sobreposto)
; ============================================================
DESENHAR_ROCHA_IDX PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CX, rochaX[BX]
    MOV DX, ROCHA_Y
    MOV SI, rochaTipo[BX]
    MOV DI, tabRocha[SI]
    MOV SI, ROCHA_H

DR_LINHA:
    PUSH CX
    MOV BX, ROCHA_W
DR_COL:
    CMP CX, 320
    JAE DR_PULA
    MOV AL, [DI]
    CMP AL, 7
    JE DR_PULA
    CMP modoRocha, 0
    JE DR_PLOT
    XOR AL, AL                 ; apagando: PLOT_PIXEL repoe o fundo
DR_PLOT:
    CALL PLOT_PIXEL
DR_PULA:
    INC CX
    INC DI
    DEC BX
    JNZ DR_COL
    POP CX
    INC DX
    DEC SI
    JNZ DR_LINHA

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_ROCHA_IDX ENDP

; ============================================================
; ATUALIZAR_ROCHAS: move as rochas junto com o cenario
; ============================================================
ATUALIZAR_ROCHAS PROC NEAR
    PUSH BX

    XOR BX, BX
AR2_LOOP:
    CMP rochaAtiva[BX], 0
    JE AR2_PROX

    MOV modoRocha, 1           ; apaga na posicao antiga
    CALL DESENHAR_ROCHA_IDX

    SUB rochaX[BX], VEL_CHAO
    CMP rochaX[BX], -ROCHA_W   ; saiu pela esquerda?
    JLE AR2_SAIU

    MOV modoRocha, 0           ; desenha na nova
    CALL DESENHAR_ROCHA_IDX
    JMP AR2_PROX

AR2_SAIU:
    MOV rochaAtiva[BX], 0

AR2_PROX:
    ADD BX, 2
    CMP BX, MAX_ROCHAS * 2
    JB AR2_LOOP

    POP BX
    RET
ATUALIZAR_ROCHAS ENDP

; ============================================================
; ACERTAR_ROCHA: o pixel (CX, DX) do tiro bateu em alguma rocha?
; Saida: AL = 1 se bateu (o tiro some), 0 se nao
;  Rocha 1 (tipo 0): indestrutivel, absorve o tiro
;  Rochas 2 e 3 (tipos 2, 4): destruidas no 1o tiro
;  Rocha 4 (tipo 6): destruida no 2o tiro
; ============================================================
ACERTAR_ROCHA PROC NEAR
    PUSH BX

    XOR BX, BX
AR_LOOP:
    CMP rochaAtiva[BX], 0
    JE AR_PROX
    MOV AX, rochaX[BX]
    CMP CX, AX
    JL AR_PROX
    ADD AX, ROCHA_W
    CMP CX, AX
    JGE AR_PROX
    CMP DX, ROCHA_Y
    JL AR_PROX
    CMP DX, ROCHA_Y + ROCHA_H
    JGE AR_PROX

    MOV AX, rochaTipo[BX]      ; acertou esta rocha
    CMP AX, 0
    JE AR_ABSORVE              ; rocha 1: nada acontece
    CMP AX, 6
    JNE AR_DESTROI             ; rochas 2 e 3: destroi
    INC rochaHits[BX]          ; rocha 4: conta o tiro
    CMP rochaHits[BX], 2
    JB AR_ABSORVE
AR_DESTROI:
    MOV modoRocha, 1
    CALL DESENHAR_ROCHA_IDX
    MOV rochaAtiva[BX], 0
    ADD pontos, PONTOS_CRAT    ; +50 por rocha destruida
    CALL DESENHAR_PONTOS
AR_ABSORVE:
    MOV AL, 1
    POP BX
    RET

AR_PROX:
    ADD BX, 2
    CMP BX, MAX_ROCHAS * 2
    JB AR_LOOP
    XOR AL, AL
    POP BX
    RET
ACERTAR_ROCHA ENDP

; ============================================================
; VERIFICAR_ROCHAS: perde uma vida (uma unica vez por rocha)
; se o jipe encosta nela; marca como superada se passou
; ============================================================
VERIFICAR_ROCHAS PROC NEAR
    PUSH AX
    PUSH BX

    XOR BX, BX
VR_LOOP:
    CMP rochaAtiva[BX], 0
    JE VR_PROX
    CMP rochaEstado[BX], 0
    JNE VR_PROX                ; ja resolvida

    MOV AX, rochaX[BX]
    ADD AX, 7                  ; borda direita da rocha util (+11) - margem do jipe (4)
    CMP AX, jipeX
    JG VR_AINDA
    MOV rochaEstado[BX], 1     ; passou sem bater: superada
    ADD pontos, PONTOS_CRAT
    CALL DESENHAR_PONTOS
    JMP VR_PROX

VR_AINDA:
    MOV AX, jipeX
    ADD AX, 15                 ; frente do corpo (+16) - borda da rocha (1)
    CMP AX, rochaX[BX]
    JLE VR_PROX

    CMP jipeY, ROCHA_Y - JIPE_H + ROCHA_FOLGA
    JBE VR_PROX                ; alto o bastante: passa por cima

    MOV rochaEstado[BX], 1     ; colidiu
    CALL PERDER_VIDA

VR_PROX:
    ADD BX, 2
    CMP BX, MAX_ROCHAS * 2
    JB VR_LOOP

    POP BX
    POP AX
    RET
VERIFICAR_ROCHAS ENDP

; ============================================================
; Rotina: DESENHAR_LINHA_CAMADA
; Funcao: copia 320 pixels de uma linha de camada para a tela,
;         lendo a partir da coluna 'scroll' com volta ao inicio
; Entrada: SI = inicio da linha no mapa, BX = scroll,
;          DI = destino na VRAM, DH = 1 se cor 7 e transparente,
;          ES = A000h, DF = 0
; Saida: DI avancado em 320 (demais registradores preservados)
; ============================================================
DESENHAR_LINHA_CAMADA PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI
    PUSH BP

    MOV BP, SI                 ; BP = inicio da linha
    MOV AX, 320                ; pixels que faltam na tela
DLC_SEG:
    MOV CX, BG_W
    SUB CX, BX                 ; pixels ate o fim da linha do mapa
    CMP CX, AX
    JBE DLC_N
    MOV CX, AX
DLC_N:
    SUB AX, CX
    MOV SI, BP
    ADD SI, BX
    CMP DH, 0
    JNE DLC_TRANSP
    REP MOVSB                  ; camada opaca
    JMP DLC_PROX

DLC_TRANSP:
    PUSH AX                    ; LODSB altera AL
DLC_T_LOOP:
    LODSB
    CMP AL, 7
    JE DLC_PULA
    STOSB
    JMP DLC_NEXT
DLC_PULA:
    INC DI
DLC_NEXT:
    LOOP DLC_T_LOOP
    POP AX

DLC_PROX:
    XOR BX, BX                 ; proximo trecho comeca na coluna 0
    OR AX, AX
    JNZ DLC_SEG

    POP BP
    POP SI
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_LINHA_CAMADA ENDP

; ============================================================
; Rotina: DESENHAR_FUNDO
; Funcao: redesenha a faixa de montanhas (azul atras, verde na
;         frente) com os scrolls atuais
; Entrada: scrollAzul, scrollVerde
; Saida: faixa BG_Y..SOLO-1 da tela atualizada
; ============================================================
DESENHAR_FUNDO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH ES

    MOV AX, 0A000h
    MOV ES, AX
    CLD
    MOV bgLinha, 0
FD_LIN:
    MOV AX, bgLinha
    MOV BX, BG_W
    MUL BX
    MOV bgOff, AX              ; offset da linha nos mapas
    MOV AX, bgLinha
    ADD AX, BG_Y
    MOV DI, AX
    SHL AX, 8
    SHL DI, 6
    ADD DI, AX                 ; DI = (BG_Y + linha) * 320
    PUSH DI

    MOV SI, OFFSET fundoAzul
    ADD SI, bgOff
    MOV BX, scrollAzul
    XOR DH, DH                 ; azul: opaco
    CALL DESENHAR_LINHA_CAMADA

    POP DI
    MOV SI, OFFSET fundoVerde
    ADD SI, bgOff
    MOV BX, scrollVerde
    MOV DH, 1                  ; verde: cor 7 transparente
    CALL DESENHAR_LINHA_CAMADA

    INC bgLinha
    CMP bgLinha, BG_H
    JB FD_LIN

    POP ES
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DESENHAR_FUNDO ENDP

; ============================================================
; Rotina: ATUALIZAR_FUNDO
; Funcao: avanca os scrolls (verde junto com o piso, azul mais
;         lento) e redesenha a faixa de montanhas
; Entrada: VEL_CHAO, AZUL_DIV
; Saida: scrollVerde/scrollAzul atualizados e fundo redesenhado
; ============================================================
; ============================================================
; Rotina: CALC_TAB
; Funcao: para cada coluna c do mapa, acha a primeira e a ultima
;         linha em que a coluna c difere da coluna c+1 (com volta)
; Entrada: SI = offset do mapa (BG_W x BG_H), tabBase = offset da tabela
; Saida: tabela[c] = 1a linha (0FFh se nenhuma), tabela[256+c] = ultima
; ============================================================
CALC_TAB PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI

    MOV tabCol, 0
CT_COL:
    MOV BX, SI
    ADD BX, tabCol             ; BX -> mapa[0][c]
    MOV DI, tabCol
    INC DI
    AND DI, 0FFh               ; (c+1) mod 256
    ADD DI, SI                 ; DI -> mapa[0][c+1]
    MOV DL, 0FFh               ; lo
    XOR DH, DH                 ; hi
    XOR CX, CX                 ; CL = linha
CT_ROW:
    MOV AL, [BX]
    CMP AL, [DI]
    JE CT_IGUAL
    CMP DL, 0FFh
    JNE CT_HI
    MOV DL, CL
CT_HI:
    MOV DH, CL
CT_IGUAL:
    ADD BX, BG_W
    ADD DI, BG_W
    INC CL
    CMP CL, BG_H
    JB CT_ROW

    MOV BX, tabCol
    ADD BX, tabBase
    MOV [BX], DL
    MOV [BX+256], DH
    INC tabCol
    CMP tabCol, 256
    JAE CT_FIM
    JMP CT_COL
CT_FIM:
    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
CALC_TAB ENDP

; ============================================================
; Rotina: CALC_TABELAS
; Funcao: monta as tabelas de mudanca das duas camadas
; Entrada: fundoVerde, fundoAzul
; Saida: chV e chA preenchidas
; ============================================================
CALC_TABELAS PROC NEAR
    PUSH SI
    MOV SI, OFFSET fundoVerde
    MOV tabBase, OFFSET chV
    CALL CALC_TAB
    MOV SI, OFFSET fundoAzul
    MOV tabBase, OFFSET chA
    CALL CALC_TAB
    POP SI
    RET
CALC_TABELAS ENDP

; ============================================================
; Rotina: REPINTAR_FUNDO
; Funcao: repinta so os pixels que mudaram quando uma camada
;         andou 1 px, usando a cor composta (verde, senao azul)
; Entrada: rfTab = tabela da camada que andou,
;          rfIdx = scroll ANTIGO dessa camada (byte),
;          scrollVerde e scrollAzul ja atualizados
; Saida: VRAM atualizada
; ============================================================
REPINTAR_FUNDO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH ES

    MOV AX, 0A000h
    MOV ES, AX
    MOV rfX, 0
RF_COL:
    MOV BL, rfIdx
    XOR BH, BH
    ADD BX, rfTab
    MOV AL, [BX]               ; primeira linha que muda
    MOV AH, [BX+256]           ; ultima
    CMP AL, AH
    JA RF_PROX                 ; nada muda nesta coluna

    MOV CL, AH
    SUB CL, AL
    INC CL
    XOR CH, CH                 ; CX = quantidade de linhas

    MOV BH, AL                 ; ponteiro verde: linha<<8 | coluna
    MOV DX, scrollVerde
    ADD DX, rfX
    MOV BL, DL

    MOV DX, scrollAzul         ; ponteiro azul
    ADD DX, rfX
    MOV DH, AL
    MOV SI, DX

    XOR AH, AH                 ; endereco na tela
    ADD AX, BG_Y
    MOV DI, AX
    SHL DI, 6
    SHL AX, 8
    ADD DI, AX
    ADD DI, rfX
RF_ROW:
    MOV AL, fundoVerde[BX]
    CMP AL, 7
    JNE RF_PUT
    MOV AL, fundoAzul[SI]
RF_PUT:
    MOV ES:[DI], AL
    INC BH
    ADD SI, 256
    ADD DI, 320
    LOOP RF_ROW

RF_PROX:
    INC rfIdx
    INC rfX
    CMP rfX, 320
    JAE RF_FIM
    JMP RF_COL
RF_FIM:
    POP ES
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
REPINTAR_FUNDO ENDP

; ============================================================
; Rotina: ATUALIZAR_FUNDO
; Funcao: avanca os scrolls (verde VEL_CHAO px por quadro, azul
;         1 px a cada AZUL_DIV quadros) e repinta so o que mudou
; Entrada: VEL_CHAO, AZUL_DIV, tabelas chV/chA
; Saida: scrollVerde/scrollAzul atualizados e fundo repintado
; ============================================================
ATUALIZAR_FUNDO PROC NEAR
    PUSH AX
    PUSH CX

    MOV CX, VEL_CHAO
AF_VERDE:
    MOV AX, scrollVerde
    MOV rfIdx, AL              ; scroll antigo
    INC AX
    CMP AX, BG_W
    JB AF_V_OK
    SUB AX, BG_W
AF_V_OK:
    MOV scrollVerde, AX
    MOV rfTab, OFFSET chV
    PUSH CX
    CALL REPINTAR_FUNDO
    POP CX
    LOOP AF_VERDE

    INC azulCnt
    CMP azulCnt, AZUL_DIV
    JB AF_FIM
    MOV azulCnt, 0
    MOV AX, scrollAzul
    MOV rfIdx, AL
    INC AX
    CMP AX, BG_W
    JB AF_A_OK
    SUB AX, BG_W
AF_A_OK:
    MOV scrollAzul, AX
    MOV rfTab, OFFSET chA
    CALL REPINTAR_FUNDO
AF_FIM:
    POP CX
    POP AX
    RET
ATUALIZAR_FUNDO ENDP

; ============================================================
; Rotina: COR_FUNDO
; Funcao: devolve a cor do fundo no pixel (x, y) da faixa
; Entrada: CX = x (0..319), DX = y (BG_Y..SOLO-1)
; Saida: AL = cor (verde, senao azul; o azul ja tem ceu preto)
; ============================================================
COR_FUNDO PROC NEAR
    PUSH BX
    PUSH DX
    PUSH SI

    MOV AX, DX
    SUB AX, BG_Y
    MOV BX, BG_W
    MUL BX                     ; AX = offset da linha
    MOV SI, AX

    MOV BX, scrollVerde
    ADD BX, CX
CF_V1:
    CMP BX, BG_W
    JB CF_V2
    SUB BX, BG_W
    JMP CF_V1
CF_V2:
    MOV AL, fundoVerde[SI+BX]
    CMP AL, 7
    JNE CF_FIM

    MOV BX, scrollAzul
    ADD BX, CX
CF_A1:
    CMP BX, BG_W
    JB CF_A2
    SUB BX, BG_W
    JMP CF_A1
CF_A2:
    MOV AL, fundoAzul[SI+BX]
CF_FIM:
    POP SI
    POP DX
    POP BX
    RET
COR_FUNDO ENDP

END MAIN