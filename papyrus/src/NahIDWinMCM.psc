Scriptname NahIDWinMCM extends SKI_ConfigBase
{ Menu UNICO do NAH-I-D-WIN (substitui o menu do Inpa Sekiro Combat; nao herda dele). Estilo do Inpa: cabecalhos laranja, MOD On/Off, sem imagens.
  Tres paginas: "MOD Setting", "Game Setting" e "Advanced".
  - Opcoes do Inpa (parry, bloqueio, dificuldade, resistencias, Game Settings): gravam nos MESMOS globais do Inpa e aplicam os mesmos Game Settings,
    por isso o resto do Inpa continua a funcionar e reaplica tudo ao carregar o jogo (nada precisa de ficar no save).
  - Opcoes nossas (poise, postura, furia, exaustao, estamina por golpe, stagger...): gravam no NahIDWin.ini atraves da DLL.
  - MOD On/Off liga e desliga o Inpa e o NahIDWin em conjunto.
  As propriedades abaixo tem os nomes das propriedades da quest do menu do Inpa (preenchidas pelo NahIDWin.esp). }

; ---------------- propriedades (preenchidas pelo ESP) ----------------
Actor Property PlayerRef Auto
GlobalVariable Property zzzSekiro_MCM_turn Auto
GlobalVariable Property zzzSekiro_parrytimer Auto
GlobalVariable Property zzzSekiro_staminaRecovery Auto
GlobalVariable Property zzzSekiro_parry_ward_opt Auto
GlobalVariable Property zzzSekiro_arrowparry Auto
GlobalVariable Property zzzSekiro_wardparry Auto
GlobalVariable Property zzzSekiro_player_blockdamage0 Auto
GlobalVariable Property zzzSekiro_block_resist_poison_opt Auto
GlobalVariable Property zzzSekiro_postureregen Auto
GlobalVariable Property zzzSekiro_killmove Auto
GlobalVariable Property zzzSekiro_killmove_sneak Auto
GlobalVariable Property zzzSekiro_player_sneak_damage_mult Auto
GlobalVariable Property zzzSekiro_alert Auto
GlobalVariable Property zzzSekiro_npc_arrow_parry Auto
GlobalVariable Property zzzSekiro_npc_magic_parry Auto
GlobalVariable Property zzzSekiro_npc_fist_parry Auto
GlobalVariable Property zzzSekiro_frost_resist Auto
GlobalVariable Property zzzSekiro_npc_magic_stagger Auto
GlobalVariable Property zzzSekiro_penrilrandom Auto
GlobalVariable Property zzzSekiro_dragon_staminaX Auto
GlobalVariable Property zzzSekiro_protect_friend Auto
GlobalVariable Property zzzSekiro_ally_dont_stamina_dmg Auto
GlobalVariable Property zzzSekiro_ally_cant_stagger Auto
GlobalVariable Property zzzSekiro_resurrection Auto
GlobalVariable Property zzzSekiro_posture_dmg_mult Auto
GlobalVariable Property zzzSekiro_posture_dmg_mult_player Auto
GlobalVariable Property zzzSekiro_poisesystem Auto
GlobalVariable Property STAMINA_POWERCOST_SLIDER_global Auto
GlobalVariable Property SPRINT_DRAINBASE_SLIDER_global Auto
GlobalVariable Property SPRINT_DRAINMULT_SLIDER_global Auto
GlobalVariable Property COMBAT_STAMINAREGEN_SLIDER_global Auto
GlobalVariable Property STAMINA_REGENDELAY_SLIDER_global Auto
GlobalVariable Property MAX_RESISTANCE_SLIDER_global Auto
GlobalVariable Property ARMOR_MAXRESIST_SLIDER_global Auto
GlobalVariable Property BLOCK_SHIELD_SLIDER_global Auto
GlobalVariable Property BLOCK_WEAPON_SLIDER_global Auto
Spell Property zzzSekiro_player_main_spell Auto
Spell Property zzzSekiro_player_main2_spell Auto
Spell Property zzzSekiro_player_main3_spell Auto
Spell Property zzzSekiro_cloak_spell Auto
Spell Property zzzSekiro_regen_blocking_spell Auto
Spell Property zzzSekiro_ward_spell Auto
Spell Property zzzSekiro_player_parrytimer_spell Auto
Spell Property zzzSekiro_player_parry_spell Auto
Spell Property zzzSekiro_player_parry2_spell Auto
Spell Property zzzSekiro_player_parry3_spell Auto
Spell Property zzzSekiro_zzResurrection_spell Auto

; ---------------- tabela das nossas opcoes (.ini) ----------------
int[] sBlk
int[] sType
string[] sSec
string[] sKey
string[] sLabelPT
string[] sLabelEN
string[] sInfoPT
string[] sInfoEN
float[] sMin
float[] sMax
float[] sStep
float[] sDef
int count
int tableRev
int buildTab = -1

; ---------------- opcoes desenhadas na pagina ----------------
; tipos: 1 interruptor MOD, 2 toggle do .ini, 3 slider do .ini, 4 toggle global, 5 slider global, 6 menu
int[] oKind
int[] oRef
int[] oOpt
int sPageNo = -1
int sFlag = 0

; gid dos globais do Inpa
; 1 parrytimer 2 staminaRecovery 3 parry_ward 4 arrow 5 ward 6 blockdamage0 7 resist_poison 8 alert 9 npc_arrow 10 npc_magic 11 npc_fist
; 12 frost 13 npc_magic_stagger 14 perilous 15 dragon 16 protect_friend 17 ally_stamina 18 ally_stagger 19 killmove 20 killmove_sneak
; 21 sneak_mult 22 powercost 23 sprint_base 24 sprint_mult 25 combat_regen 26 regen_delay 27 max_res 28 armor_res 29 shield 30 weapon

int Function GetVersion()
	return 40
EndFunction

; Bloquear flechas/magia e resistir veneno vem do .ini ([Inpa] BlockArrow, BlockMagic, ResistPoison); ligados por omissao.
; A mudanca de dificuldade vem desligada na primeira vez.


Event OnGameReload()
	parent.OnGameReload()
	RegisterForModEvent("NahIDWin_RepairDone", "OnRepairDone")
	ApplyOwner()
EndEvent

Event OnVersionUpdate(int a_version)
	SetupPages()
EndEvent

Event OnInit()
	parent.OnInit()
	SetupPages()
EndEvent

Event OnConfigInit()
	RegisterForModEvent("NahIDWin_RepairDone", "OnRepairDone")
	SetupPages()
	ApplyOwner()
EndEvent

Function SetupPages()
	ModName = "NAH-I-D-WIN"
	Pages = new string[6]
	Pages[0] = "General & System"
	Pages[1] = "Stamina"
	Pages[2] = "Poise & Posture"
	Pages[3] = "Stagger & Behaviors"
	Pages[4] = "Bosses & HUD"
	Pages[5] = "Special Techniques"
EndFunction

; ---------------- utilitarios ----------------
bool Function IsPT()
	return NahIDWinNative.GetLanguage() == 1
EndFunction

string Function Tr(string en, string pt)
	if IsPT()
		return pt
	endif
	return en
EndFunction

string Function Orange(string t)
	return "<font color=\"#d1820d\">" + t + "</font>"
EndFunction

bool Function ModOn()
	return NahIDWinNative.IniGetF("Interruptores", "Mod", 1.0) > 0.5
EndFunction

GlobalVariable Function GetG(int gid)
	if gid == 1
		return zzzSekiro_parrytimer
	elseif gid == 2
		return zzzSekiro_staminaRecovery
	elseif gid == 3
		return zzzSekiro_parry_ward_opt
	elseif gid == 4
		return zzzSekiro_arrowparry
	elseif gid == 5
		return zzzSekiro_wardparry
	elseif gid == 6
		return zzzSekiro_player_blockdamage0
	elseif gid == 7
		return zzzSekiro_block_resist_poison_opt
	elseif gid == 8
		return zzzSekiro_alert
	elseif gid == 9
		return zzzSekiro_npc_arrow_parry
	elseif gid == 10
		return zzzSekiro_npc_magic_parry
	elseif gid == 11
		return zzzSekiro_npc_fist_parry
	elseif gid == 12
		return zzzSekiro_frost_resist
	elseif gid == 13
		return zzzSekiro_npc_magic_stagger
	elseif gid == 14
		return zzzSekiro_penrilrandom
	elseif gid == 15
		return zzzSekiro_dragon_staminaX
	elseif gid == 16
		return zzzSekiro_protect_friend
	elseif gid == 17
		return zzzSekiro_ally_dont_stamina_dmg
	elseif gid == 18
		return zzzSekiro_ally_cant_stagger
	elseif gid == 19
		return zzzSekiro_killmove
	elseif gid == 20
		return zzzSekiro_killmove_sneak
	elseif gid == 21
		return zzzSekiro_player_sneak_damage_mult
	elseif gid == 22
		return STAMINA_POWERCOST_SLIDER_global
	elseif gid == 23
		return SPRINT_DRAINBASE_SLIDER_global
	elseif gid == 24
		return SPRINT_DRAINMULT_SLIDER_global
	elseif gid == 25
		return COMBAT_STAMINAREGEN_SLIDER_global
	elseif gid == 26
		return STAMINA_REGENDELAY_SLIDER_global
	elseif gid == 27
		return MAX_RESISTANCE_SLIDER_global
	elseif gid == 28
		return ARMOR_MAXRESIST_SLIDER_global
	elseif gid == 29
		return BLOCK_SHIELD_SLIDER_global
	elseif gid == 30
		return BLOCK_WEAPON_SLIDER_global
	endif
	return None
EndFunction

float Function GVal(int gid)
	GlobalVariable g = GetG(gid)
	if g
		return g.GetValue()
	endif
	return 0.0
EndFunction

; Slider: minimo / maximo / passo / valor por omissao / formato (lidos do menu do Inpa)
float Function GMin(int gid)
	if gid == 1
		return 0.1
	elseif gid == 15
		return 1.0
	elseif gid == 21
		return 5.0
	endif
	return 0.0
EndFunction

float Function GMax(int gid)
	if gid == 1
		return 0.2
	elseif gid == 2 || gid == 14
		return 10.0
	elseif gid == 15
		return 10.0
	elseif gid == 21
		return 20.0
	elseif gid == 22
		return 10.0
	elseif gid == 23
		return 50.0
	elseif gid == 24 || gid == 25 || gid == 29 || gid == 30
		return 1.0
	elseif gid == 26
		return 10.0
	elseif gid == 27 || gid == 28
		return 100.0
	endif
	return 1000.0
EndFunction

float Function GStep(int gid)
	if gid == 1 || gid == 24 || gid == 25 || gid == 29 || gid == 30
		return 0.01
	elseif gid == 15 || gid == 22 || gid == 26
		return 0.1
	elseif gid == 21
		return 5.0
	endif
	return 1.0
EndFunction

float Function GDef(int gid)
	if gid == 1
		return 0.15
	elseif gid == 2
		return 5.0
	elseif gid == 14
		return 7.0
	elseif gid == 15
		return 2.0
	elseif gid == 21
		return 5.0
	elseif gid == 22
		return 2.0
	elseif gid == 23
		return 7.0
	elseif gid == 24
		return 0.02
	elseif gid == 25
		return 0.35
	elseif gid == 26
		return 5.0
	elseif gid == 27
		return 100.0
	elseif gid == 28
		return 75.0
	elseif gid == 29
		return 0.75
	elseif gid == 30
		return 0.66
	endif
	return 0.0
EndFunction

string Function GFmt(int gid)
	if gid == 1
		return "{2}sec"
	elseif gid == 2 || gid == 14 || gid == 27 || gid == 28
		return "{0}%"
	elseif gid == 15
		return "{1}x"
	elseif gid == 21
		return "{0}x"
	elseif gid == 22 || gid == 26
		return "{1}"
	elseif gid == 23
		return "{0}"
	endif
	return "{2}"
EndFunction

string Function GGmst(int gid)
	if gid == 22
		return "fPowerAttackStaminaPenalty"
	elseif gid == 23
		return "fSprintStaminaDrainMult"
	elseif gid == 24
		return "fSprintStaminaWeightMult"
	elseif gid == 25
		return "fCombatStaminaRegenRateMult"
	elseif gid == 26
		return "fStaminaRegenDelayMax"
	elseif gid == 27
		return "fPlayerMaxResistance"
	elseif gid == 28
		return "fMaxArmorRating"
	elseif gid == 29
		return "fShieldBaseFactor"
	elseif gid == 30
		return "fBlockWeaponBase"
	endif
	return ""
EndFunction

Function Refresh(Spell s)
	if s
		PlayerRef.DispelSpell(s)
		PlayerRef.RemoveSpell(s)
		PlayerRef.AddSpell(s, false)
	endif
EndFunction

Function Strip(Spell s)
	if s
		PlayerRef.DispelSpell(s)
		PlayerRef.RemoveSpell(s)
	endif
EndFunction

; Liga ou desliga o Inpa e o NahIDWin em conjunto.
Function SetModOn(bool a_on)
	if a_on
		NahIDWinNative.IniSetF("Interruptores", "Mod", 1.0)
	else
		NahIDWinNative.IniSetF("Interruptores", "Mod", 0.0)
	endif
EndFunction

Function StripInpaSpells()
	Strip(zzzSekiro_player_main_spell)
	Strip(zzzSekiro_player_main2_spell)
	Strip(zzzSekiro_player_main3_spell)
	Strip(zzzSekiro_cloak_spell)
	Strip(zzzSekiro_regen_blocking_spell)
	Strip(zzzSekiro_ward_spell)
	Strip(zzzSekiro_player_parrytimer_spell)
	Strip(zzzSekiro_player_parry_spell)
	Strip(zzzSekiro_player_parry2_spell)
	Strip(zzzSekiro_player_parry3_spell)
	Strip(zzzSekiro_zzResurrection_spell)
EndFunction

; v0.26.2 (experimental): [Inpa] Mode=0 in the .ini = the DLL owns block/parry. Inpa's player spells and master switch are turned off here;
; Mode=1 (default) leaves Inpa exactly as before (and restores it if it was turned off by Mode=0).
Function ApplyOwner()
	; o Inpa deixou de existir: tira uma vez os feiticos dele dos saves antigos
	if NahIDWinNative.IniGetF("Menu", "OwnerStripped", 0.0) < 0.5
		NahIDWinNative.IniSetF("Menu", "OwnerStripped", 1.0)
		zzzSekiro_MCM_turn.SetValue(0.0)
		StripInpaSpells()
	endif
EndFunction

; efeitos secundarios de mudar um global do Inpa (iguais aos do menu original)
Function GlobalChanged(int gid, float v)
	if gid == 1
		Refresh(zzzSekiro_player_parrytimer_spell)
	elseif gid == 2
		Refresh(zzzSekiro_player_parry_spell)
		Refresh(zzzSekiro_player_parry2_spell)
	elseif gid == 4 || gid == 5
		Refresh(zzzSekiro_player_main_spell)
		Refresh(zzzSekiro_player_parry2_spell)
	elseif gid >= 22 && gid <= 30
		if gid >= 27
			; v0.29.9: resistencias e bloqueio sao aplicados pela DLL (a partir do .ini), ao carregar o jogo e ao mexer aqui
			SyncResist()
		else
			Game.SetGameSettingFloat(GGmst(gid), v)
		endif
		; v0.29.3: a regeneracao de estamina em combate e o atraso passam a ser do NahIDWin (o Inpa ja nao mexe nelas): ficam guardados no .ini
		if gid == 25
			NahIDWinNative.IniSetF("Stamina", "CombatRegenGMST", v)
		elseif gid == 26
			NahIDWinNative.IniSetF("Stamina", "RegenDelayMax", v)
		endif
		Refresh(zzzSekiro_player_main_spell)
	endif
EndFunction

; ---------------- tabela das opcoes .ini ----------------
Function AddSetting(int blk, int ty, string sec, string key, string lpt, string lenn, string ipt, string ien, float mn, float mx, float stp, float df)
	if TabOfBlk(blk) != buildTab || count >= 128
		return
	endif
	sBlk[count] = blk
	sType[count] = ty
	sSec[count] = sec
	sKey[count] = key
	sLabelPT[count] = lpt
	sLabelEN[count] = lenn
	sInfoPT[count] = ipt
	sInfoEN[count] = ien
	sMin[count] = mn
	sMax[count] = mx
	sStep[count] = stp
	sDef[count] = df
	count += 1
EndFunction

; blocos: 1 Poise, 2 Postura, 3 Furia, 4 Exaustao, 5 Estamina (nossa), 6 Bloqueio dos NPCs, 7 Stagger e empurrao,
;         8 Multiplicadores por arma, 9 Armadura, 10 HUD, 11 Sistema, 12 Bloqueio normal
Function BuildTable(int tab)
	if count > 0 && tableRev == 29 && buildTab == tab
		return
	endif
	tableRev = 29
	buildTab = tab
	sBlk = new int[128]
	sType = new int[128]
	sSec = new string[128]
	sKey = new string[128]
	sLabelPT = new string[128]
	sLabelEN = new string[128]
	sInfoPT = new string[128]
	sInfoEN = new string[128]
	sMin = new float[128]
	sMax = new float[128]
	sStep = new float[128]
	sDef = new float[128]
	count = 0
	; 0 = slider, 1 = interruptor
	AddSetting(1, 0, "Poise", "MaxScalePlayer", "Poise maximo - jogador (escala)", "Max poise - player (scale)", "Tamanho da barra de poise do jogador. Mais alto = aguenta mais golpes.", "Size of the player's poise bar. Higher = survives more hits.", 0.5, 20.0, 0.1, 4.5)
	AddSetting(1, 0, "Poise", "MaxScaleNPC", "Poise maximo - NPCs (escala)", "Max poise - NPCs (scale)", "Tamanho da barra de poise dos NPCs e criaturas.", "Size of the poise bar of NPCs and creatures.", 0.5, 30.0, 0.5, 9.0)
	AddSetting(1, 0, "Poise", "NPCTakenMult", "Dano de poise aos NPCs (x)", "Poise damage to NPCs (x)", "Quanto poise e postura os NPCs perdem por golpe.", "How much poise and posture NPCs lose per hit.", 0.5, 10.0, 0.1, 2.5)
	AddSetting(1, 0, "Poise", "PlayerTakenMult", "Dano de poise ao jogador (x)", "Poise damage to player (x)", "Quanto poise e postura o jogador perde por golpe.", "How much poise and posture the player loses per hit.", 0.5, 10.0, 0.1, 1.5)
	AddSetting(1, 0, "Poise", "RegenSeconds", "Regeneracao do poise (s)", "Poise regeneration (s)", "Segundos para o poise encher de zero a cheio.", "Seconds for poise to refill from zero to full.", 5.0, 120.0, 5.0, 30.0)
	AddSetting(1, 0, "Poise", "RegenDelaySeconds", "Pausa antes de regenerar (s)", "Delay before regenerating (s)", "Segundos sem levar golpes antes de comecar a regenerar.", "Seconds without being hit before regeneration starts.", 0.0, 10.0, 0.5, 2.0)
	AddSetting(1, 0, "Poise", "PlayerStaggerFloor", "Jogador sem stagger acima de (fracao)", "Player no stagger above (fraction)", "Com o poise do jogador acima desta fracao, nenhum golpe causa stagger. Abaixo, o stagger do jogo (e o SBS) tomam conta.", "While the player's poise is above this fraction no hit staggers. Below it the vanilla stagger (and SBS) take over.", 0.0, 1.0, 0.05, 0.5)
	AddSetting(1, 0, "Poise", "LevelBonus", "Bonus de poise por nivel", "Poise bonus per level", "Poise maximo extra por nivel do personagem (antes da escala).", "Extra max poise per character level (before the scale).", 0.0, 10.0, 0.1, 1.5)
	AddSetting(1, 0, "Damage", "AttackerLevelMult", "Dano de poise por nivel do atacante", "Poise damage per attacker level", "Dano de poise extra por nivel do atacante.", "Extra poise damage per attacker level.", 0.0, 3.0, 0.05, 0.35)
	AddSetting(1, 0, "Damage", "CreatureDamageMult", "Dano de poise/postura de criaturas (x)", "Creature poise/posture damage (x)", "Multiplicador do dano de poise e postura de criaturas (aranhas, lobos...).", "Multiplier of poise and posture damage from creatures (spiders, wolves...).", 0.1, 2.0, 0.05, 0.55)
	AddSetting(1, 0, "Damage", "GiantDamageMult", "Dano de poise/postura de gigantes (x)", "Giant poise/posture damage (x)", "Multiplicador do dano de poise e postura de gigantes e criaturas enormes.", "Multiplier of poise and posture damage from giants and huge creatures.", 0.1, 2.0, 0.05, 0.40)
	AddSetting(1, 0, "Damage", "BlockedMultNpc", "Poise do NPC ao bloquear (x)", "NPC poise when blocking (x)", "Fracao do dano de poise que um golpe bloqueado causa a um NPC.", "Fraction of poise damage a blocked hit causes to an NPC.", 0.0, 1.0, 0.01, 0.30)
	AddSetting(2, 0, "Posture", "PlayerBrokenSeconds", "Postura quebrada (jogador): segundos expostos", "Broken posture (player): seconds exposed", "Tempo em que o jogador fica exposto: leva mais dano, estamina a 0 e nao bloqueia.", "How long the player stays exposed: takes more damage, stamina 0, cannot block.", 0.0, 10.0, 0.5, 4.0)
	AddSetting(2, 0, "Posture", "PlayerBrokenDamageMult", "Postura quebrada (jogador): dano recebido (x)", "Broken posture (player): damage taken (x)", "Multiplicador do dano recebido enquanto exposto.", "Damage taken multiplier while exposed.", 1.0, 5.0, 0.1, 2.0)
	AddSetting(2, 0, "Posture", "BlockedMultNpc", "Postura do NPC ao bloquear (x)", "NPC posture when blocking (x)", "Fracao do dano de postura de um golpe bloqueado num NPC.", "Fraction of posture damage of a blocked hit on an NPC.", 0.0, 1.0, 0.01, 0.40)
	AddSetting(5, 0, "NpcStamina", "SwingPercent", "NPC: custo do golpe (% da estamina)", "NPC: swing cost (% of stamina)", "Percentagem da estamina maxima do NPC por golpe de referencia.", "Percent of the NPC's max stamina per reference swing.", 0.0, 40.0, 0.25, 14.0)
	AddSetting(5, 0, "NpcStamina", "BlockPercent", "NPC: custo do bloqueio (% da estamina)", "NPC: block cost (% of stamina)", "Percentagem da estamina maxima do NPC por golpe bloqueado.", "Percent of the NPC's max stamina per blocked hit.", 0.0, 50.0, 1.0, 14.0)
	AddSetting(5, 0, "NpcStamina", "PowerMult", "NPC: golpe forte (x o golpe normal)", "NPC: power attack (x normal swing)", "Custo do golpe forte de NPC com arma, em multiplos do golpe normal.", "Cost of a weapon NPC's power attack, as a multiple of the normal swing.", 1.0, 4.0, 0.1, 2.0)
	AddSetting(5, 0, "NpcStamina", "BashMult", "NPC: bash (x o golpe normal)", "NPC: bash (x normal swing)", "Custo do bash de NPC com arma, em multiplos do golpe normal (pago quando acerta).", "Cost of a weapon NPC's bash, as a multiple of the normal swing (paid when it hits).", 1.0, 3.0, 0.1, 1.5)
	AddSetting(5, 0, "NpcStamina", "CreatureSwingPercent", "Criaturas e gigantes: golpe normal (%)", "Creatures and giants: normal attack (%)", "Percentagem da estamina maxima por ataque normal. Vale para criaturas sem arma e para gigantes (mesmo com clava).", "Percent of max stamina per normal attack. Applies to unarmed creatures and giants (even with a club).", 0.0, 80.0, 1.0, 25.0)
	AddSetting(5, 0, "NpcStamina", "CreaturePowerPercent", "Criaturas e gigantes: golpe forte (%)", "Creatures and giants: power attack (%)", "Percentagem da estamina maxima por ataque forte.", "Percent of max stamina per power attack.", 0.0, 100.0, 1.0, 45.0)
	AddSetting(5, 0, "NpcStamina", "CreatureRegenPauseMs", "Criaturas e gigantes: pausa da regeneracao (ms)", "Creatures and giants: regen pause (ms)", "Depois de atacar ou bloquear, a estamina deles nao regenera durante este tempo. 0 = regeneracao normal. Humanos nao sao afetados.", "After attacking or blocking their stamina does not regenerate for this long. 0 = normal regen. Humans are not affected.", 0.0, 5000.0, 100.0, 1500.0)
	AddSetting(5, 0, "NpcStamina", "CreatureRegenPercent", "Criaturas e gigantes: regeneracao depois da pausa (%/s)", "Creatures and giants: regen after the pause (%/s)", "Depois da pausa regeneram so esta percentagem da estamina maxima por segundo (a DLL segura o motor). 0 = nao regeneram em combate.", "After the pause they regenerate only this percent of max stamina per second (the DLL holds the engine back). 0 = no regen during combat.", 0.0, 50.0, 0.5, 5.0)
	AddSetting(1, 0, "Damage", "BlockedMult", "Poise gasto ao bloquear (x)", "Poise spent when blocking (x)", "Fracao do dano de poise que um golpe bloqueado causa.", "Fraction of poise damage a blocked hit causes.", 0.0, 1.0, 0.01, 0.15)
	AddSetting(2, 1, "Interruptores", "Posture", "Postura ligada", "Posture enabled", "Liga a barra de postura (separada da estamina). Quando enche: BleedOut.", "Enables the posture bar (separate from stamina). When it fills: BleedOut.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(2, 0, "Posture", "Difficulty", "DIFICULDADE da postura", "Posture DIFFICULTY", "1.0 normal. 2.0 = a postura aguenta o dobro. 0.5 = quebra com metade.", "1.0 normal. 2.0 = posture lasts twice as long. 0.5 = breaks with half.", 0.2, 10.0, 0.1, 1.0)
	AddSetting(2, 0, "Posture", "ScalePlayer", "Postura - jogador (escala)", "Posture - player (scale)", "Tamanho da barra de postura do jogador.", "Size of the player's posture bar.", 1.0, 20.0, 0.5, 5.0)
	AddSetting(2, 0, "Posture", "ScaleNPC", "Postura - NPCs (escala)", "Posture - NPCs (scale)", "Tamanho da barra de postura dos NPCs.", "Size of the NPCs' posture bar.", 1.0, 20.0, 0.5, 5.0)
	AddSetting(2, 0, "Posture", "DamageMult", "Dano de postura (x)", "Posture damage (x)", "Quanto cada golpe enche a postura.", "How much each hit fills posture.", 0.1, 5.0, 0.1, 1.0)
	AddSetting(2, 0, "Posture", "BlockedMult", "Postura gasta ao bloquear (x)", "Posture spent when blocking (x)", "Fracao do dano de postura de um golpe bloqueado.", "Fraction of posture damage of a blocked hit.", 0.0, 1.0, 0.01, 0.12)
	AddSetting(2, 0, "Posture", "RegenSeconds", "Regeneracao da postura (s)", "Posture regeneration (s)", "Segundos para a postura baixar de cheia a zero.", "Seconds for posture to drop from full to zero.", 10.0, 300.0, 5.0, 60.0)
	AddSetting(2, 0, "Posture", "LowHealthBonus", "Bonus com vida baixa", "Low health bonus", "Com a vida baixa a postura enche mais depressa. 0 = desligado.", "With low health posture fills faster. 0 = off.", 0.0, 3.0, 0.1, 1.0)
	AddSetting(2, 0, "Posture", "BleedOutSeconds", "Duracao do BleedOut (s)", "BleedOut duration (s)", "Tempo ajoelhado quando a postura quebra.", "Time kneeling when posture breaks.", 1.0, 15.0, 0.5, 4.0)
	AddSetting(2, 1, "Posture", "PlayerBleedReaction", "Postura quebrada do jogador: ajoelha", "Player posture break: kneel", "Ligado = quando a postura do jogador quebra, ele ajoelha (BleedOut) sem controlo durante o tempo do BleedOut. Desligado = so o stagger grande.", "On = when the player posture breaks, the player kneels (BleedOut) without control for the BleedOut time. Off = large stagger only.", 0.0, 1.0, 1.0, 0.0)
	AddSetting(2, 0, "Posture", "BleedOutImmuneSeconds", "Imunidade apos BleedOut (s)", "Immunity after BleedOut (s)", "Tempo sem poder voltar a quebrar depois de levantar.", "Time you cannot break again after getting up.", 0.0, 15.0, 0.5, 5.0)
	AddSetting(4, 1, "Interruptores", "Exhaustion", "Exaustao ligada", "Exhaustion enabled", "Estamina a zero: sem regeneracao por um tempo; quem continua a bater cambaleia (auto-stagger). Sem penalidade de velocidade.", "Stamina at zero: no regeneration for a while; keep swinging and you stumble (auto-stagger). No speed penalty.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(4, 0, "Exhaustion", "Seconds", "Exaustao: duracao minima (s)", "Exhaustion: minimum duration (s)", "Tempo minimo sem regenerar estamina.", "Minimum time without stamina regeneration.", 1.0, 10.0, 0.5, 2.0)
	AddSetting(4, 0, "Exhaustion", "BlockedDamageMult", "Exaustao: dano que passa o bloqueio (x)", "Exhaustion: damage through the block (x)", "Exausto, o bloqueio absorve menos: o dano que passa multiplica por isto (1 = sem efeito).", "While exhausted the block absorbs less: damage that gets through is multiplied by this (1 = no effect).", 1.0, 4.0, 0.1, 1.8)
	AddSetting(4, 0, "Exhaustion", "AttackDamageMult", "Exaustao: dano que o jogador causa (x)", "Exhaustion: damage the player deals (x)", "0.4 = o jogador exausto causa 40% do dano (-60%).", "0.4 = the exhausted player deals 40% damage (-60%).", 0.1, 1.0, 0.05, 0.4)
	AddSetting(4, 0, "Exhaustion", "AttackPoiseMult", "Exaustao: poise/postura que causa (x)", "Exhaustion: poise/posture dealt (x)", "Multiplica o dano de poise e postura que o jogador exausto causa.", "Multiplies the poise and posture damage the exhausted player deals.", 0.0, 1.0, 0.05, 0.5)
	AddSetting(4, 0, "Exhaustion", "SelfPoiseLightPercent", "Exaustao: poise perdido por golpe leve (%)", "Exhaustion: poise lost per light swing (%)", "Cada golpe leve exausto gasta esta % do poise maximo do jogador. A 0 ele cambaleia (auto-stagger). Facil 20 / Normal 25 / Dificil 35.", "Each exhausted light swing costs this % of the player's max poise. At 0 he stumbles back (auto-stagger). Easy 20 / Normal 25 / Hard 35.", 0.0, 50.0, 1.0, 25.0)
	AddSetting(4, 0, "Exhaustion", "SelfPoiseHeavyPercent", "Exaustao: poise perdido por golpe forte (%)", "Exhaustion: poise lost per heavy swing (%)", "Idem para golpes fortes. Facil 25 / Normal 30 / Dificil 50.", "Same for heavy swings. Easy 25 / Normal 30 / Hard 50.", 0.0, 80.0, 1.0, 30.0)
	AddSetting(4, 0, "Exhaustion", "PoiseDamageMult", "Exaustao: dano de poise/postura (x)", "Exhaustion: poise/posture damage (x)", "Quem esta exausto leva mais dano de poise e postura.", "Whoever is exhausted takes more poise and posture damage.", 1.0, 3.0, 0.1, 1.5)
	AddSetting(4, 0, "Exhaustion", "RecoverStamina", "Exaustao: estamina recuperada no fim", "Exhaustion: stamina recovered at the end", "Estamina que o jogador recupera quando a exaustao acaba.", "Stamina the player gets back when exhaustion ends.", 0.0, 200.0, 5.0, 50.0)
	AddSetting(4, 0, "Exhaustion", "StopSeconds", "Exaustao: parar para recuperar (s)", "Exhaustion: stop to recover (s)", "Segundos sem atacar para receber a estamina de volta. Quem insiste em bater nao recupera.", "Seconds without swinging to get the stamina back. Keep swinging and you do not recover.", 0.0, 5.0, 0.1, 1.5)
	AddSetting(4, 1, "Exhaustion", "ReenterOnSwing", "Exaustao: reentrar se continuar a bater", "Exhaustion: re-enter if you keep swinging", "O cooldown nao impede nova exaustao enquanto voce continua a bater.", "The cooldown does not stop a new exhaustion while you keep swinging.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(4, 0, "Exhaustion", "NpcStaminaFloorPercent", "NPC: piso de estamina (%)", "NPC: stamina floor (%)", "O dreno de estamina do mod nao leva o NPC abaixo disto (evita que recuem/fujam). Ao chegar la entra em exaustao. 0 = sem piso.", "The mods stamina drain never takes an NPC below this (stops them retreating/fleeing). At the floor it gets exhausted. 0 = no floor.", 0.0, 60.0, 5.0, 25.0)
	AddSetting(4, 0, "Exhaustion", "CooldownSeconds", "Recarga da exaustao (s)", "Exhaustion cooldown (s)", "Tempo minimo entre duas exaustoes.", "Minimum time between two exhaustions.", 0.0, 30.0, 1.0, 8.0)
	AddSetting(4, 1, "Interruptores", "ExhaustionNPCs", "Exaustao nos NPCs", "Exhaustion on NPCs", "NPCs sem estamina levam stagger pesado.", "NPCs with no stamina get a heavy stagger.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(5, 1, "Interruptores", "Stamina", "Custo de estamina por golpe", "Stamina cost per swing", "Liga o custo de estamina por golpe e a influencia da armadura.", "Enables stamina cost per swing and armor influence.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(5, 0, "Stamina", "CombatRegenPercent", "Regeneracao em combate (%)", "Combat regeneration (%)", "Velocidade da regeneracao de estamina em combate, em % da normal.", "Stamina regeneration speed in combat, in % of normal.", 50.0, 400.0, 10.0, 150.0)
	AddSetting(5, 0, "Stamina", "CombatRegenDelayMs", "Pausa depois de bater (ms)", "Pause after attacking (ms)", "Sem regenerar durante este tempo depois de um golpe (so em combate).", "No regeneration for this long after a swing (combat only).", 0.0, 3000.0, 50.0, 600.0)
	AddSetting(5, 0, "Stamina", "CombatRegenBlockFactor", "Regeneracao a bloquear (x)", "Regeneration while blocking (x)", "Multiplicador da regeneracao enquanto seguras o bloqueio.", "Regeneration multiplier while holding block.", 0.0, 1.0, 0.05, 0.4)
	AddSetting(7, 1, "Stagger", "LightEnabled", "Stagger leve ligado", "Light stagger enabled", "Golpe normal sem bloquear da stagger leve.", "A normal unblocked hit causes a light stagger.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(7, 1, "Stagger", "LightPlayer", "Stagger leve no jogador", "Light stagger on player", "Desligado = o jogador nao e travado por golpes leves.", "Off = the player is not locked by light hits.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(7, 0, "Stagger", "LightCooldownMs", "Espaco do stagger leve - NPCs (ms)", "Light stagger spacing - NPCs (ms)", "Tempo minimo entre dois staggers leves.", "Minimum time between two light staggers.", 100.0, 3000.0, 100.0, 700.0)
	AddSetting(7, 0, "Stagger", "PlayerHeavyMagnitude", "Cambalear do jogador (magnitude)", "Player stumble (magnitude)", "Forca do cambalear para tras quando o poise ou a postura do jogador quebra. Sem queda nem bleedout.", "Strength of the backward stumble when the player's poise or posture breaks. No knockdown or bleedout.", 0.1, 10.0, 0.1, 1.0)
	AddSetting(7, 0, "Stagger", "PlayerImmuneAfterSeconds", "Imunidade do jogador apos stagger (s)", "Player immunity after stagger (s)", "Depois de levares um stagger do jogo, ficas este tempo sem o levar de novo (para bloquear ou esquivar). 0 = desligado. Staggers pesados do mod passam sempre.", "After the game staggers you, you cannot be staggered again for this long (to block or dodge). 0 = off. The mod heavy staggers always go through.", 0.0, 5.0, 0.1, 1.5)
	AddSetting(7, 1, "Stagger", "Model", "Usar Stagger Lock Behaviour (SLB)", "Use Stagger Lock Behaviour (SLB)", "Ligado: o stagger usa os 4 niveis e a direcao do SLB (magnitude e direcao, sem empurrar). Desligado: o stagger simples do jogo. Precisa do SLB instalado. Gigantes, Draugr, Falmer e wraiths ficam limitados a leve/medio (nao caem).", "On: stagger uses the SLB's 4 levels and direction (magnitude and direction, no push). Off: plain vanilla stagger. Needs SLB installed. Giants, draugr, falmer and wraiths are capped to light/medium (no falls).", 0.0, 1.0, 1.0, 1.0)
	AddSetting(7, 1, "Stagger", "MediumOnPowerAttack", "Stagger medio em golpe forte", "Medium stagger on power attack", "Golpe forte ou de escudo sem bloquear da stagger medio.", "An unblocked power attack or bash causes a medium stagger.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(7, 0, "BigCreatures", "GiantMassMin", "Massa minima de gigante", "Giant minimum mass", "Massa da raca a partir da qual conta como gigante.", "Race mass from which it counts as giant.", 1.0, 10.0, 0.5, 3.0)
	AddSetting(8, 0, "Stamina", "TypeMult0", "Custo: Punhos (x)", "Cost: Fists (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 0.6)
	AddSetting(8, 0, "Stamina", "TypeMult1", "Custo: Espada 1 mao (x)", "Cost: 1H Sword (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 1.0)
	AddSetting(8, 0, "Stamina", "TypeMult2", "Custo: Adaga (x)", "Cost: Dagger (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 0.6)
	AddSetting(8, 0, "Stamina", "TypeMult3", "Custo: Machado 1 mao (x)", "Cost: 1H Axe (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 1.2)
	AddSetting(8, 0, "Stamina", "TypeMult4", "Custo: Maca 1 mao (x)", "Cost: 1H Mace (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 1.3)
	AddSetting(8, 0, "Stamina", "TypeMult5", "Custo: Espada 2 maos (x)", "Cost: 2H Sword (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 1.6)
	AddSetting(8, 0, "Stamina", "TypeMult6", "Custo: Machado/Martelo 2 maos (x)", "Cost: 2H Axe/Hammer (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 1.8)
	AddSetting(8, 0, "Stamina", "TypeMult7", "Custo: Arco (x)", "Cost: Bow (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 0.8)
	AddSetting(8, 0, "Stamina", "TypeMult8", "Custo: Cajado (x)", "Cost: Staff (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 0.6)
	AddSetting(8, 0, "Stamina", "TypeMult9", "Custo: Feitico (x)", "Cost: Spell (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 0.0)
	AddSetting(8, 0, "Stamina", "TypeMult10", "Custo: Escudo (x)", "Cost: Shield (x)", "Multiplicador do custo de estamina para este tipo de arma.", "Stamina cost multiplier for this weapon type.", 0.0, 4.0, 0.1, 1.0)
	AddSetting(10, 0, "Interruptores", "TrueHUD", "Barra do TrueHUD", "TrueHUD bar", "0 = desativado, 1 = postura (a descer), 2 = poise. Desativar exige reiniciar o jogo.", "0 = off, 1 = posture (decreasing), 2 = poise. Turning off needs a game restart.", 0.0, 2.0, 1.0, 1.0)
	AddSetting(10, 0, "TrueHUD", "PoiseWarnFraction", "Aviso de poise baixo (fracao)", "Low poise warning (fraction)", "A barra pisca quando o poise desce abaixo disto. 0 = desligado.", "The bar flashes when poise drops below this. 0 = off.", 0.0, 0.8, 0.05, 0.3)
	AddSetting(10, 1, "TrueHUD", "FlashOnBreak", "Barra pisca ao quebrar", "Bar flashes on break", "", "", 0.0, 1.0, 1.0, 1.0)
	AddSetting(11, 1, "Interruptores", "Player", "Poise e postura no jogador", "Poise and posture on player", "", "", 0.0, 1.0, 1.0, 1.0)
	AddSetting(11, 1, "Interruptores", "NPCs", "Poise e postura nos NPCs", "Poise and posture on NPCs", "", "", 0.0, 1.0, 1.0, 1.0)
	AddSetting(14, 1, "Interruptores", "ExtraLives", "Vidas extra ligadas", "Extra lives enabled", "Quando morreres, usas uma vida extra se tiveres alguma. Enchem ao dormir numa cama.", "When you would die, an extra life is used if you have one. They refill when you sleep in a bed.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(14, 0, "Lives", "Level2", "Nivel da 2a vida", "Level of the 2nd life", "Nivel do jogador para desbloquear a segunda vida.", "Player level to unlock the second life.", 1.0, 81.0, 1.0, 30.0)
	AddSetting(14, 0, "Lives", "Level3", "Nivel da 3a vida", "Level of the 3rd life", "Nivel do jogador para desbloquear a terceira vida.", "Player level to unlock the third life.", 1.0, 81.0, 1.0, 60.0)
	AddSetting(14, 0, "Lives", "HealthPercent", "Vida ao voltar (%)", "Health on return (%)", "Percentagem da vida maxima com que voltas.", "Percent of max health you return with.", 10.0, 100.0, 5.0, 50.0)
	AddSetting(14, 0, "Lives", "GoldLossPercent", "Ouro perdido por morte (%)", "Gold lost per death (%)", "Percentagem do ouro que perdes ao usar uma vida. Sem ouro, nao perdes nada.", "Percent of your gold lost when a life is used. No gold, nothing lost.", 0.0, 50.0, 1.0, 25.0)
	AddSetting(14, 0, "Lives", "InvulnSeconds", "Invulnerabilidade apos voltar (s)", "Invulnerability after return (s)", "Segundos sem levar dano depois de usares uma vida.", "Seconds without damage after a life is used.", 0.0, 10.0, 0.5, 3.0)
	AddSetting(16, 1, "Interruptores", "Bosses", "Bosses com 2 vidas", "Bosses with 2 lives", "NPC unico de nivel alto: ao gastar a 1a vida cai em bleedout e volta com a vida cheia.", "High-level unique NPC: when the 1st life ends it goes into bleedout and returns with full health.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(16, 0, "Bosses", "LevelMargin", "Bosses: niveis acima do jogador", "Bosses: levels above player", "Inimigo com este numero de niveis acima do teu (ou mais) vira boss.", "An enemy this many levels above yours (or more) becomes a boss.", 3.0, 20.0, 1.0, 7.0)
	AddSetting(16, 0, "Bosses", "PoiseMult", "Bosses: poise (x)", "Bosses: poise (x)", "Multiplicador do poise dos bosses.", "Poise multiplier for bosses.", 0.5, 4.0, 0.1, 1.5)
	AddSetting(16, 0, "Bosses", "PostureMult", "Bosses: postura (x)", "Bosses: posture (x)", "Multiplicador da postura dos bosses.", "Posture multiplier for bosses.", 0.5, 4.0, 0.1, 1.5)
	AddSetting(16, 0, "BigCreatures", "PoiseMult", "Gigantes/dragoes: poise (x)", "Giants/dragons: poise (x)", "Multiplicador do poise das criaturas grandes (massa alta).", "Poise multiplier for large creatures (high mass).", 0.5, 4.0, 0.1, 1.5)
	AddSetting(16, 0, "BigCreatures", "RageDurationMult", "Gigantes/dragoes: duracao da furia (x)", "Giants/dragons: rage duration (x)", "Multiplica a duracao da furia das criaturas grandes. Nao aumenta o dano que levam.", "Multiplies rage duration of large creatures. Does not increase damage they take.", 1.0, 3.0, 0.1, 1.5)
	AddSetting(16, 0, "BigCreatures", "PostureMult", "Gigantes/dragoes: postura (x)", "Giants/dragons: posture (x)", "Multiplicador da postura das criaturas grandes.", "Posture multiplier for large creatures.", 0.5, 4.0, 0.1, 1.5)
	AddSetting(16, 1, "Interruptores", "Perilous", "Ataque perigoso (bosses/gigantes)", "Perilous attack (bosses/giants)", "Aviso (simbolo) e ataque que ignora o bloqueio: esquiva ou faz parry. O parry da muita postura ao atacante.", "Warning (symbol) and an attack that ignores block: dodge or parry. A parry deals big posture damage to the attacker.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(16, 0, "Perilous", "ChancePercent", "Ataque perigoso: chance (%)", "Perilous: chance (%)", "Probabilidade de um ataque de boss/gigante ser perigoso.", "Chance that a boss/giant attack is perilous.", 0.0, 100.0, 5.0, 25.0)
	AddSetting(16, 0, "Perilous", "ParryPosture", "Ataque perigoso: postura no parry", "Perilous: parry posture", "Postura extra (fracao do maximo) que o atacante leva se fizeres parry.", "Extra posture (fraction of max) the attacker takes if you parry.", 0.1, 1.0, 0.05, 0.5)
	AddSetting(19, 1, "Interruptores", "Deflect", "Deflexao de magia", "Magic deflect", "Depois de um parry numa magia, enquanto seguras o bloqueio a magia e devolvida ao conjurador.", "After parrying a spell, while you hold block the spell is reflected to the caster.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(19, 0, "Magic", "DotPoiseMult", "Magia continua: poise/postura (x)", "Continuous magic: poise/posture (x)", "Fracao do poise/postura de magia continua (Chamas...). O golpe conta no maximo 1 vez por segundo.", "Fraction of poise/posture from continuous magic (Flames...). Counts at most once per second.", 0.0, 1.0, 0.05, 0.5)
	AddSetting(20, 1, "Safety", "ControlsWatchdog", "Vigia de controles (log)", "Controls watchdog (log)", "Regista no log quando algum controle do jogador (menu, movimento, etc.) fica bloqueado. Ajuda a achar o mod que impede de salvar.", "Logs when a player control (menu, movement, etc.) gets blocked. Helps find the mod that stops saving.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(20, 1, "Safety", "AutoFix", "Reativar controles presos (automatico)", "Auto re-enable stuck controls", "Se os controles ficarem bloqueados depois do combate (e fora de menus), o mod tenta reativa-los. Pode interferir em cenas de missoes.", "If controls stay blocked after combat (outside menus) the mod tries to re-enable them. May interfere with quest scenes.", 0.0, 1.0, 1.0, 0.0)
	AddSetting(20, 0, "Performance", "Mode", "Modo de desempenho (0 normal, 1 leve, 2 minimo)", "Performance mode (0 normal, 1 light, 2 minimal)", "Leve: sem log de depuracao, ciclos mais lentos. Minimo: tambem sem as nossas barras no HUD. Reinicie o jogo para aplicar tudo.", "Light: no debug log, slower loops. Minimal: also no own HUD bars. Restart the game to apply everything.", 0.0, 2.0, 1.0, 0.0)
	AddSetting(25, 2, "Execution", "Style", "Estilo de execucao", "Execution style", "Vanilla/VioLens: o jogo e o VioLens decidem a execucao pela vida do alvo, sem nenhum efeito nem som do mod. Vanilla/VioLens + animacao de script: o mesmo, com a animacao pareada de script feita pela DLL. Kokusen: animacao pareada propria. A tecla E funciona em todos.", "Vanilla/VioLens: the game and VioLens decide the execution from the target's health, with no effect or sound from the mod. Vanilla/VioLens + script animation: the same, with the paired script animation done by the DLL. Kokusen: our own paired animation. The E key works in all of them.", 0.0, 2.0, 1.0, 0.0)
	AddSetting(25, 1, "Interruptores", "ExecuteKey", "Executar com a tecla Ativar (E)", "Execute with the Activate key (E)", "Ligado: com um alvo de postura quebrada ao pe de ti, premir E executa-o (animacao pareada; script em gigantes). Serve quando o golpe seguinte nao o executou. Sem alvo quebrado, o E funciona como sempre.", "On: with a posture-broken target near you, pressing E executes it (paired animation; script animation on giants). Use it when the next hit did not execute. With no broken target, E works as usual.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(25, 0, "Execution", "KeyRange", "Alcance da tecla de execucao", "Execute key reach", "Distancia maxima do alvo para a tecla E executar (70 = cerca de 1 metro).", "Maximum distance to the target for the E key to execute (70 = about 1 meter).", 50.0, 600.0, 10.0, 250.0)
	AddSetting(25, 1, "Execution", "KillBigCreatures", "Executar gigantes/dragoes", "Execute giants/dragons", "Ligado: gigantes, chefes e dragoes tambem levam a execucao letal. Desligado: nao levam execucao letal (so o script, nos modos que o tem).", "On: giants, bosses and dragons also get the lethal execution. Off: no lethal execution for them (script only, in the modes that have it).", 0.0, 1.0, 1.0, 0.0)
	AddSetting(25, 1, "Execution", "MeleeOnly", "Executar so com golpe corpo a corpo", "Execute only on melee hits", "Flechas e bestas nunca executam.", "Arrows and crossbow bolts never execute.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(25, 0, "Execution", "Chance", "Chance de execucao (%)", "Execution chance (%)", "Chance de executar a cada golpe normal num alvo em bleedout.", "Chance to execute on each normal hit on a bleeding-out target.", 0.0, 100.0, 5.0, 100.0)
	AddSetting(25, 0, "Execution", "PowerAttackChance", "Chance com ataque de poder (%)", "Power attack chance (%)", "Chance de executar com um ataque de poder.", "Chance to execute with a power attack.", 0.0, 100.0, 5.0, 100.0)
	AddSetting(12, 0, "Resist", "BlockMax", "Bloqueio: teto de dano absorvido", "Block: max damage absorbed", "Fracao maxima do dano que o bloqueio absorve (jogo: 0.80). Com 1.00 e a base do escudo em 1.0, bloqueias o dano todo. Aplicado pela DLL.", "Maximum fraction of damage blocking absorbs (game: 0.80). At 1.00 with shield base 1.0 you block all damage. Applied by the DLL.", 0.5, 1.0, 0.05, 0.8)
	AddSetting(12, 1, "Interruptores", "BlockDrain", "Bloqueio gasta estamina do atacante", "Block drains attacker stamina", "Bloqueio normal (sem parry) gasta estamina do atacante. Sem stagger.", "Normal block (no parry) drains the attacker's stamina. No stagger.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(12, 0, "Block", "AttackerStamina", "Estamina do atacante por golpe", "Attacker stamina per hit", "Estamina que o atacante perde por golpe bloqueado.", "Stamina the attacker loses per blocked hit.", 0.0, 60.0, 1.0, 10.0)
	; ---- v0.24 rows ----
	AddSetting(5, 0, "Stamina", "SwingBase", "Custo base por golpe", "Base cost per swing", "Custo fixo de cada golpe, antes do peso.", "Fixed cost of each swing before weight.", 0.0, 20.0, 0.25, 5.0)
	AddSetting(5, 0, "Stamina", "SwingPerWeight", "Custo por peso da arma", "Cost per weapon weight", "Custo extra por unidade de peso da arma.", "Extra cost per unit of weapon weight.", 0.0, 3.0, 0.05, 0.75)
	AddSetting(5, 0, "Stamina", "PowerMult", "Golpe forte: custo (x)", "Power attack: cost (x)", "Multiplicador do custo de estamina do golpe forte, depois vem o peso da arma. Facil 1.15 / Normal 1.40 / Dificil 1.70.", "Power attack stamina cost multiplier, then the weapon weight applies. Easy 1.15 / Normal 1.40 / Hard 1.70.", 1.0, 4.0, 0.05, 1.4)
	AddSetting(5, 0, "Stamina", "BashWeightMult", "Bash de escudo (x peso)", "Shield bash (x shield weight)", "Multiplicador do custo do bash, sobre o peso do escudo.", "Bash cost multiplier on shield weight.", 0.0, 4.0, 0.05, 1.35)
	AddSetting(5, 0, "Stamina", "BlockCostFactor", "Custo do bloqueio (x dano)", "Block cost (x damage)", "Fracao do dano bloqueado que vira custo de estamina.", "Fraction of blocked damage paid in stamina.", 0.0, 1.0, 0.01, 0.28)
	AddSetting(5, 0, "Stamina", "BlockCostShieldMult", "Custo do bloqueio com escudo (x)", "Block cost with shield (x)", "Multiplicador do custo ao bloquear com escudo.", "Block cost multiplier when using a shield.", 0.1, 1.0, 0.05, 0.6)
	AddSetting(5, 0, "Stamina", "GuardBreakPosturePercent", "Guarda quebrada: postura imediata (%)", "Guard break: immediate posture (%)", "0 = nenhuma. A guarda quebrada quebra o poise e multiplica o dano de postura durante o stagger lock; nao quebra a postura sozinha.", "Posture lost when stamina runs out while blocking.", 0.0, 100.0, 5.0, 20.0)
	AddSetting(5, 0, "Stamina", "LowZoneFraction", "Zona baixa: abaixo de (fracao)", "Low zone: below (fraction)", "Abaixo desta fracao da estamina a regeneracao piora e levas mais dano de poise.", "Below this stamina fraction regen worsens and poise damage rises.", 0.0, 0.6, 0.05, 0.25)
	AddSetting(5, 0, "Stamina", "LowZoneRegenMult", "Zona baixa: regeneracao (x)", "Low zone: regen (x)", "Multiplicador da regeneracao na zona baixa.", "Regen multiplier in the low zone.", 0.1, 1.0, 0.05, 0.7)
	AddSetting(5, 0, "Stamina", "LowZonePoiseDamageMult", "Zona baixa: dano de poise (x)", "Low zone: poise damage (x)", "Multiplicador do dano de poise na zona baixa.", "Poise damage multiplier in the low zone.", 1.0, 2.0, 0.05, 1.2)
	AddSetting(5, 0, "Stamina", "PoiseMidRegenMult", "Poise < 50%: regeneracao (x)", "Poise < 50%: regen (x)", "Regeneracao de estamina com o poise entre 50% e 25%.", "Stamina regen while poise is between 50% and 25%.", 0.1, 1.0, 0.05, 0.8)
	AddSetting(5, 0, "Stamina", "PoiseLowRegenMult", "Poise < 25%: regeneracao (x)", "Poise < 25%: regen (x)", "Regeneracao de estamina com o poise abaixo de 25%.", "Stamina regen while poise is below 25%.", 0.0, 1.0, 0.05, 0.6)
	AddSetting(21, 1, "Parry", "AttackerStagger", "Stagger no parry (atacante)", "Parry stagger (attacker)", "Ligado: o atacante leva um recuo leve quando levas parry. Desligado: sem stagger no parry; o inimigo continua a atacar e cada parry soma postura ate a quebrar.", "On: the attacker gets a light recoil when parried. Off: no stagger on parry; the enemy keeps attacking and every parry adds posture until it breaks.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(5, 0, "Parry", "DefenderStaminaRecoverFraction", "Parry devolve estamina (fracao)", "Parry returns stamina (fraction)", "Fracao da estamina maxima devolvida num parry.", "Fraction of max stamina returned by a parry.", 0.0, 1.0, 0.05, 0.30)
	AddSetting(9, 1, "Stamina", "ClassRegen", "Armadura abranda a regeneracao", "Armor slows regeneration", "Cada classe de armadura reduz a regeneracao de estamina.", "Each armor class reduces stamina regeneration.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(9, 0, "Stamina", "ClassRegenPenalty", "Penalidade por classe", "Penalty per class", "Fracao de regeneracao perdida por classe de armadura.", "Regeneration fraction lost per armor class.", 0.0, 0.3, 0.01, 0.08)
	AddSetting(4, 0, "Exhaustion", "MaxSeconds", "Exaustao: duracao maxima (s)", "Exhaustion: maximum duration (s)", "A exaustao acaba aqui mesmo que a estamina nao chegue ao alvo.", "Exhaustion ends here even if stamina has not reached the target.", 2.0, 20.0, 0.5, 7.0)
	AddSetting(4, 0, "Exhaustion", "TargetPercent", "Exaustao: estamina alvo (%)", "Exhaustion: target stamina (%)", "Depois do tempo minimo, a exaustao acaba quando a estamina chega a esta percentagem.", "After the minimum time, exhaustion ends when stamina reaches this percent.", 10.0, 100.0, 5.0, 35.0)
	AddSetting(4, 0, "Exhaustion", "RegenFactor", "Exaustao: regeneracao (x)", "Exhaustion: regen (x)", "Multiplicador da regeneracao durante a exaustao.", "Regen multiplier while exhausted.", 0.0, 1.0, 0.05, 0.7)
	AddSetting(17, 0, "StaggerLock", "SecondsNpc", "Staggerlock - NPC (s)", "Staggerlock - NPC (s)", "Segundos que um NPC fica preso apos o poise chegar a zero.", "Seconds an NPC stays locked after poise reaches zero.", 0.5, 8.0, 0.5, 3.0)
	AddSetting(17, 0, "StaggerLock", "SecondsPlayer", "Staggerlock - jogador (s)", "Staggerlock - player (s)", "Segundos que o jogador fica preso apos o poise chegar a zero.", "Seconds the player stays locked after poise reaches zero.", 0.5, 8.0, 0.5, 2.0)
	AddSetting(17, 0, "StaggerLock", "PostureMult", "Staggerlock: dano de postura (x)", "Staggerlock: posture damage (x)", "Multiplicador do dano de postura durante o staggerlock.", "Posture damage multiplier during staggerlock.", 1.0, 6.0, 0.25, 3.0)
	AddSetting(17, 0, "GuardBreak", "DamageMult", "Dano extra na quebra de guarda (x)", "Guard break extra damage (x)", "Multiplicador do dano de vida enquanto a guarda esta quebrada (staggerlock). 1.0 = sem extra.", "Health damage multiplier while the guard is broken (staggerlock). 1.0 = no extra.", 1.0, 3.0, 0.05, 1.1)
	AddSetting(17, 0, "StaggerLock", "PostureCapPercent", "Limite de postura por golpe no lock (%)", "Posture per hit cap in lock (%)", "Maximo de postura (em % da barra) que um unico golpe pode somar durante o staggerlock. Evita quebrar a postura de uma vez.", "Max posture (in % of the bar) a single hit can add during staggerlock. Stops one hit from breaking posture.", 0.0, 50.0, 1.0, 15.0)
	AddSetting(17, 0, "Stagger", "LightCooldownPlayerMs", "Stagger leve - jogador: intervalo (ms)", "Light stagger - player: spacing (ms)", "Intervalo minimo entre staggers leves no jogador.", "Minimum spacing between light staggers on the player.", 300.0, 5000.0, 100.0, 1500.0)
	AddSetting(19, 0, "Magic", "DeflectCostWeapon", "Deflexao: custo de magia - arma", "Deflect: magicka cost - weapon", "Magicka por ponto de dano defletido com arma.", "Magicka per point of damage deflected with a weapon.", 0.0, 2.0, 0.05, 0.6)
	AddSetting(19, 0, "Magic", "DeflectCostShield", "Deflexao: custo de magia - escudo", "Deflect: magicka cost - shield", "Magicka por ponto de dano defletido com escudo.", "Magicka per point of damage deflected with a shield.", 0.0, 2.0, 0.05, 0.4)
	AddSetting(19, 0, "Magic", "DeflectReturnWeapon", "Deflexao: devolvido - arma", "Deflect: returned - weapon", "Fracao do dano defletido devolvida ao atacante (arma).", "Fraction of deflected damage returned to the attacker (weapon).", 0.0, 2.0, 0.05, 0.7)
	; ---- v0.29.16 ----
	AddSetting(21, 1, "Stagger", "Behavior", "Stagger Behavior (POISE)", "Stagger Behavior (POISE)", "Ligado: o stagger usa as animacoes poise_* do Nemesis (pequeno, medio, grande, enorme; o jogador usa o pequeno). Criaturas sem essas animacoes usam o stagger do jogo. Precisa do behavior NahIDWin (Nemesis).", "On: stagger uses the Nemesis poise_* animations (small, medium, large, largest; the player uses small). Creatures without them use the game stagger. Needs the NahIDWin behavior (Nemesis).", 0.0, 1.0, 1.0, 1.0)
	AddSetting(21, 1, "Block", "ResendAfterStagger", "Bloqueio volta apos stagger", "Block re-arms after stagger", "Se o stagger acaba com o botao do bloqueio ainda premido, o mod reenvia o bloqueio (evita o M2 preso).", "If a stagger ends while the block button is still held, the mod re-sends the block (fixes stuck M2).", 0.0, 1.0, 1.0, 1.0)
	AddSetting(1, 0, "Poise", "ClassMult1", "Poise: roupa / sem armadura (x)", "Poise: cloth / no armor (x)", "Multiplica o poise maximo de quem usa roupa ou nao tem armadura (magos, Draugr).", "Multiplies max poise of cloth wearers or unarmored actors (mages, draugr).", 0.5, 5.0, 0.05, 2.2)
	AddSetting(1, 0, "Poise", "ClassMult2", "Poise: armadura leve/media (x)", "Poise: light/medium armor (x)", "Multiplica o poise maximo da armadura leve e media.", "Multiplies max poise of light and medium armor.", 0.5, 5.0, 0.05, 1.5)
	AddSetting(1, 0, "Poise", "ClassMult3", "Poise: armadura pesada (x)", "Poise: heavy armor (x)", "Multiplica o poise maximo da armadura pesada.", "Multiplies max poise of heavy armor.", 0.5, 5.0, 0.05, 1.35)
	AddSetting(1, 0, "PoiseRace", "Orc", "Poise: orcs (x)", "Poise: orcs (x)", "Multiplicador extra do poise de orcs (raca com nome Orc/Orsimer). 1.0 = sem bonus.", "Extra poise multiplier for orcs (race named Orc/Orsimer). 1.0 = no bonus.", 1.0, 3.0, 0.05, 1.3)
	AddSetting(1, 1, "Interruptores", "PoiseReduction", "Poise reduz o dano de vida", "Poise reduces health damage", "Quanto mais poise resta, menos dano de vida passa (depende da classe da armadura). Poise ou postura quebrados = sem reducao.", "The more poise is left the less health damage gets through (depends on armor class). Broken poise or posture = no reduction.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(1, 0, "PoiseReduction", "Class1", "Reducao: roupa (max)", "Reduction: cloth (max)", "Reducao maxima de dano com o poise cheio (0.35 = 35%).", "Maximum damage reduction at full poise (0.35 = 35%).", 0.0, 0.85, 0.05, 0.35)
	AddSetting(1, 0, "PoiseReduction", "Class2", "Reducao: leve/media (max)", "Reduction: light/medium (max)", "Reducao maxima de dano com o poise cheio.", "Maximum damage reduction at full poise.", 0.0, 0.85, 0.05, 0.50)
	AddSetting(1, 0, "PoiseReduction", "Class3", "Reducao: pesada (max)", "Reduction: heavy (max)", "Reducao maxima de dano com o poise cheio.", "Maximum damage reduction at full poise.", 0.0, 0.85, 0.05, 0.65)
	AddSetting(1, 0, "PoiseReduction", "NpcScale", "Reducao nos NPCs (x)", "Reduction on NPCs (x)", "Multiplica a reducao nos NPCs. 0 = sem reducao neles.", "Scales the reduction on NPCs. 0 = none for them.", 0.0, 2.0, 0.05, 1.0)
	AddSetting(1, 0, "PoiseReduction", "PlayerScale", "Reducao no jogador (x)", "Reduction on player (x)", "Multiplica a reducao no jogador. 0 = sem reducao nele.", "Scales the reduction on the player. 0 = none for him.", 0.0, 2.0, 0.05, 1.0)
	AddSetting(22, 1, "Interruptores", "Kocho", "Kocho (combo do jogador)", "Kocho (player combo)", "Cada golpe que acerta dentro da janela sobe um nivel do combo: quanto mais alto, mais dano de poise, de postura e de arma, ate um teto. Perde-se com o tempo ou ao levar stagger.", "Each hit that lands inside the window raises the combo one level: the higher it is, the more poise, posture and weapon damage, up to a cap. Lost with time or when staggered.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(22, 1, "Momentum", "AllWeapons", "Impeto com todas as armas", "Momentum with all weapons", "Ligado: qualquer arma ganha combo. Desligado: so armas pequenas e punhos.", "On: every weapon gains combo. Off: small weapons and fists only.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(22, 0, "Momentum", "PlayerCap", "Teto do combo - poise e postura (x)", "Combo cap - poise and posture (x)", "Multiplicador maximo do dano de poise/postura no nivel mais alto.", "Maximum poise/posture damage multiplier at the top level.", 1.0, 4.0, 0.1, 2.0)
	AddSetting(22, 0, "Momentum", "DamagePercent", "Teto do combo - dano da arma (+%)", "Combo cap - weapon damage (+%)", "Dano extra do golpe no nivel mais alto do combo, aplicado no proprio golpe (so nos golpes do jogador que acertam, sem bloqueio). 0 = so poise e postura.", "Extra hit damage at the top combo level, applied to the hit itself (only the player's hits that land, not blocked). 0 = poise and posture only.", 0.0, 100.0, 5.0, 30.0)
	AddSetting(23, 0, "ActorClass", "UndeadPoise", "Poise: Mortos-vivos (draugr, esqueletos) (x)", "Poise: Undead (draugr, skeletons) (x)", "Multiplicador do poise maximo deste tipo de ator. Humanos = 1.0 (referencia). Gigantes e trolls: ver Bosses, gigantes.", "Max poise multiplier for this actor type. Humans = 1.0 (reference). Giants and trolls: see Bosses, giants.", 0.2, 4.0, 0.05, 1.0)
	AddSetting(23, 0, "ActorClass", "SmallBeastPoise", "Poise: Animais pequenos (aranhas, skeevers) (x)", "Poise: Small animals (spiders, skeevers) (x)", "Multiplicador do poise maximo deste tipo de ator. Humanos = 1.0 (referencia). Gigantes e trolls: ver Bosses, gigantes.", "Max poise multiplier for this actor type. Humans = 1.0 (reference). Giants and trolls: see Bosses, giants.", 0.2, 4.0, 0.05, 0.6)
	AddSetting(23, 0, "ActorClass", "BeastPoise", "Poise: Animais (lobos, ursos, sabre-cats) (x)", "Poise: Animals (wolves, bears, sabre cats) (x)", "Multiplicador do poise maximo deste tipo de ator. Humanos = 1.0 (referencia). Gigantes e trolls: ver Bosses, gigantes.", "Max poise multiplier for this actor type. Humans = 1.0 (reference). Giants and trolls: see Bosses, giants.", 0.2, 4.0, 0.05, 1.0)
	AddSetting(23, 0, "ActorClass", "ConstructPoise", "Poise: Constructos anoes (x)", "Poise: Dwarven constructs (x)", "Multiplicador do poise maximo deste tipo de ator. Humanos = 1.0 (referencia). Gigantes e trolls: ver Bosses, gigantes.", "Max poise multiplier for this actor type. Humans = 1.0 (reference). Giants and trolls: see Bosses, giants.", 0.2, 4.0, 0.05, 1.3)
	AddSetting(23, 0, "ActorClass", "DaedraPoise", "Poise: Daedra e espiritos (x)", "Poise: Daedra and spirits (x)", "Multiplicador do poise maximo deste tipo de ator. Humanos = 1.0 (referencia). Gigantes e trolls: ver Bosses, gigantes.", "Max poise multiplier for this actor type. Humans = 1.0 (reference). Giants and trolls: see Bosses, giants.", 0.2, 4.0, 0.05, 1.2)
	AddSetting(23, 0, "ActorClass", "DragonPoise", "Poise: Dragoes (x)", "Poise: Dragons (x)", "Multiplicador do poise maximo deste tipo de ator. Humanos = 1.0 (referencia). Gigantes e trolls: ver Bosses, gigantes.", "Max poise multiplier for this actor type. Humans = 1.0 (reference). Giants and trolls: see Bosses, giants.", 0.2, 4.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "UndeadPosture", "Postura: Mortos-vivos (draugr, esqueletos) (x)", "Posture: Undead (draugr, skeletons) (x)", "Multiplicador da postura maxima deste tipo.", "Max posture multiplier for this type.", 0.2, 4.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "UndeadAttack", "Dano de poise/postura: Mortos-vivos (draugr, esqueletos) (x)", "Poise/posture damage: Undead (draugr, skeletons) (x)", "Multiplicador do dano de poise e postura que este tipo causa.", "Multiplier of the poise and posture damage this type deals.", 0.2, 3.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "SmallBeastPosture", "Postura: Animais pequenos (aranhas, skeevers) (x)", "Posture: Small animals (spiders, skeevers) (x)", "Multiplicador da postura maxima deste tipo.", "Max posture multiplier for this type.", 0.2, 4.0, 0.05, 0.6)
	AddSetting(24, 0, "ActorClass", "SmallBeastAttack", "Dano de poise/postura: Animais pequenos (aranhas, skeevers) (x)", "Poise/posture damage: Small animals (spiders, skeevers) (x)", "Multiplicador do dano de poise e postura que este tipo causa.", "Multiplier of the poise and posture damage this type deals.", 0.2, 3.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "BeastPosture", "Postura: Animais (lobos, ursos, sabre-cats) (x)", "Posture: Animals (wolves, bears, sabre cats) (x)", "Multiplicador da postura maxima deste tipo.", "Max posture multiplier for this type.", 0.2, 4.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "BeastAttack", "Dano de poise/postura: Animais (lobos, ursos, sabre-cats) (x)", "Poise/posture damage: Animals (wolves, bears, sabre cats) (x)", "Multiplicador do dano de poise e postura que este tipo causa.", "Multiplier of the poise and posture damage this type deals.", 0.2, 3.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "ConstructPosture", "Postura: Constructos anoes (x)", "Posture: Dwarven constructs (x)", "Multiplicador da postura maxima deste tipo.", "Max posture multiplier for this type.", 0.2, 4.0, 0.05, 1.3)
	AddSetting(24, 0, "ActorClass", "ConstructAttack", "Dano de poise/postura: Constructos anoes (x)", "Poise/posture damage: Dwarven constructs (x)", "Multiplicador do dano de poise e postura que este tipo causa.", "Multiplier of the poise and posture damage this type deals.", 0.2, 3.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "DaedraPosture", "Postura: Daedra e espiritos (x)", "Posture: Daedra and spirits (x)", "Multiplicador da postura maxima deste tipo.", "Max posture multiplier for this type.", 0.2, 4.0, 0.05, 1.2)
	AddSetting(24, 0, "ActorClass", "DaedraAttack", "Dano de poise/postura: Daedra e espiritos (x)", "Poise/posture damage: Daedra and spirits (x)", "Multiplicador do dano de poise e postura que este tipo causa.", "Multiplier of the poise and posture damage this type deals.", 0.2, 3.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "DragonPosture", "Postura: Dragoes (x)", "Posture: Dragons (x)", "Multiplicador da postura maxima deste tipo.", "Max posture multiplier for this type.", 0.2, 4.0, 0.05, 1.0)
	AddSetting(24, 0, "ActorClass", "DragonAttack", "Dano de poise/postura: Dragoes (x)", "Poise/posture damage: Dragons (x)", "Multiplicador do dano de poise e postura que este tipo causa.", "Multiplier of the poise and posture damage this type deals.", 0.2, 3.0, 0.05, 1.0)
	AddSetting(22, 0, "Momentum", "WindowSeconds", "Janela entre golpes (s)", "Window between hits (s)", "Sem acertar durante este tempo o Kocho comeca a descer (ver a descida abaixo).", "Without landing a hit for this long Kocho starts to fall (see the fall rate below).", 0.4, 4.0, 0.1, 2.0)
	AddSetting(22, 0, "Momentum", "DecayPerSecond", "Descida depois da janela (niveis/s)", "Fall after the window (levels/s)", "Passada a janela, o Kocho perde este numero de niveis por segundo, em vez de cair a zero de repente. 0 = nunca desce (so ao sair do combate).", "After the window Kocho loses this many levels per second instead of dropping to zero at once. 0 = never falls (only when combat ends).", 0.0, 5.0, 0.25, 1.0)
	AddSetting(22, 0, "Momentum", "VarietyBonus", "Bonus por variar golpes (x)", "Variety bonus (x)", "Trocar de tipo de golpe (leve, forte, bash) sobe o Kocho mais depressa: o nivel ganho e multiplicado por este valor.", "Switching attack type (light, power, bash) raises Kocho faster: the level gained is multiplied by this value.", 1.0, 3.0, 0.1, 1.5)
	AddSetting(22, 0, "Momentum", "Levels", "Niveis ate ao teto", "Levels to the cap", "Quantos niveis para chegar ao teto. Golpe forte conta 1.5 e bash 1.2.", "How many levels to reach the cap. A power attack counts 1.5 and a bash 1.2.", 2.0, 10.0, 1.0, 5.0)
	AddSetting(22, 0, "Momentum", "LosePoisePercent", "Perde o impeto com poise abaixo de (%)", "Lose momentum with poise below (%)", "Se o poise de quem ataca cair abaixo disto, o impeto perde-se.", "If the attacker's poise falls below this, the momentum is lost.", 0.0, 100.0, 5.0, 50.0)
	AddSetting(17, 1, "PoiseHold", "Enabled", "Poise quebrado prende o alvo", "Broken poise holds the target", "Poise quebrado: stagger do tamanho do ataque (leve = medio, forte = grande, gigante = maximo). Durante o tempo o NPC nao ataca nem levanta a guarda. Depois o poise enche.", "Broken poise: stagger sized by the attack (light = medium, power = large, giant = largest). During the time the NPC cannot attack or raise its guard. Then poise refills.", 0.0, 1.0, 1.0, 1.0)
	AddSetting(17, 1, "PoiseHold", "Style", "Estilo: ajoelhar (BleedOut)", "Style: kneel (BleedOut)", "Desligado = Stun (stagger e sem atacar). Ligado = o poise quebrado ajoelha o alvo como a postura quebrada.", "Off = Stun (stagger, cannot attack). On = broken poise kneels the target like a posture break.", 0.0, 1.0, 1.0, 0.0)
	AddSetting(17, 0, "PoiseHold", "HeavySeconds", "Tempo preso (s)", "Hold time (s)", "Tempo que o alvo fica preso. 3.0 = o mesmo do Valhalla Combat.", "How long the target stays held. 3.0 = same as Valhalla Combat.", 1.0, 10.0, 0.5, 3.0)
	AddSetting(17, 1, "PoiseHold", "MarkExecution", "Poise quebrado marca para execucao", "Broken poise marks for execution", "Ligado = o poise quebrado tambem abre a janela de execucao (marca do Inpa), como a postura quebrada.", "On = broken poise also opens the execution window (Inpa mark), like a posture break.", 0.0, 1.0, 1.0, 0.0)
	AddSetting(17, 1, "PoiseHold", "Player", "Tambem prende o jogador", "Also holds the player", "Desligado = so os NPCs ficam presos; o jogador nunca fica preso.", "Off = only NPCs are held; the player is never held.", 0.0, 1.0, 1.0, 0.0)
	AddSetting(17, 0, "PoiseHold", "RepeatMs", "Intervalo minimo entre staggers (ms)", "Minimum gap between staggers (ms)", "Enquanto preso, um golpe novo so repete a animacao depois deste tempo.", "While held, a new hit only replays the animation after this time.", 400.0, 3000.0, 100.0, 1500.0)
EndFunction

; ---------------- tabs / presets ----------------
int Function TabOfBlk(int b)
	if b == 14 || b == 25 || b == 22 || b == 3 || b == 15
		return 5
	elseif b == 11 || b == 20 || b == 21
		return 0
	elseif b == 4 || b == 5 || b == 8 || b == 9
		return 1
	elseif b == 1 || b == 2 || b == 23 || b == 24
		return 2
	elseif b == 7 || b == 12 || b == 17 || b == 18 || b == 19
		return 3
	endif
	return 4
EndFunction

bool Function UsesPreset(int blk)
	return blk != 10 && blk != 13 && TabOfBlk(blk) >= 1 && TabOfBlk(blk) <= 4
EndFunction

string Function LevelName(int l)
	if l <= 0
		return Tr("Easy", "Facil")
	elseif l == 1
		return Tr("Normal (recommended)", "Normal (recomendado)")
	endif
	return "Hard"
EndFunction

string Function MKey(int i)
	return sSec[i] + "_" + sKey[i]
EndFunction

float Function RowVal(int i)
	return NahIDWinNative.IniGetF(sSec[i], sKey[i], sDef[i])
EndFunction

Function SetRow(int i, float v)
	NahIDWinNative.IniSetF(sSec[i], sKey[i], v)
EndFunction

int pLvl = 1
bool pCompare = false
bool pDiff = false
Function PV(string sec, string key, float e, float n, float h)
	float v = n
	if pLvl <= 0
		v = e
	elseif pLvl >= 2
		v = h
	endif
	if pCompare
		if Math.Abs(NahIDWinNative.IniGetF(sec, key, v) - v) > 0.0005
			pDiff = true
		endif
		return
	endif
	NahIDWinNative.IniSetF(sec, key, v)
EndFunction

; nivel do predefinido que bate com o ini atual (0, 1, 2) ou -1 = Personalizado
int Function MatchLevel(int tab)
	int l = 0
	while l <= 2
		pCompare = true
		pDiff = false
		ApplyPreset(tab, l)
		pCompare = false
		if !pDiff
			return l
		endif
		l += 1
	endWhile
	return -1
EndFunction

string Function LevelLabel(int l)
	if l < 0
		return Tr("Custom", "Personalizado")
	endif
	return LevelName(l)
EndFunction

; Preset tables: Easy / Normal / Hard. Hard = the values of v0.23.1.
Function ApplyPreset(int tab, int lvl)
	pLvl = lvl
	if tab == 1
		PV("NpcStamina", "SwingPercent", 20.0, 14.0, 10.0)
		PV("NpcStamina", "PowerMult", 2.2, 2.0, 1.8)
		PV("NpcStamina", "BashMult", 1.7, 1.5, 1.3)
		PV("NpcStamina", "CreatureSwingPercent", 35.0, 25.0, 18.0)
		PV("NpcStamina", "CreaturePowerPercent", 60.0, 45.0, 32.0)
		PV("NpcStamina", "CreatureRegenPercent", 8.0, 5.0, 3.0)
		PV("PoiseHold", "HeavySeconds", 3.5, 3.0, 2.5)
		PV("NpcStamina", "BlockPercent", 32.0, 22.0, 14.0)
		PV("Stamina", "SwingBase", 4.0, 5.0, 6.0)
		PV("Stamina", "SwingPerWeight", 0.6, 0.75, 0.9)
		PV("Stamina", "PowerMult", 1.15, 1.40, 1.70)
		PV("Stamina", "BashWeightMult", 1.2, 1.35, 1.5)
		PV("Stamina", "BlockCostFactor", 0.20, 0.28, 0.35)
		PV("Stamina", "GuardBreakPosturePercent", 0.0, 0.0, 0.0)
		PV("Stamina", "LowZoneRegenMult", 0.8, 0.7, 0.6)
		PV("Stamina", "LowZonePoiseDamageMult", 1.1, 1.2, 1.25)
		PV("Stamina", "PoiseMidRegenMult", 0.85, 0.8, 0.75)
		PV("Stamina", "PoiseLowRegenMult", 0.7, 0.6, 0.5)
		PV("Stamina", "ClassRegenPenalty", 0.05, 0.08, 0.10)
		PV("Stamina", "CombatRegenClass1", 205.0, 190.0, 175.0)
		PV("Stamina", "CombatRegenClass2", 190.0, 175.0, 160.0)
		PV("Stamina", "CombatRegenClass3", 175.0, 160.0, 145.0)
		PV("Exhaustion", "AttackDamageMult", 0.55, 0.4, 0.3)
		PV("Exhaustion", "SelfPoiseLightPercent", 20.0, 25.0, 35.0)
		PV("Exhaustion", "SelfPoiseHeavyPercent", 25.0, 30.0, 50.0)
		PV("Posture", "PlayerBrokenSeconds", 3.0, 4.0, 5.0)
		PV("Posture", "PlayerBrokenDamageMult", 1.5, 2.0, 2.5)
		PV("Exhaustion", "BlockedDamageMult", 1.4, 1.8, 2.2)
		PV("Exhaustion", "Seconds", 1.5, 2.0, 2.0)
		PV("Exhaustion", "MaxSeconds", 6.0, 7.0, 8.0)
		PV("Exhaustion", "TargetPercent", 30.0, 35.0, 40.0)
		PV("Exhaustion", "RegenFactor", 0.8, 0.7, 0.6)
		PV("Parry", "DefenderStaminaRecoverFraction", 0.50, 0.30, 0.15)
	elseif tab == 2
		PV("Momentum", "NpcCap", 1.6, 2.0, 2.4)
		PV("Poise", "MaxScalePlayer", 6.0, 5.0, 4.5)
		PV("Poise", "MaxScaleNPC", 5.5, 6.5, 8.0)
		PV("Poise", "NPCTakenMult", 3.5, 3.1, 2.75)
		PV("Damage", "BlockedMultNpc", 0.85, 0.65, 0.40)
		PV("Damage", "CreatureDamageMult", 0.45, 0.55, 0.70)
		PV("Damage", "GiantDamageMult", 0.30, 0.40, 0.55)
		PV("BigCreatures", "PoiseMult", 1.3, 1.5, 1.75)
		PV("BigCreatures", "PostureMult", 1.5, 1.75, 2.0)
		PV("BigCreatures", "PoiseRegenMult", 0.40, 0.55, 0.75)
		PV("BigCreatures", "PostureRegenMult", 0.40, 0.55, 0.75)
		PV("BigCreatures", "AttackClassNormal", 2.0, 2.0, 3.0)
		PV("BigCreatures", "AttackClassPower", 3.0, 3.0, 4.0)
		PV("Posture", "BlockedMultNpc", 0.90, 0.70, 0.45)
		PV("Poise", "PlayerTakenMult", 1.2, 1.35, 1.5)
		PV("Poise", "RegenSeconds", 8.0, 9.0, 10.0)
		PV("Poise", "RegenDelaySeconds", 2.0, 3.0, 3.5)
		PV("Poise", "ClassMult1", 2.4, 2.2, 2.0)
		PV("Poise", "ClassMult2", 1.65, 1.5, 1.35)
		PV("Poise", "ClassMult3", 1.5, 1.35, 1.2)
		PV("PoiseReduction", "Class1", 0.40, 0.35, 0.30)
		PV("PoiseReduction", "Class2", 0.55, 0.50, 0.45)
		PV("PoiseReduction", "Class3", 0.70, 0.65, 0.60)
		PV("Damage", "BlockedMult", 0.10, 0.12, 0.15)
		PV("Posture", "ScalePlayer", 6.0, 5.5, 5.0)
		PV("Posture", "ScaleNPC", 4.5, 4.75, 5.0)
		PV("Posture", "BlockedMult", 0.09, 0.105, 0.12)
		PV("Posture", "BleedOutSeconds", 5.0, 4.5, 4.0)
		PV("Posture", "BleedOutImmuneSeconds", 4.0, 4.5, 5.0)
	elseif tab == 3
		PV("StaggerLock", "SecondsNpc", 4.0, 3.5, 3.0)
		PV("StaggerLock", "SecondsPlayer", 1.5, 1.75, 2.0)
		PV("StaggerLock", "PostureMult", 2.2, 1.8, 1.5)
		PV("StaggerLock", "PostureCapPercent", 18.0, 15.0, 12.0)
		PV("GuardBreak", "DamageMult", 1.25, 1.10, 1.0)
		PV("Stagger", "PlayerImmuneAfterSeconds", 2.0, 1.75, 1.5)
		PV("Stagger", "LightCooldownMs", 500.0, 600.0, 700.0)
		PV("Stagger", "LightCooldownPlayerMs", 2200.0, 1800.0, 1500.0)
		PV("Magic", "DeflectCostWeapon", 0.5, 0.55, 0.6)
		PV("Magic", "DeflectCostShield", 0.3, 0.35, 0.4)
		PV("Magic", "DeflectReturnWeapon", 0.9, 0.8, 0.7)
		PV("Block", "AttackerStamina", 14.0, 12.0, 10.0)
	elseif tab == 4
		PV("Bosses", "PoiseMult", 1.2, 1.35, 1.5)
		PV("Bosses", "PostureMult", 1.2, 1.35, 1.5)
		PV("BigCreatures", "PoiseMult", 1.2, 1.35, 1.5)
		PV("BigCreatures", "PostureMult", 1.2, 1.35, 1.5)
		PV("Perilous", "ChancePercent", 15.0, 20.0, 25.0)
		PV("Perilous", "ParryPosture", 0.6, 0.55, 0.5)
	endif
EndFunction


Event OnConfigClose()
	SyncResist()
EndEvent

; v0.29.9: guarda no .ini os valores de resistencia/bloqueio escolhidos; a DLL aplica-os aos game settings
Function SyncResist()
	float v = GVal(27)
	if v > 0.0
		NahIDWinNative.IniSetF("Resist", "MaxResistance", v)
	endif
	v = GVal(28)
	if v > 0.0
		NahIDWinNative.IniSetF("Resist", "MaxArmorRating", v)
	endif
	v = GVal(29)
	if v > 0.0
		NahIDWinNative.IniSetF("Resist", "ShieldBlockBase", v)
	endif
	v = GVal(30)
	if v > 0.0
		NahIDWinNative.IniSetF("Resist", "WeaponBlockBase", v)
	endif
EndFunction



string Function FormatFor(int i)
	if sStep[i] >= 1.0
		return "{0}"
	endif
	return "{2}"
EndFunction

string Function LabelOf(int i)
	if IsPT()
		return sLabelPT[i]
	endif
	return sLabelEN[i]
EndFunction

; ---------------- desenho ----------------
int Function Track(int a_option, int a_kind, int a_ref)
	if a_option >= 0
		int slot = a_option % 128
		oKind[slot] = a_kind
		oRef[slot] = a_ref
	endif
	return a_option
EndFunction

Function Hdr(string en, string pt)
	AddHeaderOption(Orange(Tr(en, pt)), 0)
EndFunction

Function GTog(int gid, string en, string pt)
	Track(AddToggleOption(Tr(en, pt), GVal(gid) > 0.5, sFlag), 4, gid)
EndFunction

Function GSliD(int gid, string en, string pt, bool enabled)
	int f = sFlag
	if !enabled
		f = OPTION_FLAG_DISABLED
	endif
	Track(AddSliderOption(Tr(en, pt), GVal(gid), GFmt(gid), f), 5, gid)
EndFunction

Function GSli(int gid, string en, string pt)
	Track(AddSliderOption(Tr(en, pt), GVal(gid), GFmt(gid), sFlag), 5, gid)
EndFunction

string Function KillName(int v)
	if v == 0
		return Tr("Increased Damage X5", "Dano Aumentado X5")
	elseif v == 3
		return Tr("Only Script Animation", "So animacao")
	endif
	return Tr("Only Onekill Damage", "So dano de morte")
EndFunction

; 0 = Dano Aumentado X5, 3 = animacao, 4 = dano de morte (os modos do VioLens ficam de fora)
int Function KillIndex(int v)
	if v == 0
		return 0
	elseif v == 4
		return 2
	endif
	return 1
EndFunction

int Function KillValue(int idx)
	if idx == 0
		return 0
	elseif idx == 2
		return 4
	endif
	return 3
EndFunction

string Function SneakName(int v)
	if v == 0
		return Tr("Off", "Desligado")
	elseif v == 1
		return Tr("Increased Damage", "Dano Aumentado")
	endif
	return Tr("Script Animation", "Animacao")
EndFunction

; opcoes do .ini escolhidas num menu (posicao do HUD, estilo)
int Function IniChoiceCount(string key)
	if key == "BarStyle"
		return 2
	endif
	if key == "Style"
		return 3
	endif
	if key == "InpaMode"
		return 5
	endif
	return 3
EndFunction

string Function IniChoiceName(string key, int v)
	if key == "Style"
		if v <= 0
			return Tr("Vanilla / VioLens", "Vanilla / VioLens")
		elseif v == 1
			return Tr("Vanilla / VioLens + Script animation", "Vanilla / VioLens + animacao de script")
		endif
		return "Kokusen"
	endif
	if key == "InpaMode"
		if v <= 0
			return Tr("Increased Damage X5", "Dano aumentado x5")
		elseif v == 1
			return Tr("VioLens Killmove / Onekill Damage", "VioLens / Dano letal")
		elseif v == 2
			return Tr("VioLens Killmove / Script Animation", "VioLens / Animacao de script")
		elseif v == 3
			return Tr("Only Script Animation", "So animacao de script")
		endif
		return Tr("Only Onekill Damage", "So dano letal")
	endif
	if key == "SneakMode"
		if v <= 0
			return Tr("Off", "Desligado")
		elseif v == 1
			return Tr("Increased Damage", "Dano aumentado")
		endif
		return Tr("Script Animation", "Animacao de script")
	endif
	if key == "BarStyle"
		if v == 0
			return Tr("Flat", "Plana")
		endif
		return "Sekiro"
	endif
	if key == "PlayerPosH" || key == "TargetPosH"
		if v <= 0
			return Tr("Left", "Esquerda")
		elseif v == 1
			return Tr("Center", "Centro")
		endif
		return Tr("Right", "Direita")
	endif
	if v <= 0
		return Tr("Top", "Cima")
	elseif v == 1
		return Tr("Center", "Centro")
	endif
	return Tr("Bottom", "Baixo")
EndFunction

Function DrawBlock(int blk, string en, string pt)
	; cabecalho retratil: clicar abre ou fecha o bloco (estado guardado no .ini, seccao MenuOpen)
	float openDef = 0.0
	if blk == 3 || blk == 21 || blk == 23 || blk == 25 || blk == 22 || blk == 14
		openDef = 1.0
	endif
	bool isOpen = NahIDWinNative.IniGetF("MenuOpen", "B" + blk, openDef) > 0.5
	string sign = "[+] "
	if isOpen
		sign = "[-] "
	endif
	Track(AddTextOption(Orange(sign + Tr(en, pt)), "", 0), 10, blk)
	if !isOpen
		return
	endif
	bool hide = false
	int i = 0
	while i < count
		bool inpaOnly = sSec[i] == "Execution" && (sKey[i] == "InpaMode" || sKey[i] == "SneakMode") && NahIDWinNative.IniGetF("Execution", "Style", 0.0) < 2.5
		if sBlk[i] == blk && !hide && !inpaOnly
			float cur = RowVal(i)
			if sType[i] == 2
				Track(AddMenuOption(LabelOf(i), IniChoiceName(sKey[i], cur as int), sFlag), 9, i)
				if sKey[i] == "Style" && sSec[i] == "Execution"
					; v0.29.9: estado do VioLens (detectado pelo plugin carregado)
					if NahIDWinNative.ModLoaded("VioLens.esp")
						AddTextOption(Tr("VioLens: detected", "VioLens: detectado"), "", OPTION_FLAG_DISABLED)
					else
						AddTextOption(Tr("VioLens: not detected (vanilla killmoves only)", "VioLens: nao detectado (so execucoes vanilla)"), "", OPTION_FLAG_DISABLED)
					endif
				endif
			elseif sType[i] == 1
				Track(AddToggleOption(LabelOf(i), cur > 0.5, sFlag), 2, i)
				; funcao desligada: as opcoes dela ficam escondidas
				if sKey[i] == "Enabled" && cur < 0.5
					hide = true
				endif
			else
				Track(AddSliderOption(LabelOf(i), cur, FormatFor(i), sFlag), 3, i)
			endif
		endif
		i += 1
	endWhile
EndFunction

Event OnPageReset(string a_page)
	if a_page == ""
		sPageNo = -1
		return
	endif
	UnloadCustomContent()
	int pg = 0
	if a_page == Pages[1]
		pg = 1
	elseif a_page == Pages[2]
		pg = 2
	elseif a_page == Pages[3]
		pg = 3
	elseif a_page == Pages[4]
		pg = 4
	elseif a_page == Pages[5]
		pg = 5
	endif
	BuildTable(pg)
	oKind = new int[128]
	oRef = new int[128]
	sFlag = OPTION_FLAG_NONE
	SetCursorFillMode(TOP_TO_BOTTOM)
	sPageNo = pg
	if !ModOn()
		; v0.30.0: como no Inpa, com o mod desligado so aparece o interruptor (nada a cinzento)
		DrawPageOff(pg)
		return
	endif
	if pg == 0
		DrawPage0()
	elseif pg == 1
		DrawPage1()
	elseif pg == 2
		DrawPage2()
	elseif pg == 3
		DrawPage3()
	elseif pg == 4
		DrawPage4()
	else
		DrawPage5()
	endif
EndEvent

; mode selector of a tab: returns true when the manual rows must be drawn
bool Function DrawMode(int tab)
	Hdr("Preset", "Predefinido")
	Track(AddMenuOption(Tr("Preset", "Predefinido"), LevelLabel(MatchLevel(tab)), sFlag), 12, tab)
	AddTextOption(Tr("Applied when picked. Changing any value shows Custom.", "Aplicado ao escolher. Mudar qualquer valor mostra Personalizado."), "", OPTION_FLAG_DISABLED)
	return true
EndFunction

bool repairDone = false
string repairReport = ""

Function OnRepairDone(string eventName, string strArg, float numArg, Form sender)
	repairReport = strArg
	repairDone = true
EndFunction

Function DoRepairButton(int a_option)
	bool ok = ShowMessage(Tr("Repair the game and turn the mod off? Everything the mod changed is restored: spells and perks given to NPCs, speed, stamina regeneration, game settings and controls. You can save and uninstall afterwards.", "Reparar o jogo e desligar o mod? Tudo o que o mod mudou e reposto: feiticos e perks dados aos NPCs, velocidade, regeneracao de estamina, definicoes do jogo e controlos. Depois podes salvar e desinstalar."), true, Tr("Repair", "Reparar"), Tr("Cancel", "Cancelar"))
	if !ok
		return
	endif
	SetTextOptionValue(a_option, Tr("Working...", "A processar..."))
	repairDone = false
	repairReport = ""
	NahIDWinNative.RequestSwitch(false)
	SetModOn(false)
	NahIDWinNative.ModActive()
	SendModEvent("NahIDWin_Repair", "", 0.0)
	float waited = 0.0
	while !repairDone && waited < 10.0
		Utility.Wait(0.25)
		waited += 0.25
	endwhile
	if repairDone
		ShowMessage(repairReport, false, Tr("OK", "OK"))
	else
		ShowMessage(Tr("The mod is off, but the repair script did not answer in time. Open the menu again and press Repair once more.", "O mod ficou desligado, mas o script de reparacao nao respondeu a tempo. Abre o menu outra vez e carrega em Reparar de novo."), false, Tr("OK", "OK"))
	endif
	ForcePageReset()
EndFunction

Function DrawPageOff(int pg)
	SetCursorPosition(0)
	if pg == 0
		Track(AddToggleOption("<font color=\"#d9b111\">MOD On/Off</font>", false, 0), 1, 0)
		int li = AddToggleOption(Tr("Language: Portugues (BR)", "Idioma: Portugues (BR)"), IsPT(), 0)
		Track(li, 7, 0)
		Track(AddTextOption(Tr("Repair game / prepare to uninstall", "Reparar jogo / Preparar para desinstalar"), Tr("[ Run ]", "[ Executar ]"), 0), 30, 0)
	else
		AddTextOption(Tr("The mod is off. Turn it on in the first page.", "O mod esta desligado. Liga-o na primeira pagina."), "", OPTION_FLAG_DISABLED)
	endif
EndFunction

Function DrawPage0()
	SetCursorPosition(0)
	Track(AddToggleOption("<font color=\"#d9b111\">MOD On/Off</font>", ModOn(), 0), 1, 0)
	int li = AddToggleOption(Tr("Language: Portugues (BR)", "Idioma: Portugues (BR)"), IsPT(), 0)
	Track(li, 7, 0)
	Hdr("Master preset", "Predefinido geral")
	Track(AddMenuOption(Tr("Apply to all tabs", "Aplicar a todas as abas"), Tr("choose", "escolher"), sFlag), 13, 0)
	DrawBlock(21, "Stagger and Parry", "Stagger e Parry")
	DrawBlock(20, "Behavior, safety & performance", "Behavior, seguranca e desempenho")
	Track(AddTextOption(Tr("Repair game / prepare to uninstall", "Reparar jogo / Preparar para desinstalar"), Tr("[ Run ]", "[ Executar ]"), 0), 30, 0)
	Hdr("Parry Setting", "Parry")
	GSli(1, "Parry & Deflect Timer", "Janela de Parry e Deflexao")
	GTog(3, "Magic Reflect", "Refletir Magia")
	Hdr("Block Setting", "Bloqueio")
	GTog(6, "Resist Melee Damage", "Resistir Dano Corpo a Corpo")
	SetCursorPosition(1)
	Hdr("Resist Game Setting", "Resistencias (Game Setting)")
	GSli(27, "Maximum Resistance", "Resistencia Maxima")
	GSli(28, "Maximum Armor Resistance", "Resistencia Maxima da Armadura")
	GSli(29, "Shield Block Base", "Base do Bloqueio com Escudo")
	GSli(30, "Weapon Block Base", "Base do Bloqueio com Arma")
	DrawBlock(11, "System", "Sistema")
EndFunction

Function DrawPage1()
	SetCursorPosition(0)
	if !DrawMode(1)
		return
	endif
	DrawBlock(5, "Stamina", "Estamina")
	DrawBlock(4, "Exhaustion", "Exaustao")
	SetCursorPosition(1)
	DrawBlock(9, "Armor", "Armadura")
	DrawBlock(8, "Stamina cost per weapon type", "Custo de estamina por tipo de arma")
EndFunction

Function DrawPage2()
	SetCursorPosition(0)
	if !DrawMode(2)
		return
	endif
	DrawBlock(1, "Poise", "Poise")
	SetCursorPosition(1)
	DrawBlock(2, "Posture", "Postura")
	DrawBlock(23, "Actor types", "Tipos de ator")
	DrawBlock(24, "Actor types - advanced", "Tipos de ator - avancado")
EndFunction

Function DrawPage3()
	SetCursorPosition(0)
	if !DrawMode(3)
		return
	endif
	DrawBlock(7, "Stagger", "Stagger")
	DrawBlock(17, "Staggerlock", "Staggerlock")
	SetCursorPosition(1)
	DrawBlock(12, "Normal block", "Bloqueio normal")
	DrawBlock(19, "Magic deflect", "Deflexao de magia")
EndFunction

Function DrawPage5()
	SetCursorPosition(0)
	DrawBlock(25, "Execution", "Execucao")
	DrawBlock(14, "Extra Lives", "Vidas extra")
	DrawBlock(22, "Kocho (combo momentum)", "Kocho (impeto de combo)")
	SetCursorPosition(1)
EndFunction

Function DrawPage4()
	SetCursorPosition(0)
	bool man = DrawMode(4)
	if man
		DrawBlock(16, "Bosses, giants and perilous attacks", "Bosses, gigantes e ataques perigosos")
	endif
	SetCursorPosition(1)
	DrawBlock(10, "HUD (TrueHUD bar)", "HUD (barra do TrueHUD)")
EndFunction

; ---------------- eventos ----------------
Event OnOptionSelect(int a_option)
	int slot = a_option % 128
	int k = oKind[slot]
	int r = oRef[slot]
	if k == 1
		bool turnOn = !ModOn()
		SetToggleOptionValue(a_option, turnOn)
		NahIDWinNative.RequestSwitch(turnOn)	; v0.35.0: a DLL escreve o interruptor e regista o pedido no log
		SetModOn(turnOn)
		NahIDWinNative.ModActive()	; v0.30.0: a DLL liga ou desliga tudo agora (nao espera pelo proximo ciclo)
		ForcePageReset()
	elseif k == 7
		float nv = 1.0
		if IsPT()
			nv = 0.0
		endif
		NahIDWinNative.IniSetF("Menu", "Language", nv)
		ForcePageReset()
	elseif k == 30
		; v0.31.0: reparar = pede confirmacao, desliga o mod (a DLL para e repoe tudo), repoe o que e do Papyrus e mostra o relatorio do que foi feito
		DoRepairButton(a_option)
	elseif k == 10
		float od = 0.0
		if r == 3
			od = 1.0
		endif
		float ov = 1.0
		if NahIDWinNative.IniGetF("MenuOpen", "B" + r, od) > 0.5
			ov = 0.0
		endif
		NahIDWinNative.IniSetF("MenuOpen", "B" + r, ov)
		ForcePageReset()
	elseif k == 2
		float cur = RowVal(r)
		float nv2 = 1.0
		if cur > 0.5
			nv2 = 0.0
		endif
		SetRow(r, nv2)
		SetToggleOptionValue(a_option, nv2 > 0.5)
		if sKey[r] == "Enabled"
			ForcePageReset()
		endif
	elseif k == 4
		float g = 1.0
		if GVal(r) > 0.5
			g = 0.0
		endif
		GetG(r).SetValue(g)
		SetToggleOptionValue(a_option, g > 0.5)
		GlobalChanged(r, g)
		if r == 31 || r == 33
			ForcePageReset()
		endif
	endif
EndEvent

Event OnOptionDefault(int a_option)
	int slot = a_option % 128
	int k = oKind[slot]
	int r = oRef[slot]
	if k == 2
		SetRow(r, sDef[r])
		SetToggleOptionValue(a_option, sDef[r] > 0.5)
	elseif k == 3
		SetRow(r, sDef[r])
		SetSliderOptionValue(a_option, sDef[r], FormatFor(r))
	elseif k == 9
		SetRow(r, sDef[r])
		SetMenuOptionValue(a_option, IniChoiceName(sKey[r], sDef[r] as int))
	elseif k == 5
		GetG(r).SetValue(GDef(r))
		SetSliderOptionValue(a_option, GDef(r), GFmt(r))
		GlobalChanged(r, GDef(r))
	endif
EndEvent

Event OnOptionSliderOpen(int a_option)
	int slot = a_option % 128
	int k = oKind[slot]
	int r = oRef[slot]
	if k == 3
		SetSliderDialogStartValue(RowVal(r))
		SetSliderDialogDefaultValue(sDef[r])
		SetSliderDialogRange(sMin[r], sMax[r])
		SetSliderDialogInterval(sStep[r])
	elseif k == 5
		SetSliderDialogStartValue(GVal(r))
		SetSliderDialogDefaultValue(GDef(r))
		SetSliderDialogRange(GMin(r), GMax(r))
		SetSliderDialogInterval(GStep(r))
	endif
EndEvent

Event OnOptionSliderAccept(int a_option, float a_value)
	int slot = a_option % 128
	int k = oKind[slot]
	int r = oRef[slot]
	if k == 3
		SetRow(r, a_value)
		SetSliderOptionValue(a_option, a_value, FormatFor(r))
	elseif k == 5
		GetG(r).SetValue(a_value)
		SetSliderOptionValue(a_option, a_value, GFmt(r))
		GlobalChanged(r, a_value)
	endif
EndEvent

Event OnOptionMenuOpen(int a_option)
	int slot = a_option % 128
	int r = oRef[slot]
	if oKind[slot] == 12 || oKind[slot] == 13
		string[] lv = new string[3]
		lv[0] = LevelName(0)
		lv[1] = LevelName(1)
		lv[2] = LevelName(2)
		SetMenuDialogOptions(lv)
		if oKind[slot] == 12
			SetMenuDialogStartIndex(1)
		else
			SetMenuDialogStartIndex(NahIDWinNative.IniGetF("Menu", "Master", 1.0) as int)
		endif
		SetMenuDialogDefaultIndex(1)
		return
	endif
	if oKind[slot] == 9
		int n = IniChoiceCount(sKey[r])
		string[] opts9 = new string[3]
		opts9[0] = IniChoiceName(sKey[r], 0)
		opts9[1] = IniChoiceName(sKey[r], 1)
		opts9[2] = IniChoiceName(sKey[r], 2)
		if n == 6
			opts9 = new string[6]
			opts9[0] = IniChoiceName(sKey[r], 0)
			opts9[1] = IniChoiceName(sKey[r], 1)
			opts9[2] = IniChoiceName(sKey[r], 2)
			opts9[3] = IniChoiceName(sKey[r], 3)
			opts9[4] = IniChoiceName(sKey[r], 4)
			opts9[5] = IniChoiceName(sKey[r], 5)
		endif
		if n == 5
			opts9 = new string[5]
			opts9[0] = IniChoiceName(sKey[r], 0)
			opts9[1] = IniChoiceName(sKey[r], 1)
			opts9[2] = IniChoiceName(sKey[r], 2)
			opts9[3] = IniChoiceName(sKey[r], 3)
			opts9[4] = IniChoiceName(sKey[r], 4)
		endif
		if n == 4
			opts9 = new string[4]
			opts9[0] = IniChoiceName(sKey[r], 0)
			opts9[1] = IniChoiceName(sKey[r], 1)
			opts9[2] = IniChoiceName(sKey[r], 2)
			opts9[3] = IniChoiceName(sKey[r], 3)
		endif
		if n == 2
			opts9 = new string[2]
			opts9[0] = IniChoiceName(sKey[r], 0)
			opts9[1] = IniChoiceName(sKey[r], 1)
		endif
		SetMenuDialogOptions(opts9)
		SetMenuDialogStartIndex(RowVal(r) as int)
		SetMenuDialogDefaultIndex(sDef[r] as int)
		return
	endif
	if oKind[slot] != 6
		return
	endif
	if r == 19
		string[] opts = new string[3]
		opts[0] = KillName(0)
		opts[1] = KillName(3)
		opts[2] = KillName(4)
		SetMenuDialogOptions(opts)
		SetMenuDialogStartIndex(KillIndex(GVal(19) as int))
		SetMenuDialogDefaultIndex(1)
	elseif r == 20
		string[] opts2 = new string[3]
		opts2[0] = SneakName(0)
		opts2[1] = SneakName(1)
		opts2[2] = SneakName(2)
		SetMenuDialogOptions(opts2)
		SetMenuDialogStartIndex(GVal(20) as int)
		SetMenuDialogDefaultIndex(0)
	endif
EndEvent

Event OnOptionMenuAccept(int a_option, int a_index)
	int slot = a_option % 128
	int r = oRef[slot]
	if oKind[slot] == 12 && a_index >= 0
		ApplyPreset(r, a_index)
		ForcePageReset()
		return
	endif
	if oKind[slot] == 13 && a_index >= 0
		int t = 1
		while t <= 4
			ApplyPreset(t, a_index)
			t += 1
		endWhile
		ForcePageReset()
		return
	endif
	if oKind[slot] == 9 && a_index >= 0
		SetRow(r, a_index as float)
		SetMenuOptionValue(a_option, IniChoiceName(sKey[r], a_index))
		return
	endif
	if oKind[slot] != 6 || a_index < 0
		return
	endif
	if r == 19
		int v = KillValue(a_index)
		GetG(19).SetValue(v as float)
		SetMenuOptionValue(a_option, KillName(v))
	elseif r == 20
		GetG(20).SetValue(a_index as float)
		SetMenuOptionValue(a_option, SneakName(a_index))
	endif
EndEvent

string Function GInfo(int gid)
	if gid == 1
		return Tr("Deflect timer when you are blocking.", "Janela de parry/deflexao quando comecas a bloquear.")
	elseif gid == 2
		return Tr("Stamina recovered when you parry or deflect.", "Estamina que recuperas ao fazer parry ou deflexao.")
	elseif gid == 3
		return Tr("Reflect magic back at the caster.", "Reflete a magia de volta para quem a lancou.")
	elseif gid == 4
		return Tr("Set whether the player can block arrows.", "Define se o jogador pode bloquear flechas.")
	elseif gid == 5
		return Tr("Set whether the player can block and deflect spells.", "Define se o jogador pode bloquear e defletir magias.")
	elseif gid == 6
		return Tr("No melee damage while blocking, like Sekiro. Level-difference damage cannot be fully blocked.", "Sem dano corpo a corpo ao bloquear, como no Sekiro.")
	elseif gid == 7
		return Tr("Resist poison and disease while blocking.", "Resiste a veneno e doenca ao bloquear.")
	elseif gid == 8
		return Tr("Enemy alert sound when the player is in combat.", "Som de alerta de inimigo quando estas em combate.")
	elseif gid == 9
		return Tr("Set whether enemies can block and deflect arrows.", "Define se os inimigos bloqueiam flechas.")
	elseif gid == 10
		return Tr("Set whether enemies can block magic (with enchanted weapon or shield).", "Define se os inimigos bloqueiam magia (com arma ou escudo encantados).")
	elseif gid == 11
		return Tr("Set whether enemies can block with fists.", "Define se os inimigos bloqueiam com os punhos.")
	elseif gid == 12
		return Tr("Gives enemies 50% frost resistance, like Nord.", "Da 50% de resistencia a gelo aos inimigos, como os Nord.")
	elseif gid == 13
		return Tr("Enemies get staggered by magic like the player.", "Os inimigos cambaleiam com magia como o jogador.")
	elseif gid == 14
		return Tr("Random chance of enemy Perilous Attacks. 0 = off.", "Probabilidade de ataques perigosos dos inimigos. 0 = desligado.")
	elseif gid == 15
		return Tr("Multiplies the stamina of dragons.", "Multiplica a estamina dos dragoes.")
	elseif gid == 16
		return Tr("Protect your allies from execution.", "Protege os teus aliados de execucao.")
	elseif gid == 17
		return Tr("Allies take half stamina damage.", "Os aliados levam metade do dano de estamina.")
	elseif gid == 18
		return Tr("Allies cannot stagger enemies.", "Os aliados nao fazem stagger aos inimigos.")
	elseif gid == 19
		return Tr("Execution when an enemy is in posture break. The VioLens modes are not available.", "Execucao quando o inimigo esta com a postura quebrada. Os modos do VioLens nao existem.")
	elseif gid == 20
		return Tr("Backstab execution while sneaking behind an enemy.", "Execucao pelas costas enquanto furtivo.")
	elseif gid == 21
		return Tr("Damage multiplier of the sneak execution.", "Multiplicador de dano da execucao furtiva.")
	elseif gid == 22
		return Tr("Game setting (vanilla 2): stamina cost multiplier of power attacks, not bashes.", "Game Setting (vanilla 2): multiplicador do custo de estamina dos golpes fortes, nao dos de escudo.")
	elseif gid == 23
		return Tr("Game setting: base stamina drain of sprinting.", "Game Setting: gasto base de estamina ao correr.")
	elseif gid == 24
		return Tr("Game setting: sprint stamina drain per armor weight.", "Game Setting: gasto de estamina da corrida por peso da armadura.")
	elseif gid == 25
		return Tr("Game setting: stamina regeneration rate while in combat (Inpa uses 0.35, vanilla 0.35). Raise it if stamina feels slow to recover.", "Game Setting: velocidade da regeneracao de estamina em combate. Sobe se a estamina demorar a recuperar.")
	elseif gid == 26
		return Tr("Game setting: seconds before stamina starts to regenerate after being spent (vanilla 5). Lower = recovers sooner.", "Game Setting: segundos ate a estamina comecar a regenerar depois de gasta (vanilla 5). Mais baixo = recupera mais cedo.")
	elseif gid == 27
		return Tr("Game setting: maximum possible damage reduction from resistances, blocking, etc.", "Game Setting: reducao maxima de dano por resistencias, bloqueio, etc.")
	elseif gid == 28
		return Tr("Game setting: maximum damage reduction given by armor rating.", "Game Setting: reducao maxima de dano dada pela armadura.")
	elseif gid == 29
		return Tr("Game setting: base of shield blocking.", "Game Setting: base do bloqueio com escudo.")
	elseif gid == 30
		return Tr("Game setting: base of weapon blocking.", "Game Setting: base do bloqueio com arma.")
	endif
	return ""
EndFunction

Event OnOptionHighlight(int a_option)
	int slot = a_option % 128
	int k = oKind[slot]
	int r = oRef[slot]
	if k == 1
		SetInfoText(Tr("Turns Inpa Sekiro and NahIDWin on/off together. Do it out of combat.", "Liga/desliga o Inpa Sekiro e o NahIDWin em conjunto. Faz isto fora de combate."))
	elseif k == 7
		SetInfoText(Tr("Switch between English and Portugues (BR).", "Alterna entre English e Portugues (BR)."))
	elseif k == 12
		SetInfoText(Tr("Easy = more slack. Normal = recommended. Hard = strictest. Applied when the menu closes.", "Facil = mais folga. Normal = recomendado. Hard = o mais duro. Aplicado ao fechar o menu."))
	elseif k == 13
		SetInfoText(Tr("Sets the Stamina, Poise & Posture, Stagger & Behaviors and Special tabs to this preset. Applied when the menu closes.", "Define as abas Estamina, Poise e Postura, Stagger e Behaviors e Especial para este predefinido. Aplicado ao fechar o menu."))
	elseif k == 10
		SetInfoText(Tr("Click to open or close this section.", "Clica para abrir ou fechar esta seccao."))
	elseif k == 2 || k == 3 || k == 9
		SetInfoText(Tr(sInfoEN[r], sInfoPT[r]))
	elseif k == 4 || k == 5 || k == 6
		SetInfoText(GInfo(r))
	endif
EndEvent
