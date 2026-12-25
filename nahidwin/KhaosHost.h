// KhaosHost.h - Integracao completa com KHA-OS API v2 (Skyrim LE, Win32, D3D9 puro).
// Estilo alinhado ao tema do KHA OS (KhaosThemeAPI.h), atlas unico + DrawPrimitiveUP,
// janela arrastavel e redimensionavel, cursor proprio, switches ON(verde)/OFF(vermelho),
// barras deslizantes horizontais, botao Guardar, botao fechar [X], rato + teclado.
#pragma once

#include <windows.h>
#include <d3d9.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cmath>
#include <vector>
#include <string>
#include "KhaosAPI.h"
#include "KhaosThemeAPI.h"

#pragma comment(lib, "gdi32.lib")

namespace KhaosHost
{
	typedef void (*VoidFn)();
	typedef void (*IntFn)(int);
	typedef void (*LogFn)(const char *);

	struct Callbacks
	{
		VoidFn	onConfigChanged;
		VoidFn	onRecoverGame;
		IntFn	onApplyProfile;
		VoidFn	onResetDefaults;
		LogFn	onLog;
	};

	inline Callbacks & Cbs()
	{
		static Callbacks s = { nullptr, nullptr, nullptr, nullptr, nullptr };
		return s;
	}

	inline volatile LONG & HostedFlag() { static volatile LONG s = 0; return s; }
	inline volatile LONG & OpenFlag()   { static volatile LONG s = 0; return s; }
	inline char * IniPathBuf()          { static char s[MAX_PATH] = { 0 }; return s; }

	inline void SetIniPath(const char * path)
	{
		if(path && path[0])
			strncpy_s(IniPathBuf(), MAX_PATH, path, _TRUNCATE);
	}

	inline void SetCallbacks(VoidFn onCfg, VoidFn onRecover, IntFn onProfile, VoidFn onReset, LogFn onLog = nullptr)
	{
		Callbacks & c = Cbs();
		c.onConfigChanged = onCfg;
		c.onRecoverGame   = onRecover;
		c.onApplyProfile  = onProfile;
		c.onResetDefaults = onReset;
		c.onLog           = onLog;
	}

	inline void Log(const char * msg)
	{
		if(Cbs().onLog && msg) Cbs().onLog(msg);
	}

	inline bool Query(KHAOS_PluginInfo * out)
	{
		if(!out || out->structSize < sizeof(KHAOS_PluginInfo) || out->apiVersion < KHAOS_API_VERSION_MIN)
			return false;
		out->apiVersion     = KHAOS_API_VERSION;
		out->structSize     = sizeof(KHAOS_PluginInfo);
		out->flags          = 0;
		out->pluginId       = "nahidwin";
		out->displayName    = "NahIDWin";
		out->category       = "Combat";
		out->dllName        = "NahIDWin.dll";
		out->originalHotkey = "None";
		out->description    = "Poise, Posture, Stamina, Parry e Deflect nativos";
		return true;
	}

	inline void SetHosted(bool hosted)
	{
		InterlockedExchange(&HostedFlag(), hosted ? 1 : 0);
		if(!hosted) InterlockedExchange(&OpenFlag(), 0);
	}

	inline bool IsMenuOpen()
	{
		return InterlockedCompareExchange(&OpenFlag(), 0, 0) != 0;
	}

	// ------------------------------------------------------------------ INI helpers
	inline int ReadIniI(const char * sec, const char * key, int def)
	{
		const char * p = IniPathBuf();
		if(!p[0]) return def;
		return (int)GetPrivateProfileIntA(sec, key, def, p);
	}

	inline float ReadIniF(const char * sec, const char * key, float def)
	{
		const char * p = IniPathBuf();
		if(!p[0]) return def;
		char buf[64] = { 0 };
		char dbuf[64] = { 0 };
		sprintf_s(dbuf, "%.4f", def);
		GetPrivateProfileStringA(sec, key, dbuf, buf, sizeof(buf), p);
		return (float)atof(buf);
	}

	inline void WriteIniI(const char * sec, const char * key, int val)
	{
		const char * p = IniPathBuf();
		if(!p[0]) return;
		char buf[32] = { 0 };
		sprintf_s(buf, "%d", val);
		WritePrivateProfileStringA(sec, key, buf, p);
	}

	inline void WriteIniF(const char * sec, const char * key, float val)
	{
		const char * p = IniPathBuf();
		if(!p[0]) return;
		char buf[32] = { 0 };
		sprintf_s(buf, "%.2f", val);
		WritePrivateProfileStringA(sec, key, buf, p);
	}

	// ------------------------------------------------------------------ Theme (synced from KHA-OS)
	struct Theme
	{
		DWORD bg;
		DWORD header;
		DWORD border;
		DWORD accent;
		DWORD text;
		DWORD muted;
		DWORD btn;
		DWORD btnHover;
		DWORD row;
		DWORD rowSel;
		DWORD track;
		DWORD onBg;
		DWORD offBg;
		DWORD tabBg;
		DWORD tabActive;
		uint32_t lastGen;

		Theme() :
			bg(0xEE141920u),
			header(0xFF1F2732u),
			border(0xFF3E4D60u),
			accent(0xFFD9BE7Fu),
			text(0xFFEDE7D6u),
			muted(0xFF9AA3ADu),
			btn(0xFF2B3746u),
			btnHover(0xFF3C4D63u),
			row(0xAA19202Au),
			rowSel(0xEE263447u),
			track(0xFF0E1319u),
			onBg(0xFF2D6A44u),
			offBg(0xFF7A3232u),
			tabBg(0xFF1C242Fu),
			tabActive(0xFF324863u),
			lastGen(0)
		{}
	};

	inline Theme & Thm() { static Theme s; return s; }

	inline DWORD Float4ToD3D(const float c[4], float overrideAlpha = -1.0f)
	{
		auto clamp255 = [](float v) -> DWORD {
			if(v < 0.0f) v = 0.0f;
			if(v > 1.0f) v = 1.0f;
			return (DWORD)(v * 255.0f + 0.5f);
		};
		const DWORD a = clamp255(overrideAlpha >= 0.0f ? overrideAlpha : c[3]);
		const DWORD r = clamp255(c[0]);
		const DWORD g = clamp255(c[1]);
		const DWORD b = clamp255(c[2]);
		return (a << 24) | (r << 16) | (g << 8) | b;
	}

	inline void RefreshTheme()
	{
		HMODULE khaos = GetModuleHandleA("KHAOS.dll");
		if(!khaos) return;
		auto getGen = (KHAOS_UI_GetThemeGenerationFn)GetProcAddress(khaos, "KHAOS_UI_GetThemeGeneration");
		auto getSnap = (KHAOS_UI_GetThemeSnapshotFn)GetProcAddress(khaos, "KHAOS_UI_GetThemeSnapshot");
		if(!getSnap) return;
		Theme & t = Thm();
		if(getGen)
		{
			const uint32_t gen = getGen();
			if(gen == t.lastGen && t.lastGen != 0) return;
			t.lastGen = gen;
		}
		KHAOS_UI_ThemeSnapshot snap;
		memset(&snap, 0, sizeof(snap));
		snap.apiVersion = KHAOS_UI_THEME_API_VERSION;
		snap.structSize = sizeof(snap);
		if(!getSnap(&snap)) return;
		if(snap.colorCount > KHAOS_UI_COLOR_WINDOW_BG)     t.bg        = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_WINDOW_BG], 0.94f);
		if(snap.colorCount > KHAOS_UI_COLOR_TITLE_BG)      t.header    = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_TITLE_BG], 0.98f);
		if(snap.colorCount > KHAOS_UI_COLOR_BORDER)        t.border    = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_BORDER], 0.95f);
		if(snap.colorCount > KHAOS_UI_COLOR_TEXT)          t.text      = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_TEXT], 1.0f);
		if(snap.colorCount > KHAOS_UI_COLOR_TEXT_DISABLED) t.muted     = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_TEXT_DISABLED], 1.0f);
		if(snap.colorCount > KHAOS_UI_COLOR_BUTTON)        t.btn       = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_BUTTON], 0.95f);
		if(snap.colorCount > KHAOS_UI_COLOR_BUTTON_HOVERED)t.btnHover  = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_BUTTON_HOVERED], 1.0f);
		if(snap.colorCount > KHAOS_UI_COLOR_TAB)           t.tabBg     = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_TAB], 0.90f);
		if(snap.colorCount > KHAOS_UI_COLOR_TAB_ACTIVE)    t.tabActive = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_TAB_ACTIVE], 1.0f);
		if(snap.colorCount > KHAOS_UI_COLOR_SLIDER_GRAB)   t.accent    = Float4ToD3D(snap.colors[KHAOS_UI_COLOR_SLIDER_GRAB], 1.0f);
	}

	// ------------------------------------------------------------------ Menu model
	enum ItemKind : int
	{
		kToggle = 0,
		kFloat  = 1,
		kInt    = 2,
		kChoice = 3,
		kAction = 4
	};

	enum ActionId : int
	{
		kActNone    = 0,
		kActRecover = 1,
		kActReset   = 2,
		kActProfile = 3,
		kActEditHud = 4
	};

	struct MenuItem
	{
		int          tab;
		ItemKind     kind;
		const char * label;
		const char * sec;
		const char * key;
		float        minV;
		float        maxV;
		float        step;
		float        defV;
		const char * fmt;
		const char * const * choices;
		int          choiceCount;
		ActionId     action;
	};

	inline int Lang()
	{
		int l = ReadIniI("Menu", "Language", 0);
		if(l < 0 || l > 2) l = 0;
		return l;
	}

	inline const char * Tr(const char * eng, const char * ptbr, const char * es)
	{
		const int l = Lang();
		if(l == 1) return ptbr;
		if(l == 2) return es;
		return eng;
	}

	inline const char * const * ChoicesLanguage()
	{
		static const char * c[] = { "English", "PT-BR", "Espanol" };
		return c;
	}

	inline const char * const * ChoicesProfile()
	{
		static const char * cEn[] = { "Easy", "Normal", "Hard" };
		static const char * cPt[] = { "Facil", "Normal", "Dificil" };
		static const char * cEs[] = { "Facil", "Normal", "Dificil" };
		const int l = Lang();
		return l == 1 ? cPt : (l == 2 ? cEs : cEn);
	}

	inline const char * const * ChoicesExecStyle()
	{
		static const char * c[] = { "Vanilla/VioLens", "Vanilla + Script", "Kokusen" };
		return c;
	}

	inline const char * const * ChoicesStaggerMode()
	{
		static const char * cEn[] = { "Script (Papyrus)", "Native (DLL)" };
		static const char * cPt[] = { "Script (Papyrus)", "Nativo (DLL)" };
		static const char * cEs[] = { "Script (Papyrus)", "Nativo (DLL)" };
		const int l = Lang();
		return l == 1 ? cPt : (l == 2 ? cEs : cEn);
	}

	inline const char * const * ChoicesHudPreset()
	{
		static const char * en[] = { "RPG Classic" };
		return en;
	}

	// v0.48.0: Estado ao vivo do HUD unificado Kocho + Perilous (preenchido pela DLL)
	struct HudState
	{
		int		show;			// 1 = HUD ligado no INI
		int		preset;			// 0 = RPG Classic
		float	posX;			// 0..100 % da largura
		float	posY;			// 0..100 % da altura
		float	scale;			// 0.6..1.8
		int		kochoActive;	// 1 = mostrar barra Kocho
		float	flow;			// 0..100
		int		tier;			// 0..3 (Kindled/Surging/Apex)
		int		rank;			// 0..9 (F..Z)
		int		combo;			// hits
		int		overdrive;		// 1 = ativo
		float	odRemain;		// segundos
		float	odMax;			// segundos
		int		weaponCls;		// 0=Unarmed, 1=Sword, 2=Dagger, 3=Axe, 4=Mace, 5=Bow, 6=Spellsword
		char	alert[64];		// alerta curto flutuante
		int		alertNeg;		// 1 = vermelho/negativo
		float	alertAlpha;		// 0..1
		int		perilActive;	// 1 = aviso Perilous ativo
		int		perilIsBoss;	// 1 = Perilous de Boss
		float	perilFrac;		// 0..1 progresso do aviso
		float	hudAlpha;		// 0..1 fade global do painel Kocho
	};
	inline HudState & Hud()
	{
		static HudState h = { 1, 0, 84.0f, 76.0f, 1.0f, 0, 0.0f, 0, 0, 0, 0, 0.0f, 8.0f, 0, {0}, 0, 0.0f, 0, 0, 0.0f, 0.0f };
		return h;
	}
	inline void SetHudState(const HudState & s) { Hud() = s; }

	inline int TabCount() { return 6; }
	inline const char * TabName(int tab)
	{
		switch(tab)
		{
			case 0: return Tr("General",       "Geral",         "General");
			case 1: return "Parry/Block";
			case 2: return Tr("Poise/Posture", "Poise/Postura", "Poise/Postura");
			case 3: return Tr("Stamina",       "Estamina",      "Estamina");
			case 4: return Tr("Advanced",      "Avancado",      "Avanzado");
			case 5: return Tr("Special",       "Especial",      "Especial");
		}
		return "";
	}

	inline const std::vector<MenuItem> & Items()
	{
		static std::vector<MenuItem> list;
		static int builtLang = -1;
		const int curLang = Lang();
		if(!list.empty() && builtLang == curLang) return list;
		list.clear();
		builtLang = curLang;

		// Tab 0: General
		list.push_back({ 0, kChoice, Tr("Language",                  "Idioma",                    "Idioma"),                  "Menu",          "Language",            0, 2, 1, 0, nullptr, ChoicesLanguage(), 3, kActNone });
		list.push_back({ 0, kToggle, Tr("Mod enabled",               "Mod ativo",                 "Mod activo"),              "Interruptores", "Mod",                 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 0, kChoice, Tr("Difficulty profile",        "Perfil de dificuldade",     "Perfil de dificultad"),    "Difficulty",    "Profile",             0, 2, 1, 1, nullptr, ChoicesProfile(), 3, kActProfile });
		list.push_back({ 0, kToggle, Tr("Difficulty: Player",        "Dificuldade: Player",       "Dificultad: Player"),      "Difficulty",    "ManagePlayerDamage",  0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 0, kInt,    Tr("Player dmg taken",          "Dano recebido (Player)",    "Dano recibido (Player)"),  "Difficulty",    "PlayerDamagePercent", 1, 500, 5, 100, "%d%%", nullptr, 0, kActNone });
		list.push_back({ 0, kToggle, Tr("Difficulty: NPC",           "Dificuldade: NPC",          "Dificultad: NPC"),         "Difficulty",    "ManageNpcDamage",     0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 0, kInt,    Tr("NPC dmg taken",             "Dano recebido (NPC)",       "Dano recibido (NPC)"),     "Difficulty",    "NpcDamagePercent",    1, 500, 5, 100, "%d%%", nullptr, 0, kActNone });
		list.push_back({ 0, kChoice, Tr("Execution mode",            "Execucoes (modalidade)",    "Ejecuciones (modo)"),      "Execution",     "Style",               0, 2, 1, 0, nullptr, ChoicesExecStyle(), 3, kActNone });
		list.push_back({ 0, kToggle, Tr("Execute with E key",        "Executar com tecla E",      "Ejecutar con tecla E"),    "Interruptores", "ExecuteKey",          0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 0, kAction, Tr("Recover / restore game",    "Recuperar / restaurar jogo","Recuperar / restaurar"),   "",              "",                    0, 0, 0, 0, nullptr, nullptr, 0, kActRecover });

		// Tab 1: Parry & Block
		list.push_back({ 1, kToggle, Tr("Parry enabled",             "Parry ativo",               "Parry activo"),            "Interruptores", "Parry",                          0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("Parry window",              "Janela de parry",           "Ventana de parry"),        "Parry",         "WindowMs",                       100, 2000, 50, 1200, "%d ms", nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("Perfect parry window",      "Janela parry perfeito",     "Ventana parry perfecto"),  "Parry",         "PerfectWindowMs",                50, 400, 25, 150, "%d ms", nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Attacker stagger lv.1",     "Stagger niv.1 atacante",    "Stagger niv.1 atacante"),  "Parry",         "AttackerStagger",                0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Bash counter (parry by bash)","Contra-golpe por bash",   "Contragolpe por bash"),    "Parry",         "BashCounter",                    0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("Bash counter window",       "Janela do contra-golpe",    "Ventana del contragolpe"), "Parry",         "BashCounterWindowMs",            100, 800, 25, 350, "%d ms", nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("NPC parry",                 "Parry dos NPC",             "Parry de los NPC"),        "NpcParry",      "Enabled",                        0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("NPC parry chance (%)",      "Chance de parry do NPC (%)", "Prob. parry NPC (%)"), "NpcParry",    "ChancePercent",                  0, 100, 5, 30, "%d", nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("NPC perfect parry window",  "Janela parry perfeito NPC", "Ventana parry perfecto NPC"), "NpcParry",   "PerfectWindowMs",                50, 300, 25, 100, "%d ms", nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("NPC parry window",          "Janela de parry do NPC",    "Ventana de parry del NPC"), "NpcParry",     "NormalWindowMs",                 200, 800, 50, 400, "%d ms", nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("NPC reactive block",        "Bloqueio reactivo NPC",     "Bloqueo reactivo NPC"),    "NpcParry",      "ReactiveBlock",                  0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("NPC reactive block chance (%)", "Chance bloqueio reactivo (%)", "Prob. bloqueo reactivo (%)"),  "NpcParry",      "ReactiveChancePercent",          0, 100, 5, 35, "%d", nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Continuous deflect (magic)","Deflect continuo (magia)",  "Deflect continuo (magia)"),"Interruptores", "Deflect",                        0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Recast deflected spell",    "Relancar magia (recast)",   "Relanzar magia (recast)"), "Magic",         "DeflectRecast",                  0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Deflect shouts/diseases/abilities","Deflect gritos/doencas/habilidades","Deflect gritos/enfermedades/habilidades"), "Magic",         "DeflectAllTypes",                  0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Dispel effects on raise",   "Dissipar efeitos ao defender", "Disipar efectos al defender"), "Magic",    "DeflectDispelOnRaise",           0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kInt,    Tr("Deflect poise/posture return","Poise/postura devolvido",   "Poise/postura devuelto"),          "Magic",         "DeflectReflectPct",              0, 100, 5, 35, "%d%%", nullptr, 0, kActNone });
		list.push_back({ 1, kFloat,  Tr("Stamina recovered on parry","Estamina recup. no parry",  "Estamina recup. en parry"),"Parry",         "DefenderStaminaRecoverFraction", 0.0f, 1.0f, 0.05f, 0.30f, "%.0f%%", nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Native sounds",             "Sons nativos",              "Sonidos nativos"),         "Parry",         "NativeSound",                    0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 1, kToggle, Tr("Sparks (parry only)",       "Faiscas (so no parry)",     "Chispas (solo parry)"),    "Parry",         "Effects",                        0, 1, 1, 1, nullptr, nullptr, 0, kActNone });

		// Tab 2: Poise & Posture
		list.push_back({ 2, kToggle, Tr("Player poise",              "Poise no jogador",          "Poise en jugador"),        "Interruptores", "Player",          0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 2, kToggle, Tr("NPC poise",                 "Poise nos NPCs",            "Poise en NPCs"),           "Interruptores", "NPCs",            0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 2, kToggle, Tr("Posture enabled",           "Postura ativa",             "Postura activa"),          "Interruptores", "Posture",         0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 2, kFloat,  Tr("Posture difficulty",        "Dificuldade de postura",    "Dificultad de postura"),   "Posture",       "Difficulty",      0.25f, 3.0f, 0.05f, 1.0f, "x%.2f", nullptr, 0, kActNone });
		list.push_back({ 2, kFloat,  Tr("Guard break damage",        "Dano de guard break",       "Dano de guard break"),     "GuardBreak",    "DamageMult",      1.0f, 3.0f, 0.05f, 1.1f, "x%.2f", nullptr, 0, kActNone });
		list.push_back({ 2, kFloat,  Tr("Player max poise scale",     "Escala do poise do jogador", "Escala poise jugador"),   "Poise",         "MaxScalePlayer",  0.5f, 6.0f, 0.1f, 2.5f, "x%.1f", nullptr, 0, kActNone });
		list.push_back({ 2, kFloat,  Tr("Bleedout / break time",     "Bleedout / exaustao",       "Bleedout / agotamiento"),  "Posture",       "BleedOutSeconds", 1.0f, 10.0f, 0.5f, 4.0f, "%.1f s", nullptr, 0, kActNone });
		list.push_back({ 2, kToggle, Tr("Manage resistances",        "Gerir resistencias",        "Gestionar resistencias"),  "Resist",        "ManageResistances", 0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 2, kInt,    Tr("Max magic/elem resist",     "Resist. magica/elem max",   "Resist. magica max"),      "Resist",        "MaxResistance",     0, 100, 1, 85, "%d%%", nullptr, 0, kActNone });
		list.push_back({ 2, kInt,    Tr("Max armor rating",          "Armadura maxima",           "Armadura maxima"),         "Resist",        "MaxArmorRating",    0, 100, 1, 80, "%d%%", nullptr, 0, kActNone });
		list.push_back({ 2, kInt,    Tr("Shield block base",         "Base bloq. escudo",         "Base bloq. escudo"),       "Resist",        "ShieldBlockBase",   0, 100, 5, 20, "%d%%", nullptr, 0, kActNone });
		list.push_back({ 2, kInt,    Tr("Weapon block base",         "Base bloq. arma",           "Base bloq. arma"),         "Resist",        "WeaponBlockBase",   0, 100, 5, 10, "%d%%", nullptr, 0, kActNone });
		list.push_back({ 2, kInt,    Tr("Block cap (max)",           "Teto de bloqueio (max)",    "Limite bloqueo (max)"),    "Resist",        "BlockMax",          0, 100, 5, 80, "%d%%", nullptr, 0, kActNone });

		// Tab 3: Stamina & Bow Charge
		list.push_back({ 3, kToggle, Tr("Stamina system",            "Sistema de estamina",       "Sistema de estamina"),     "Interruptores", "Stamina",          0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 3, kToggle, Tr("Engine hook: attack cost (restart)","Gancho motor: custo golpe (reiniciar)","Gancho motor: coste golpe (reiniciar)"), "Engine", "CostHook", 0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 3, kToggle, Tr("Engine hook: regen (restart)","Gancho motor: regen (reiniciar)","Gancho motor: regen (reiniciar)"), "Engine", "RegenHook", 0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 3, kToggle, Tr("Own regen",                 "Regeneracao propria",       "Regeneracion propia"),     "Stamina",       "OwnRegen",         0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Player regen rate",         "Taxa regen jogador",        "Tasa regen jugador"),      "Stamina",       "PlayerStaminaRate",0.5f, 20.0f, 0.5f, 5.0f, "%.1f/s", nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Neutral regen mult",        "Regen neutro (mult)",       "Regen neutro (mult)"),     "Stamina",       "RegenNeutralMult", 1.0f, 2.5f, 0.05f, 1.40f, "x%.2f", nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Blocking regen mult",       "Regen a bloquear (mult)",   "Regen bloqueando (mult)"), "Stamina",       "RegenBlockMult",   0.0f, 1.0f, 0.05f, 0.35f, "x%.2f", nullptr, 0, kActNone });
		list.push_back({ 3, kInt,    Tr("Post-attack regen pause",   "Pausa regen pos-ataque",    "Pausa regen tras golpe"),  "Stamina",       "RegenPostAttackMs",0, 3000, 100, 1000, "%d ms", nullptr, 0, kActNone });
		list.push_back({ 3, kToggle, Tr("Weapon weight cost",        "Custo por peso da arma",    "Costo por peso arma"),     "Stamina",       "WeightCost",       0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Base swing cost",           "Custo base por golpe",      "Costo base por golpe"),    "Stamina",       "SwingBase",        0.0f, 30.0f, 0.5f, 5.0f, "%.1f", nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Cost per weight",           "Custo por peso",            "Costo por peso"),          "Stamina",       "SwingPerWeight",   0.0f, 3.0f, 0.05f, 0.75f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Power attack mult",         "Mult. ataque forte",        "Mult. ataque fuerte"),     "Stamina",       "PowerMult",        1.0f, 3.0f, 0.05f, 1.40f, "x%.2f", nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Bash stamina mult",         "Mult. bash",                "Mult. bash"),              "Stamina",       "BashWeightMult",   0.5f, 3.0f, 0.05f, 1.35f, "x%.2f", nullptr, 0, kActNone });
		list.push_back({ 3, kToggle, Tr("Bow charge stamina",        "Charge bow (estamina)",     "Charge bow (estamina)"),   "Stamina",       "BowEnabled",       0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Bow draw cost",             "Custo puxar arco",          "Costo tensar arco"),       "Stamina",       "BowDrawCost",      0.0f, 50.0f, 1.0f, 15.0f, "%.0f", nullptr, 0, kActNone });
		list.push_back({ 3, kInt,    Tr("Bow charge delay",          "Atraso charge arco",        "Retraso carga arco"),      "Stamina",       "BowChargeDelayMs", 0, 2000, 100, 600, "%d ms", nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Bow drain / sec",           "Dreno arco / seg",          "Drenaje arco / seg"),      "Stamina",       "BowDrainPerSec",   1.0f, 40.0f, 1.0f, 10.0f, "%.0f/s", nullptr, 0, kActNone });
		list.push_back({ 3, kFloat,  Tr("Bow max dmg mult",          "Mult. dano max arco",       "Mult. dano max arco"),     "Stamina",       "BowMaxDmgMult",    1.0f, 3.0f, 0.05f, 1.60f, "x%.2f", nullptr, 0, kActNone });
		list.push_back({ 3, kToggle, Tr("Charge NPC swings",         "Cobrar golpes de NPC",      "Cobrar golpes NPC"),       "Stamina",       "NpcSwingCharge",   0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 3, kToggle, Tr("Zero vanilla costs",        "Zerar custos vanilla",      "Anular costos vanilla"),   "Stamina",       "ZeroVanillaCosts", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });

		// Tab 4: Advanced
		list.push_back({ 4, kChoice, Tr("Stagger mode",              "Modo de stagger",           "Modo de stagger"),         "Stagger",       "StaggerMode",         0, 1, 1, 1, nullptr, ChoicesStaggerMode(), 2, kActNone });
		list.push_back({ 4, kInt,    Tr("Stagger cap (giants/draugr)", "Limite stagger (gigantes/draugr)", "Limite stagger (gigantes/draugr)"), "Stagger", "NoFallMaxLevel", 0, 3, 1, 0, "%d", nullptr, 0, kActNone });
		list.push_back({ 4, kToggle, Tr("Maxsu/DBH events",          "Maxsu/DBH eventos",         "Eventos Maxsu/DBH"),       "Parry",         "BlockReactEvents",    0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 4, kToggle, Tr("Zero damage pre-engine",    "Zerar dano pre-motor",      "Anular dano pre-motor"),   "Parry",         "NoDamage",            0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 4, kToggle, Tr("Deflect needs prior parry", "Deflect exige parry antes", "Deflect exige parry"),     "Magic",         "DeflectRequireParry", 0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 4, kToggle, Tr("Diagnostic logging",        "Diagnostico no log",        "Diagnostico en log"),      "Diagnostics",   "Enabled",             0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 4, kAction, Tr("Reset INI defaults",        "Repor padroes do INI",      "Restablecer INI"),         "",              "",                    0, 0, 0, 0, nullptr, nullptr, 0, kActReset });

		// Tab 5: Special (Kocho + HUD unificado + Perilous)
		list.push_back({ 5, kToggle, Tr("Kocho enabled",             "Kocho ativo",               "Kocho activo"),            "Interruptores", "Kocho",               0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Kocho auto-overdrive",      "Kocho overdrive auto",      "Kocho overdrive auto"),    "Kocho",         "AutoOverdrive",       0, 1, 1, 0, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Kocho max damage bonus (%)", "Kocho bonus dano max (%)",  "Kocho bono dano max (%)"), "Kocho",         "DamageBonusPercent",  0.0f, 100.0f, 5.0f, 35.0f, "%.0f", nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Sword passive (Riposte Tempo)", "Passiva Espada (Riposte)", "Pasiva Espada (Riposte)"), "Kocho", "PassiveSword", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Dagger passive (Lethal Chain)", "Passiva Punhal (Lethal Chain)", "Pasiva Daga (Lethal Chain)"), "Kocho", "PassiveDagger", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Axe passive (Hemorrhage)", "Passiva Machado (Hemorrhage)", "Pasiva Hacha (Hemorrhage)"), "Kocho", "PassiveAxe", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Mace passive (Armor Sunder)", "Passiva Maca (Armor Sunder)", "Pasiva Maza (Armor Sunder)"), "Kocho", "PassiveMace", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Bow passive (Deadeye)", "Passiva Arco (Deadeye)", "Pasiva Arco (Deadeye)"), "Kocho", "PassiveBow", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Spellsword passive (Arcane Surge)", "Passiva Spellsword (Arcane Surge)", "Pasiva Spellsword (Arcane Surge)"), "Kocho", "PassiveSpellsword", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Unarmed passive (Martial Rhythm)", "Passiva Punhos (Martial Rhythm)", "Pasiva Puños (Martial Rhythm)"), "Kocho", "PassiveUnarmed", 0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Overdrive passive boost (x)", "Reforco das passivas na Sobrecarga (x)", "Refuerzo de pasivas en Sobrecarga (x)"), "Kocho", "PassiveAmpOverdrive", 1.0f, 3.0f, 0.05f, 1.5f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Apex (tier 3) passive boost (x)", "Reforco das passivas no nivel 3 (x)", "Refuerzo de pasivas en nivel 3 (x)"), "Kocho", "PassiveAmpApex", 1.0f, 3.0f, 0.05f, 1.25f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Unified HUD",               "HUD unificado",             "HUD unificado"),           "Kocho",         "HudEnabled",          0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kAction, Tr("Edit HUD (drag/pad)",       "Editar HUD (rato/pad)",     "Editar HUD (raton/pad)"),  "",              "",                    0, 0, 0, 0, nullptr, nullptr, 0, kActEditHud });
		list.push_back({ 5, kChoice, Tr("HUD preset",                "Preset do HUD",             "Preset del HUD"),          "Kocho",         "HudPreset",           0, 0, 1, 0, nullptr, ChoicesHudPreset(), 1, kActNone });
		list.push_back({ 5, kFloat,  Tr("HUD X (%)",                 "HUD X (%)",                 "HUD X (%)"),               "Kocho",         "HudPosX",             5.0f, 95.0f, 1.0f, 84.0f, "%.0f", nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("HUD Y (%)",                 "HUD Y (%)",                 "HUD Y (%)"),               "Kocho",         "HudPosY",             5.0f, 95.0f, 1.0f, 76.0f, "%.0f", nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("HUD scale (%)",             "Escala do HUD (%)",         "Escala del HUD (%)"),      "Kocho",         "HudScale",            60.0f, 180.0f, 5.0f, 100.0f, "%.0f", nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Perilous attacks",          "Ataques Perilous",          "Ataques Perilous"),        "Interruptores", "Perilous",            0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kInt,    Tr("Perilous NPC chance (%)",   "Chance Perilous NPC (%)",   "Prob Perilous NPC (%)"),   "Perilous",      "ChancePercent",       0, 100, 1, 15, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kInt,    Tr("Perilous boss chance (%)",  "Chance Perilous boss (%)",  "Prob Perilous jefe (%)"),  "Perilous",      "BossChancePercent",   0, 100, 1, 35, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Perilous dmg mult",         "Perilous mult dano",        "Perilous mult dano"),      "Perilous",      "DamageMult",          1.0f, 4.0f, 0.1f, 1.5f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Perilous boss dmg mult",    "Perilous dano boss",        "Perilous dano jefe"),      "Perilous",      "BossDamageMult",      1.0f, 5.0f, 0.1f, 2.0f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Perilous poise mult",       "Perilous mult poise",       "Perilous mult poise"),     "Perilous",      "PoiseMult",           1.0f, 4.0f, 0.1f, 1.5f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Perilous breaks guard",      "Perilous quebra a guarda",  "Perilous rompe guardia"),  "Perilous",      "GuardBreak",          0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Perilous posture mult",     "Perilous mult postura",     "Perilous mult postura"),   "Perilous",      "PostureMult",         1.0f, 4.0f, 0.1f, 1.5f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Perilous sound",            "Som Perilous",              "Sonido Perilous"),         "Perilous",      "SoundEnabled",        0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kToggle, Tr("Perilous slow-mo",          "Slow-mo Perilous",          "Slow-mo Perilous"),        "Perilous",      "SlowMoEnabled",       0, 1, 1, 1, nullptr, nullptr, 0, kActNone });
		list.push_back({ 5, kFloat,  Tr("Slow-mo speed",             "Velocidade slow-mo",        "Velocidad slow-mo"),       "Perilous",      "SlowMoMult",          0.15f, 1.0f, 0.05f, 0.35f, "%.2f", nullptr, 0, kActNone });
		list.push_back({ 5, kInt,    Tr("Slow-mo duration (ms)",     "Duracao slow-mo (ms)",      "Duracion slow-mo (ms)"),   "Perilous",      "SlowMoMs",            100, 1500, 50, 450, nullptr, nullptr, 0, kActNone });

		return list;
	}

	inline std::vector<int> TabItems(int tab)
	{
		std::vector<int> out;
		const std::vector<MenuItem> & all = Items();
		for(size_t i = 0; i < all.size(); i++)
			if(all[i].tab == tab) out.push_back((int)i);
		return out;
	}

	// ------------------------------------------------------------------ State & Geometry
	struct MenuState
	{
		int   tab;
		int   selected;
		int   scroll;
		int   panelX, panelY, panelW, panelH;
		bool  positioned;
		bool  draggingMove;
		bool  draggingResize;
		bool  hudEditMode;
		bool  hudDragMove;
		bool  hudDragResize;
		float hudEditDX, hudEditDY;
		float hudEditStartScale;
		int   hudEditStartX, hudEditStartY;
		float hudBackupX, hudBackupY, hudBackupScale;
		DWORD hudPadLastTick;
		int   activeSliderIdx; // index into Items(), or -1
		int   dragDX, dragDY;
		int   resizeStartW, resizeStartH, resizeStartX, resizeStartY;
		int   mouseX, mouseY;
		int   screenW, screenH;
		bool  savedFlash;
		char  status[96];
		DWORD statusUntil;
		SHORT polledKeys[256];
		bool  polledLmb;
		UINT  holdVk;
		DWORD holdStartTick;
		DWORD holdLastTick;
		int   padHoldDir;
		DWORD padHoldStartTick;
		DWORD padHoldLastTick;

		// Atlas (16x8 cells of 32x32 -> 512x256, cell 127 = solid white)
		IDirect3DDevice9 *  fontDevice;
		IDirect3DTexture9 * atlas;
		float               advance[128];

		MenuState() :
			tab(0), selected(0), scroll(0),
			panelX(0), panelY(0), panelW(700), panelH(500),
			positioned(false), draggingMove(false), draggingResize(false),
			hudEditMode(false), hudDragMove(false), hudDragResize(false),
			hudEditDX(0.0f), hudEditDY(0.0f), hudEditStartScale(100.0f),
			hudEditStartX(0), hudEditStartY(0),
			hudBackupX(84.0f), hudBackupY(76.0f), hudBackupScale(100.0f),
			hudPadLastTick(0),
			activeSliderIdx(-1), dragDX(0), dragDY(0),
			resizeStartW(700), resizeStartH(500), resizeStartX(0), resizeStartY(0),
			mouseX(640), mouseY(360), screenW(1280), screenH(720),
			savedFlash(false), statusUntil(0), polledLmb(false),
			holdVk(0), holdStartTick(0), holdLastTick(0),
			padHoldDir(0), padHoldStartTick(0), padHoldLastTick(0),
			fontDevice(nullptr), atlas(nullptr)
		{
			status[0] = 0;
			memset(polledKeys, 0, sizeof(polledKeys));
			for(int i = 0; i < 128; i++) advance[i] = 10.0f;
		}
	};

	inline MenuState & St() { static MenuState s; return s; }

	inline void SetStatus(const char * msg)
	{
		MenuState & st = St();
		strncpy_s(st.status, sizeof(st.status), msg ? msg : "", _TRUNCATE);
		st.statusUntil = GetTickCount() + 2600;
	}

	inline void ToggleMenu()
	{
		const LONG prev = InterlockedCompareExchange(&OpenFlag(), 0, 0);
		const LONG next = prev ? 0 : 1;
		InterlockedExchange(&OpenFlag(), next);
		MenuState & st = St();
		st.draggingMove = false;
		st.draggingResize = false;
		st.hudEditMode = false;
		st.hudDragMove = false;
		st.hudDragResize = false;
		st.activeSliderIdx = -1;
		st.savedFlash = false;
		if(next)
		{
			// Limpa estado anterior das teclas para evitar disparo imediato ao abrir
			for(int i = 0; i < 256; i++) st.polledKeys[i] = GetAsyncKeyState(i);
			st.polledLmb = (GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0;
		}
	}

	inline void CloseMenu()
	{
		MenuState & st = St();
		st.draggingMove = false;
		st.draggingResize = false;
		st.activeSliderIdx = -1;
		InterlockedExchange(&OpenFlag(), 0);
	}

	inline void NotifyChanged()
	{
		if(Cbs().onConfigChanged) Cbs().onConfigChanged();
	}

	inline float ReadValue(const MenuItem & it)
	{
		if(it.kind == kFloat) return ReadIniF(it.sec, it.key, it.defV);
		return (float)ReadIniI(it.sec, it.key, (int)it.defV);
	}

	inline void WriteValue(const MenuItem & it, float v)
	{
		if(it.kind == kAction)
		{
			if(it.action == kActRecover && Cbs().onRecoverGame) { Cbs().onRecoverGame(); SetStatus("Jogo recuperado / estados limpos."); }
			else if(it.action == kActReset && Cbs().onResetDefaults) { Cbs().onResetDefaults(); SetStatus("Padroes do INI repostos."); }
			return;
		}
		if(it.kind == kToggle)
		{
			WriteIniI(it.sec, it.key, v != 0.0f ? 1 : 0);
		}
		else if(it.kind == kFloat)
		{
			if(v < it.minV) v = it.minV;
			if(v > it.maxV) v = it.maxV;
			WriteIniF(it.sec, it.key, v);
		}
		else if(it.kind == kInt || it.kind == kChoice)
		{
			int iv = (int)floorf(v + 0.5f);
			if(iv < (int)it.minV) iv = (int)it.minV;
			if(iv > (int)it.maxV) iv = (int)it.maxV;
			WriteIniI(it.sec, it.key, iv);
			if(it.action == kActProfile && Cbs().onApplyProfile)
			{
				Cbs().onApplyProfile(iv);
				SetStatus("Perfil de dificuldade aplicado.");
				return;
			}
		}
		St().savedFlash = false;
		NotifyChanged();
	}

	inline void ClampAndSaveHud(float px, float py, float scPct)
	{
		if(px < 5.0f) px = 5.0f; if(px > 95.0f) px = 95.0f;
		if(py < 5.0f) py = 5.0f; if(py > 95.0f) py = 95.0f;
		if(scPct < 60.0f) scPct = 60.0f; if(scPct > 180.0f) scPct = 180.0f;
		WriteIniF("Kocho", "HudPosX", px);
		WriteIniF("Kocho", "HudPosY", py);
		WriteIniF("Kocho", "HudScale", scPct);
		Hud().posX = px;
		Hud().posY = py;
		Hud().scale = scPct / 100.0f;
		NotifyChanged();
	}

	inline void EnterHudEdit()
	{
		MenuState & st = St();
		st.hudEditMode = true;
		st.hudDragMove = false;
		st.hudDragResize = false;
		st.hudBackupX = ReadIniF("Kocho", "HudPosX", 84.0f);
		st.hudBackupY = ReadIniF("Kocho", "HudPosY", 76.0f);
		st.hudBackupScale = ReadIniF("Kocho", "HudScale", 100.0f);
		Hud().posX = st.hudBackupX;
		Hud().posY = st.hudBackupY;
		Hud().scale = st.hudBackupScale / 100.0f;
		Hud().show = 1;
		WriteIniI("Kocho", "HudEnabled", 1);
		NotifyChanged();
	}

	inline void ExitHudEdit(bool save)
	{
		MenuState & st = St();
		if(!save) ClampAndSaveHud(st.hudBackupX, st.hudBackupY, st.hudBackupScale);
		else ClampAndSaveHud(Hud().posX, Hud().posY, Hud().scale * 100.0f);
		st.hudEditMode = false;
		st.hudDragMove = false;
		st.hudDragResize = false;
		SetStatus(save ? Tr("HUD saved.", "HUD guardado.", "HUD guardado.") : Tr("HUD canceled.", "HUD cancelado.", "HUD cancelado."));
	}

	struct PadState { DWORD pkt; WORD buttons; BYTE lt; BYTE rt; SHORT lx; SHORT ly; SHORT rx; SHORT ry; };
	typedef DWORD (WINAPI * XInputGetStateFn)(DWORD, PadState *);
	inline XInputGetStateFn GetXInputFn()
	{
		static bool tried = false;
		static XInputGetStateFn fn = nullptr;
		if(!tried)
		{
			tried = true;
			const char * dlls[] = { "xinput1_4.dll", "xinput1_3.dll", "xinput9_1_0.dll" };
			for(int i = 0; i < 3 && !fn; i++)
			{
				HMODULE m = LoadLibraryA(dlls[i]);
				if(m) fn = (XInputGetStateFn)GetProcAddress(m, "XInputGetState");
			}
		}
		return fn;
	}

	inline void StepItem(const MenuItem & it, int dir)
	{
		if(it.kind == kAction)
		{
			if(it.action == kActEditHud) { EnterHudEdit(); return; }
			WriteValue(it, 0.0f);
			return;
		}
		if(it.kind == kToggle)
		{
			const int cur = ReadIniI(it.sec, it.key, (int)it.defV);
			WriteValue(it, cur ? 0.0f : 1.0f);
			return;
		}
		if(it.kind == kChoice)
		{
			int cur = ReadIniI(it.sec, it.key, (int)it.defV);
			const int step = (dir < 0) ? -1 : 1;
			cur = (cur + step + it.choiceCount) % it.choiceCount;
			WriteValue(it, (float)cur);
			return;
		}
		float cur = ReadValue(it);
		cur += (dir < 0 ? -it.step : it.step);
		WriteValue(it, cur);
	}

	inline void FormatValue(const MenuItem & it, char * out, size_t outSz)
	{
		if(it.kind == kToggle)
		{
			const int v = ReadIniI(it.sec, it.key, (int)it.defV);
			sprintf_s(out, outSz, "%s", v ? "ON" : "OFF");
		}
		else if(it.kind == kFloat)
		{
			const float v = ReadIniF(it.sec, it.key, it.defV);
			if(it.fmt && strstr(it.fmt, "%%")) sprintf_s(out, outSz, it.fmt, v * 100.0f);
			else sprintf_s(out, outSz, it.fmt ? it.fmt : "%.2f", v);
		}
		else if(it.kind == kInt)
		{
			const int v = ReadIniI(it.sec, it.key, (int)it.defV);
			sprintf_s(out, outSz, it.fmt ? it.fmt : "%d", v);
		}
		else if(it.kind == kChoice)
		{
			int v = ReadIniI(it.sec, it.key, (int)it.defV);
			if(v < 0) v = 0;
			if(v >= it.choiceCount) v = it.choiceCount - 1;
			sprintf_s(out, outSz, "%s", it.choices[v]);
		}
		else
		{
			sprintf_s(out, outSz, "%s", Tr("Run", "Executar", "Ejecutar"));
		}
	}

	// ------------------------------------------------------------------ D3D9 single-atlas renderer
	static const int   kCell   = 32;
	static const int   kCols   = 16;
	static const int   kRows   = 8;
	static const int   kAtlasW = kCell * kCols;
	static const int   kAtlasH = kCell * kRows;
	static const int   kSolid  = 127;
	static const DWORD kFvf    = D3DFVF_XYZRHW | D3DFVF_DIFFUSE | D3DFVF_TEX1;

	struct Vert
	{
		float x, y, z, rhw;
		DWORD color;
		float u, v;
	};

	inline std::vector<Vert> & Verts() { static std::vector<Vert> v; return v; }

	inline void AddQuad(float x, float y, float w, float h, DWORD col, float u0, float v0, float u1, float v1)
	{
		std::vector<Vert> & vb = Verts();
		const Vert a = { x,     y,     0.0f, 1.0f, col, u0, v0 };
		const Vert b = { x + w, y,     0.0f, 1.0f, col, u1, v0 };
		const Vert c = { x,     y + h, 0.0f, 1.0f, col, u0, v1 };
		const Vert d = { x + w, y + h, 0.0f, 1.0f, col, u1, v1 };
		vb.push_back(a); vb.push_back(b); vb.push_back(c);
		vb.push_back(b); vb.push_back(d); vb.push_back(c);
	}

	inline void AddTri(float x0, float y0, float x1, float y1, float x2, float y2, DWORD col)
	{
		const float su = ((kSolid % kCols) * kCell + kCell * 0.5f) / (float)kAtlasW;
		const float sv = ((kSolid / kCols) * kCell + kCell * 0.5f) / (float)kAtlasH;
		std::vector<Vert> & vb = Verts();
		vb.push_back({ x0, y0, 0.0f, 1.0f, col, su, sv });
		vb.push_back({ x1, y1, 0.0f, 1.0f, col, su, sv });
		vb.push_back({ x2, y2, 0.0f, 1.0f, col, su, sv });
	}

	inline void AddRect(float x, float y, float w, float h, DWORD col)
	{
		const float su = ((kSolid % kCols) * kCell + kCell * 0.5f) / (float)kAtlasW;
		const float sv = ((kSolid / kCols) * kCell + kCell * 0.5f) / (float)kAtlasH;
		AddQuad(x, y, w, h, col, su, sv, su, sv);
	}

	inline void AddBorder(float x, float y, float w, float h, float t, DWORD col)
	{
		AddRect(x, y, w, t, col);
		AddRect(x, y + h - t, w, t, col);
		AddRect(x, y, t, h, col);
		AddRect(x + w - t, y, t, h, col);
	}

	inline float MeasureText(const char * text, float sizePx)
	{
		if(!text) return 0.0f;
		const MenuState & st = St();
		const float scale = sizePx / 22.0f;
		float w = 0.0f;
		for(const char * p = text; *p; ++p)
		{
			unsigned char ch = (unsigned char)*p;
			if(ch < 32 || ch > 126) ch = '?';
			w += st.advance[ch] * scale;
		}
		return w;
	}

	inline void AddText(float x, float y, DWORD col, const char * text, float sizePx = 15.0f)
	{
		if(!text || !text[0]) return;
		const MenuState & st = St();
		const float scale = sizePx / 22.0f;
		const float chW = (float)kCell * scale;
		const float chH = (float)kCell * scale;
		float cx = x;
		for(const char * p = text; *p; ++p)
		{
			unsigned char ch = (unsigned char)*p;
			if(ch < 32 || ch > 126) ch = '?';
			const int colI = ch % kCols;
			const int rowI = ch / kCols;
			const float u0 = (float)(colI * kCell) / (float)kAtlasW;
			const float v0 = (float)(rowI * kCell) / (float)kAtlasH;
			const float u1 = (float)((colI + 1) * kCell) / (float)kAtlasW;
			const float v1 = (float)((rowI + 1) * kCell) / (float)kAtlasH;
			AddQuad(cx, y, chW, chH, col, u0, v0, u1, v1);
			cx += st.advance[ch] * scale;
		}
	}

	inline void AddCursor(float mx, float my)
	{
		// Seta com contorno escuro + miolo branco
		AddTri(mx, my, mx, my + 19.0f, mx + 13.0f, my + 13.0f, 0xFF000000u);
		AddTri(mx + 1.2f, my + 2.5f, mx + 1.2f, my + 16.5f, mx + 10.6f, my + 12.2f, 0xFFFFFFFFu);
	}

	inline bool BuildAtlas(IDirect3DDevice9 * dev)
	{
		MenuState & st = St();
		if(st.atlas && st.fontDevice == dev) return true;
		if(st.atlas) { st.atlas->Release(); st.atlas = nullptr; }
		st.fontDevice = dev;

		HDC dc = CreateCompatibleDC(nullptr);
		if(!dc) return false;
		BITMAPINFO info;
		memset(&info, 0, sizeof(info));
		info.bmiHeader.biSize        = sizeof(BITMAPINFOHEADER);
		info.bmiHeader.biWidth       = kAtlasW;
		info.bmiHeader.biHeight      = -kAtlasH;
		info.bmiHeader.biPlanes      = 1;
		info.bmiHeader.biBitCount    = 32;
		info.bmiHeader.biCompression = BI_RGB;

		void * bits = nullptr;
		HBITMAP bmp = CreateDIBSection(dc, &info, DIB_RGB_COLORS, &bits, nullptr, 0);
		if(!bmp || !bits) { DeleteDC(dc); return false; }

		HGDIOBJ oldBmp = SelectObject(dc, bmp);
		HFONT font = CreateFontW(-22, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
			OUT_TT_PRECIS, CLIP_DEFAULT_PRECIS, ANTIALIASED_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Segoe UI");
		if(!font) font = CreateFontW(-22, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
			OUT_TT_PRECIS, CLIP_DEFAULT_PRECIS, ANTIALIASED_QUALITY, DEFAULT_PITCH | FF_DONTCARE, L"Arial");
		HGDIOBJ oldFont = font ? SelectObject(dc, font) : nullptr;
		SetBkMode(dc, TRANSPARENT);
		SetTextColor(dc, RGB(255, 255, 255));
		memset(bits, 0, (size_t)kAtlasW * kAtlasH * 4);

		for(int ch = 32; ch <= 126; ++ch)
		{
			const int x = (ch % kCols) * kCell;
			const int y = (ch / kCols) * kCell;
			const wchar_t wc = (wchar_t)ch;
			TextOutW(dc, x + 3, y + 2, &wc, 1);
			SIZE ext = { 10, 22 };
			st.advance[ch] = GetTextExtentPoint32W(dc, &wc, 1, &ext) ? (float)ext.cx : 11.0f;
		}
		GdiFlush();

		// Celula solida branca (kSolid = 127)
		const int sx = (kSolid % kCols) * kCell;
		const int sy = (kSolid / kCols) * kCell;
		for(int y = 0; y < kCell; ++y)
			for(int x = 0; x < kCell; ++x)
				((DWORD *)bits)[(size_t)(sy + y) * kAtlasW + sx + x] = 0x00FFFFFFu;

		IDirect3DTexture9 * tex = nullptr;
		HRESULT hr = dev->CreateTexture(kAtlasW, kAtlasH, 1, 0, D3DFMT_A8R8G8B8, D3DPOOL_MANAGED, &tex, nullptr);
		if(FAILED(hr) || !tex)
			hr = dev->CreateTexture(kAtlasW, kAtlasH, 1, D3DUSAGE_DYNAMIC, D3DFMT_A8R8G8B8, D3DPOOL_DEFAULT, &tex, nullptr);

		bool ok = false;
		if(SUCCEEDED(hr) && tex)
		{
			D3DLOCKED_RECT lock;
			memset(&lock, 0, sizeof(lock));
			if(SUCCEEDED(tex->LockRect(0, &lock, nullptr, 0)))
			{
				const DWORD * src = (const DWORD *)bits;
				for(int y = 0; y < kAtlasH; ++y)
				{
					DWORD * dst = (DWORD *)((BYTE *)lock.pBits + (size_t)y * lock.Pitch);
					for(int x = 0; x < kAtlasW; ++x)
					{
						const DWORD p = src[(size_t)y * kAtlasW + x];
						DWORD a = (p >> 16) & 255, ag = (p >> 8) & 255, ab = p & 255;
						if(ag > a) a = ag;
						if(ab > a) a = ab;
						dst[x] = (a << 24) | 0x00FFFFFFu;
					}
				}
				tex->UnlockRect(0);
				st.atlas = tex;
				ok = true;
			}
			else
			{
				tex->Release();
			}
		}
		else
		{
			char ebuf[96]; sprintf_s(ebuf, "KHA-OS: BuildAtlas CreateTexture failed hr=0x%08X", (unsigned)hr); Log(ebuf);
		}

		if(oldFont) SelectObject(dc, oldFont);
		if(font) DeleteObject(font);
		SelectObject(dc, oldBmp);
		DeleteObject(bmp);
		DeleteDC(dc);
		return ok;
	}

	// ------------------------------------------------------------------ Layout helpers
	inline void ClampPanel(int screenW, int screenH)
	{
		MenuState & st = St();
		if(screenW < 400) screenW = 1280;
		if(screenH < 300) screenH = 720;
		st.screenW = screenW;
		st.screenH = screenH;
		if(st.panelW < 540) st.panelW = 540;
		if(st.panelH < 380) st.panelH = 380;
		if(st.panelW > screenW - 24) st.panelW = screenW - 24;
		if(st.panelH > screenH - 24) st.panelH = screenH - 24;
		if(!st.positioned)
		{
			st.panelX = (screenW - st.panelW) / 2;
			st.panelY = (screenH - st.panelH) / 2;
			st.positioned = true;
		}
		if(st.panelX < 0) st.panelX = 0;
		if(st.panelY < 0) st.panelY = 0;
		if(st.panelX + st.panelW > screenW) st.panelX = screenW - st.panelW;
		if(st.panelY + st.panelH > screenH) st.panelY = screenH - st.panelH;
	}

	inline int VisibleRows()
	{
		const int areaH = St().panelH - 42 - 42 - 52; // header + tabs + footer
		const int r = areaH / 34;
		return (r < 4) ? 4 : r;
	}

	inline void SliderRectForRow(int rx, int rw, int ry, int & sx, int & sw, int & sy, int & sh)
	{
		sw = rw / 3;
		if(sw < 140) sw = 140;
		if(sw > 230) sw = 230;
		sx = rx + rw - sw - 86; // deixa espaco para o texto do valor a direita
		sy = ry + 11;
		sh = 8;
	}

	inline void SetSliderFromMouse(const MenuItem & it, int mx, int sx, int sw)
	{
		if(sw <= 0) return;
		float t = (float)(mx - sx) / (float)sw;
		if(t < 0.0f) t = 0.0f;
		if(t > 1.0f) t = 1.0f;
		float v = it.minV + t * (it.maxV - it.minV);
		if(it.step > 0.0f)
			v = it.minV + floorf((v - it.minV) / it.step + 0.5f) * it.step;
		WriteValue(it, v);
	}

	inline void EnsureSelectionInView(int count)
	{
		MenuState & st = St();
		const int vis = VisibleRows();
		if(count <= 0) { st.selected = 0; st.scroll = 0; return; }
		if(st.selected >= count) st.selected = count - 1;
		if(st.selected < 0) st.selected = 0;
		if(st.selected < st.scroll) st.scroll = st.selected;
		if(st.selected >= st.scroll + vis) st.scroll = st.selected - vis + 1;
		const int maxScr = (count > vis) ? (count - vis) : 0;
		if(st.scroll > maxScr) st.scroll = maxScr;
		if(st.scroll < 0) st.scroll = 0;
	}

	inline void HandleMouseDown(int mx, int my)
	{
		MenuState & st = St();
		if(st.hudEditMode && st.screenW > 0 && st.screenH > 0)
		{
			const float sc = Hud().scale;
			const float bw = 228.0f * sc;
			const float bh = 68.0f * sc;
			const float cx = (Hud().posX / 100.0f) * (float)st.screenW;
			const float cy = (Hud().posY / 100.0f) * (float)st.screenH;
			const float x0 = cx - bw * 0.5f, y0 = cy - bh * 0.5f;
			const float x1 = x0 + bw, y1 = y0 + bh;
			if(mx >= x1 - 22.0f && mx <= x1 + 8.0f && my >= y1 - 22.0f && my <= y1 + 8.0f)
			{
				st.hudDragResize = true;
				st.hudEditStartX = mx; st.hudEditStartY = my;
				st.hudEditStartScale = sc * 100.0f;
			}
			else if(mx >= x0 && mx <= x1 && my >= y0 && my <= y1)
			{
				st.hudDragMove = true;
				st.hudEditDX = (float)mx - cx;
				st.hudEditDY = (float)my - cy;
			}
			return;
		}
		const int px = st.panelX, py = st.panelY, pw = st.panelW, ph = st.panelH;

		// Botao [X] no canto superior direito
		if(mx >= px + pw - 40 && mx <= px + pw - 6 && my >= py + 6 && my <= py + 36)
		{
			CloseMenu();
			return;
		}
		// Barra de titulo -> arrastar janela
		if(mx >= px && mx <= px + pw && my >= py && my <= py + 42)
		{
			st.draggingMove = true;
			st.dragDX = mx - px;
			st.dragDY = my - py;
			return;
		}
		// Canto inferior direito -> redimensionar
		if(mx >= px + pw - 22 && mx <= px + pw + 2 && my >= py + ph - 22 && my <= py + ph + 2)
		{
			st.draggingResize = true;
			st.resizeStartW = pw;
			st.resizeStartH = ph;
			st.resizeStartX = mx;
			st.resizeStartY = my;
			return;
		}
		// Abas
		const int tc = TabCount();
		const int tabAreaW = pw - 24;
		const int tabW = tabAreaW / tc;
		if(my >= py + 46 && my <= py + 78 && mx >= px + 12 && mx <= px + pw - 12)
		{
			int ti = (mx - (px + 12)) / tabW;
			if(ti < 0) ti = 0;
			if(ti >= tc) ti = tc - 1;
			st.tab = ti;
			st.selected = 0;
			st.scroll = 0;
			return;
		}
		// Rodape: Repor / Guardar
		if(my >= py + ph - 44 && my <= py + ph - 10)
		{
			if(mx >= px + 16 && mx <= px + 146)
			{
				if(Cbs().onResetDefaults) Cbs().onResetDefaults();
				SetStatus("Padroes do INI repostos.");
				return;
			}
			if(mx >= px + pw - 134 && mx <= px + pw - 16)
			{
				NotifyChanged();
				st.savedFlash = true;
				SetStatus("Definicoes guardadas no INI.");
				return;
			}
		}
		// Linhas da lista
		const std::vector<int> idxs = TabItems(st.tab);
		const int vis = VisibleRows();
		const int rx = px + 16;
		const int rw = pw - 32;
		int ry = py + 88;
		for(int i = 0; i < vis && (st.scroll + i) < (int)idxs.size(); i++)
		{
			const int pos = st.scroll + i;
			const int itemIdx = idxs[pos];
			if(mx >= rx && mx <= rx + rw && my >= ry && my <= ry + 30)
			{
				st.selected = pos;
				const MenuItem & it = Items()[itemIdx];
				if(it.kind == kFloat || it.kind == kInt)
				{
					int sx, sw, sy, sh;
					SliderRectForRow(rx, rw, ry, sx, sw, sy, sh);
					if(mx >= sx - 8 && mx <= sx + sw + 8)
					{
						st.activeSliderIdx = itemIdx;
						SetSliderFromMouse(it, mx, sx, sw);
					}
					else if(mx > sx + sw + 8)
					{
						StepItem(it, 1);
					}
					else
					{
						StepItem(it, -1);
					}
				}
				else if(it.kind == kChoice)
				{
					const int mid = rx + rw - 110;
					StepItem(it, (mx < mid) ? -1 : 1);
				}
				else
				{
					StepItem(it, 0);
				}
				return;
			}
			ry += 34;
		}
	}

	inline void HandleMouseMove(int mx, int my)
	{
		MenuState & st = St();
		st.mouseX = mx;
		st.mouseY = my;
		if(st.hudEditMode && st.screenW > 0 && st.screenH > 0)
		{
			if(st.hudDragMove)
			{
				const float nx = (((float)mx - st.hudEditDX) / (float)st.screenW) * 100.0f;
				const float ny = (((float)my - st.hudEditDY) / (float)st.screenH) * 100.0f;
				ClampAndSaveHud(nx, ny, Hud().scale * 100.0f);
			}
			else if(st.hudDragResize)
			{
				const float delta = ((float)(mx - st.hudEditStartX) + (float)(my - st.hudEditStartY)) * 0.45f;
				ClampAndSaveHud(Hud().posX, Hud().posY, st.hudEditStartScale + delta);
			}
			return;
		}

		if(st.draggingMove)
		{
			st.panelX = mx - st.dragDX;
			st.panelY = my - st.dragDY;
			ClampPanel(st.screenW, st.screenH);
		}
		else if(st.draggingResize)
		{
			st.panelW = st.resizeStartW + (mx - st.resizeStartX);
			st.panelH = st.resizeStartH + (my - st.resizeStartY);
			ClampPanel(st.screenW, st.screenH);
		}
		else if(st.activeSliderIdx >= 0)
		{
			const int rx = st.panelX + 16;
			const int rw = st.panelW - 32;
			int sx, sw, sy, sh;
			SliderRectForRow(rx, rw, st.panelY + 88, sx, sw, sy, sh);
			SetSliderFromMouse(Items()[st.activeSliderIdx], mx, sx, sw);
		}
	}

	inline void HandleMouseUp()
	{
		MenuState & st = St();
		st.hudDragMove = false;
		st.hudDragResize = false;
		st.draggingMove = false;
		st.draggingResize = false;
		st.activeSliderIdx = -1;
	}

	inline void HandleKey(UINT vk)
	{
		MenuState & st = St();
		if(st.hudEditMode)
		{
			const float px = Hud().posX, py = Hud().posY, sc = Hud().scale * 100.0f;
			switch(vk)
			{
				case VK_ESCAPE: case VK_TAB: ExitHudEdit(false); return;
				case VK_RETURN: case 'E': case VK_SPACE: ExitHudEdit(true); return;
				case VK_LEFT:  case 'A': ClampAndSaveHud(px - 1.5f, py, sc); return;
				case VK_RIGHT: case 'D': ClampAndSaveHud(px + 1.5f, py, sc); return;
				case VK_UP:    case 'W': ClampAndSaveHud(px, py - 1.5f, sc); return;
				case VK_DOWN:  case 'S': ClampAndSaveHud(px, py + 1.5f, sc); return;
				case VK_PRIOR: case VK_ADD: case VK_OEM_PLUS:  ClampAndSaveHud(px, py, sc + 5.0f); return;
				case VK_NEXT:  case VK_SUBTRACT: case VK_OEM_MINUS: ClampAndSaveHud(px, py, sc - 5.0f); return;
			}
			return;
		}
		const std::vector<int> idxs = TabItems(st.tab);
		const int count = (int)idxs.size();
		switch(vk)
		{
			case VK_ESCAPE:
			case VK_TAB:
				CloseMenu();
				return;
			case VK_F5:
				NotifyChanged();
				st.savedFlash = true;
				SetStatus("Definicoes guardadas no INI.");
				return;
			case 'W':
			case VK_UP:
				if(count > 0) st.selected = (st.selected > 0) ? (st.selected - 1) : (count - 1);
				EnsureSelectionInView(count);
				return;
			case 'S':
			case VK_DOWN:
				if(count > 0) st.selected = (st.selected + 1) % count;
				EnsureSelectionInView(count);
				return;
			case 'Q':
				st.tab = (st.tab > 0) ? (st.tab - 1) : (TabCount() - 1);
				st.selected = 0; st.scroll = 0;
				return;
			case 'R':
				st.tab = (st.tab + 1) % TabCount();
				st.selected = 0; st.scroll = 0;
				return;
			case VK_PRIOR:
				st.selected -= 5;
				EnsureSelectionInView(count);
				return;
			case VK_NEXT:
				st.selected += 5;
				EnsureSelectionInView(count);
				return;
			case 'A':
			case VK_LEFT:
				if(count > 0) StepItem(Items()[idxs[st.selected]], -1);
				return;
			case 'D':
			case VK_RIGHT:
				if(count > 0) StepItem(Items()[idxs[st.selected]], 1);
				return;
			case 'E':
			case VK_SPACE:
			case VK_RETURN:
				if(count > 0) StepItem(Items()[idxs[st.selected]], 0);
				return;
		}
	}

	inline void PollInputs(void * hwnd, int width, int height)
	{
		MenuState & st = St();
		// Atualiza posicao real do rato mesmo se KHA-OS nao encaminhar WM_MOUSEMOVE
		if(hwnd)
		{
			POINT pt;
			if(GetCursorPos(&pt) && ScreenToClient((HWND)hwnd, &pt))
			{
				RECT rc;
				if(GetClientRect((HWND)hwnd, &rc) && rc.right > 0 && rc.bottom > 0 && width > 0 && height > 0)
				{
					const int mx = (int)(pt.x * (float)width / (float)rc.right);
					const int my = (int)(pt.y * (float)height / (float)rc.bottom);
					if(mx != st.mouseX || my != st.mouseY)
						HandleMouseMove(mx, my);
				}
			}
		}

		// Polling de clique esquerdo como fallback seguro
		const bool lmbDown = (GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0;
		if(lmbDown && !st.polledLmb)
			HandleMouseDown(st.mouseX, st.mouseY);
		else if(!lmbDown && st.polledLmb)
			HandleMouseUp();
		st.polledLmb = lmbDown;

		// Polling de teclado (borda de subida) para garantir que WASD/Q/R/E/TAB/ESC/F5 funcionem sempre
		static const UINT keys[] = {
			VK_ESCAPE, VK_TAB, VK_F5, 'W', 'S', 'A', 'D', 'Q', 'R', 'E',
			VK_SPACE, VK_RETURN, VK_UP, VK_DOWN, VK_LEFT, VK_RIGHT, VK_PRIOR, VK_NEXT,
			VK_ADD, VK_SUBTRACT, VK_OEM_PLUS, VK_OEM_MINUS
		};
		const DWORD pollNow = GetTickCount();
		for(size_t i = 0; i < sizeof(keys) / sizeof(keys[0]); i++)
		{
			const UINT vk = keys[i];
			const SHORT cur = GetAsyncKeyState((int)vk);
			const bool down = (cur & 0x8000) != 0;
			const bool wasDown = (st.polledKeys[vk] & 0x8000) != 0;
			if(down && !wasDown)
			{
				HandleKey(vk);
				if(vk == 'A' || vk == 'D' || vk == VK_LEFT || vk == VK_RIGHT)
				{
					st.holdVk = vk;
					st.holdStartTick = pollNow;
					st.holdLastTick = pollNow;
				}
			}
			else if(!down && wasDown && st.holdVk == vk)
			{
				st.holdVk = 0;
			}
			st.polledKeys[vk] = cur;
		}
		if(!st.hudEditMode && st.holdVk != 0)
		{
			if((GetAsyncKeyState((int)st.holdVk) & 0x8000) != 0)
			{
				const DWORD heldMs = pollNow - st.holdStartTick;
				const DWORD repeatMs = (heldMs > 1200) ? 25u : 40u;
				if(heldMs >= 260 && (pollNow - st.holdLastTick) >= repeatMs)
				{
					st.holdLastTick = pollNow;
					HandleKey(st.holdVk);
				}
			}
			else
			{
				st.holdVk = 0;
			}
		}

		// Gamepad (XInput) em modo menu: segurar D-Pad Esq/Dir ou Stick Esq X repete ajuste de sliders/opcoes
		if(!st.hudEditMode)
		{
			XInputGetStateFn xig = GetXInputFn();
			if(xig)
			{
				PadState ps = { 0 };
				if(xig(0, &ps) == 0)
				{
					int dir = 0;
					if((ps.buttons & 0x0004) || ps.lx < -12000) dir = -1;
					else if((ps.buttons & 0x0008) || ps.lx > 12000) dir = 1;
					if(dir != 0)
					{
						const UINT gvk = (dir < 0) ? VK_LEFT : VK_RIGHT;
						if(dir != st.padHoldDir)
						{
							st.padHoldDir = dir;
							st.padHoldStartTick = pollNow;
							st.padHoldLastTick = pollNow;
							HandleKey(gvk);
						}
						else
						{
							const DWORD heldMs = pollNow - st.padHoldStartTick;
							const DWORD repeatMs = (heldMs > 1200) ? 25u : 45u;
							if(heldMs >= 260 && (pollNow - st.padHoldLastTick) >= repeatMs)
							{
								st.padHoldLastTick = pollNow;
								HandleKey(gvk);
							}
						}
					}
					else
					{
						st.padHoldDir = 0;
					}
				}
			}
		}

		// Polling de gamepad (XInput) em modo Editar HUD: D-Pad/Stick Esq = mover, LT/RT ou Stick Dir Y = escala, A = guardar, B = cancelar
		if(st.hudEditMode)
		{
			XInputGetStateFn xig = GetXInputFn();
			const DWORD tn = GetTickCount();
			if(xig && (tn - st.hudPadLastTick) >= 24)
			{
				PadState ps = { 0 };
				if(xig(0, &ps) == 0)
				{
					st.hudPadLastTick = tn;
					if(ps.buttons & 0x1000) { ExitHudEdit(true); return; }  // A
					if(ps.buttons & 0x2000) { ExitHudEdit(false); return; } // B
					float dx = 0.0f, dy = 0.0f, ds = 0.0f;
					if(ps.buttons & 0x0004) dx -= 1.2f;
					if(ps.buttons & 0x0008) dx += 1.2f;
					if(ps.buttons & 0x0001) dy -= 1.2f;
					if(ps.buttons & 0x0002) dy += 1.2f;
					if(ps.lx > 9000 || ps.lx < -9000) dx += ((float)ps.lx / 32767.0f) * 1.6f;
					if(ps.ly > 9000 || ps.ly < -9000) dy -= ((float)ps.ly / 32767.0f) * 1.6f;
					if(ps.rt > 40) ds += ((float)ps.rt / 255.0f) * 3.0f;
					if(ps.lt > 40) ds -= ((float)ps.lt / 255.0f) * 3.0f;
					if(ps.ry > 9000 || ps.ry < -9000) ds += ((float)ps.ry / 32767.0f) * 2.5f;
					if(dx != 0.0f || dy != 0.0f || ds != 0.0f)
						ClampAndSaveHud(Hud().posX + dx, Hud().posY + dy, Hud().scale * 100.0f + ds);
				}
			}
		}
	}

	inline unsigned int RankColor(int rank, int overdrive)
	{
		if(overdrive) return 0xFFFFD166u;
		switch(rank)
		{
			case 0: return 0xFFB0B8C4u; // F
			case 1: return 0xFF9EC5ABu; // E
			case 2: return 0xFF66BB6Au; // D
			case 3: return 0xFF4FC3F7u; // C
			case 4: return 0xFF42A5F5u; // B
			case 5: return 0xFFAB47BCu; // A
			case 6: return 0xFFFFCA28u; // S
			case 7: return 0xFFFF9800u; // SS
			case 8: return 0xFFFF5252u; // SSS
			default: return 0xFFFFE082u; // Z
		}
	}

	inline const char * RankLabel(int rank)
	{
		static const char * kRanks[10] = { "F", "E", "D", "C", "B", "A", "S", "SS", "SSS", "Z" };
		if(rank < 0) rank = 0;
		if(rank > 9) rank = 9;
		return kRanks[rank];
	}

	inline const char * WeaponPassiveLabel(int cls)
	{
		switch(cls)
		{
			case 1: return "RIPOSTE";
			case 2: return "LETHAL CHAIN";
			case 3: return "HEMORRHAGE";
			case 4: return "SUNDER";
			case 5: return "DEADEYE";
			case 6: return "ARCANE SURGE";
			case 7: return "MARTIAL RHYTHM";
			default: return "";
		}
	}

	inline unsigned int ScaleAlpha(unsigned int col, float mult)
	{
		if(mult < 0.0f) mult = 0.0f;
		if(mult > 1.0f) mult = 1.0f;
		const unsigned int a = (col >> 24) & 0xFFu;
		const unsigned int na = (unsigned int)((float)a * mult) & 0xFFu;
		return (na << 24) | (col & 0x00FFFFFFu);
	}

	inline void DrawUnifiedHud(int width, int height, bool preview)
	{
		const HudState & h = Hud();
		if(!h.show) return;

		const float sc = (h.scale >= 0.6f && h.scale <= 1.8f) ? h.scale : 1.0f;
		const float cx = (h.posX / 100.0f) * (float)width;
		const float cy = (h.posY / 100.0f) * (float)height;
		const float ha = preview ? 0.85f : (h.hudAlpha < 0.0f ? 0.0f : (h.hudAlpha > 1.0f ? 1.0f : h.hudAlpha));

		// Painel Kocho real (com fade suave e 100% invisivel quando zerado/fora de combate; vazio em modo preview)
		if(ha > 0.01f)
		{
			const float bw = 228.0f * sc;
			const float bh = 68.0f * sc;
			const float x0 = cx - bw * 0.5f;
			const float y0 = cy - bh * 0.5f;

			const int rank = preview ? 0 : h.rank;
			const int od = preview ? 0 : h.overdrive;
			const float flow = preview ? 0.0f : (h.flow < 0.0f ? 0.0f : (h.flow > 100.0f ? 100.0f : h.flow));
			const int combo = preview ? 0 : h.combo;
			const int tier = preview ? 0 : h.tier;
			const int wcls = preview ? 0 : h.weaponCls;
			const unsigned int rc = ScaleAlpha(preview ? 0x99A0A8B8u : RankColor(rank, od), ha);
			const unsigned int gold = ScaleAlpha(od ? 0xEEFFD166u : 0xCCC6A15Bu, ha);
			const unsigned int goldSoft = ScaleAlpha(0x55C6A15Bu, ha);
			// Fundo vidro semi-transparente (nao preto solido)
			const unsigned int panelBg = ScaleAlpha(0x66141923u, ha);
			const unsigned int medalBg = ScaleAlpha(0x701B2230u, ha);
			const unsigned int shadowBg = ScaleAlpha(0x33000000u, ha);

			AddRect(x0 + 2.0f * sc, y0 + 2.0f * sc, bw, bh, shadowBg);
			AddRect(x0, y0, bw, bh, panelBg);
			AddBorder(x0, y0, bw, bh, 1.5f * sc, gold);
			AddBorder(x0 + 3.0f * sc, y0 + 3.0f * sc, bw - 6.0f * sc, bh - 6.0f * sc, 1.0f, goldSoft);

			// Medalhao do rank (F..Z ou '--' vazio no preview)
			const float rx = x0 + 8.0f * sc;
			const float ry = y0 + 8.0f * sc;
			const float rs = 52.0f * sc;
			AddRect(rx, ry, rs, rs, medalBg);
			AddBorder(rx, ry, rs, rs, 1.5f * sc, rc);
			const char * rlbl = preview ? "--" : RankLabel(rank);
			const float rfs = (rank >= 7 ? 20.0f : (preview ? 22.0f : 26.0f)) * sc;
			const float rw = MeasureText(rlbl, rfs);
			AddText(rx + (rs - rw) * 0.5f, ry + (rs - rfs) * 0.48f, rc, rlbl, rfs);

			// Titulo "KOCHO" + Combo hits
			const float tx = rx + rs + 10.0f * sc;
			const float barW = bw - (tx - x0) - 12.0f * sc;
			AddText(tx, y0 + 9.0f * sc, gold, od ? "KOCHO OVERDRIVE" : "KOCHO", 11.0f * sc);
			char cbuf[32];
			_snprintf_s(cbuf, sizeof(cbuf), _TRUNCATE, "%d HIT", combo);
			const float cw = MeasureText(cbuf, 13.0f * sc);
			AddText(tx + barW - cw, y0 + 8.0f * sc, ScaleAlpha(0xFFF2F4F8u, ha), cbuf, 13.0f * sc);

			// Barra de progresso real (0..100) com divisores de tier (25 / 55 / 85)
			const float bx = tx;
			const float by = y0 + 29.0f * sc;
			const float bhh = 12.0f * sc;
			AddRect(bx, by, barW, bhh, ScaleAlpha(0x66232732u, ha));
			const float frac = preview ? 0.0f : (od ? (h.odMax > 0.01f ? (h.odRemain / h.odMax) : 1.0f) : (flow / 100.0f));
			const float clamped = frac < 0.0f ? 0.0f : (frac > 1.0f ? 1.0f : frac);
			if(clamped > 0.005f) AddRect(bx, by, barW * clamped, bhh, rc);
			AddRect(bx + barW * 0.25f, by, 1.0f, bhh, ScaleAlpha(0x88000000u, ha));
			AddRect(bx + barW * 0.55f, by, 1.0f, bhh, ScaleAlpha(0x88000000u, ha));
			AddRect(bx + barW * 0.85f, by, 1.0f, bhh, ScaleAlpha(0x88000000u, ha));
			AddBorder(bx, by, barW, bhh, 1.0f, ScaleAlpha(0x998C7343u, ha));

			// Rodape: nome do tier (ou PREVIEW) + passiva ativa
			const char * tname = preview ? "PREVIEW" : (od ? "OVERDRIVE" : (tier >= 3 ? "APEX" : (tier == 2 ? "SURGING" : (tier == 1 ? "KINDLED" : "CALM"))));
			AddText(tx, y0 + 46.0f * sc, ScaleAlpha(0xFFD0D6E0u, ha), tname, 10.5f * sc);
			const char * wname = (tier >= 2 || od) ? WeaponPassiveLabel(wcls) : "";
			if(wname[0])
			{
				const float ww = MeasureText(wname, 10.0f * sc);
				AddText(tx + barW - ww, y0 + 46.0f * sc, gold, wname, 10.0f * sc);
			}
		}

		// Alerta curto flutuante acima da area do painel (ex: PERFECT PARRY, OVERDRIVE)
		if(h.alertAlpha > 0.02f && h.alert[0])
		{
			const float y0 = cy - (34.0f * sc);
			const unsigned int aCol = ScaleAlpha(h.alertNeg ? 0xFFFF5252u : 0xFFFFD166u, h.alertAlpha);
			const float aw = MeasureText(h.alert, 13.0f * sc);
			AddText(cx - aw * 0.5f, y0 - 20.0f * sc, aCol, h.alert, 13.0f * sc);
		}

		// Aviso Perilous pulsante (losango + faixa vermelha semi-transparente no topo-centro)
		if(h.perilActive)
		{
			const float px = (float)width * 0.5f;
			const float py = (float)height * 0.19f;
			const unsigned int red = h.perilIsBoss ? 0xEEFF2222u : 0xDDE53935u;
			const float pulse = 0.85f + 0.15f * sinf((float)GetTickCount() * 0.022f);
			const float d = 24.0f * sc * pulse;
			AddTri(px, py - d, px + d, py, px, py + d, red);
			AddTri(px, py - d, px, py + d, px - d, py, red);
			AddTri(px, py - d * 0.62f, px + d * 0.62f, py, px, py + d * 0.62f, 0x88180808u);
			AddTri(px, py - d * 0.62f, px, py + d * 0.62f, px - d * 0.62f, py, 0x88180808u);
			const char * excl = "!";
			const float ew = MeasureText(excl, 24.0f * sc);
			AddText(px - ew * 0.5f, py - 12.0f * sc, 0xFFFFF3E0u, excl, 24.0f * sc);
			const char * plbl = h.perilIsBoss ? "PERILOUS BOSS" : "PERILOUS";
			const float pw = MeasureText(plbl, 14.0f * sc);
			AddRect(px - pw * 0.5f - 8.0f * sc, py + d + 4.0f * sc, pw + 16.0f * sc, 20.0f * sc, 0x771A0808u);
			AddText(px - pw * 0.5f, py + d + 7.0f * sc, 0xFFFFD166u, plbl, 14.0f * sc);
		}
	}

	// v0.48.1: Hook independente de IDirect3DDevice9::Present (slot 17)
	// Renderiza o HUD real mesmo sem abrir o menu KHA OS nem menus do jogo.
	typedef HRESULT (WINAPI * PresentFnT)(IDirect3DDevice9 *, const RECT *, const RECT *, HWND, const RGNDATA *);
	inline PresentFnT & OrigPresent() { static PresentFnT fn = nullptr; return fn; }
	inline void ** & HookedVtbl() { static void ** vt = nullptr; return vt; }
	inline bool & InHudPresent() { static bool b = false; return b; }

	inline void RenderHudIndependent(IDirect3DDevice9 * dev)
	{
		if(!dev || IsMenuOpen()) return;
		const HudState & h = Hud();
		if(!h.show) return;
		if(h.hudAlpha <= 0.01f && !h.perilActive && h.alertAlpha <= 0.02f) return;
		if(dev->TestCooperativeLevel() != D3D_OK) return;

		IDirect3DSurface9 * bb = nullptr;
		if(FAILED(dev->GetBackBuffer(0, 0, D3DBACKBUFFER_TYPE_MONO, &bb)) || !bb) return;
		D3DSURFACE_DESC desc;
		const HRESULT hd = bb->GetDesc(&desc);
		bb->Release();
		if(FAILED(hd) || desc.Width < 320 || desc.Height < 240) return;

		if(!BuildAtlas(dev)) return;
		IDirect3DStateBlock9 * sb = nullptr;
		if(FAILED(dev->CreateStateBlock(D3DSBT_ALL, &sb)) || !sb) return;
		sb->Capture();

		Verts().clear();
		DrawUnifiedHud((int)desc.Width, (int)desc.Height, false);

		if(!Verts().empty())
		{
			const HRESULT hrBegin = dev->BeginScene();
			const bool began = SUCCEEDED(hrBegin);
			D3DVIEWPORT9 vp = { 0, 0, desc.Width, desc.Height, 0.0f, 1.0f };
			dev->SetViewport(&vp);
			dev->SetVertexDeclaration(nullptr);
			dev->SetVertexShader(nullptr);
			dev->SetPixelShader(nullptr);
			dev->SetFVF(kFvf);
			dev->SetTexture(0, St().atlas);
			dev->SetTexture(1, nullptr);
			dev->SetTextureStageState(0, D3DTSS_COLOROP, D3DTOP_MODULATE);
			dev->SetTextureStageState(0, D3DTSS_COLORARG1, D3DTA_TEXTURE);
			dev->SetTextureStageState(0, D3DTSS_COLORARG2, D3DTA_DIFFUSE);
			dev->SetTextureStageState(0, D3DTSS_ALPHAOP, D3DTOP_MODULATE);
			dev->SetTextureStageState(0, D3DTSS_ALPHAARG1, D3DTA_TEXTURE);
			dev->SetTextureStageState(0, D3DTSS_ALPHAARG2, D3DTA_DIFFUSE);
			dev->SetTextureStageState(1, D3DTSS_COLOROP, D3DTOP_DISABLE);
			dev->SetTextureStageState(1, D3DTSS_ALPHAOP, D3DTOP_DISABLE);
			dev->SetSamplerState(0, D3DSAMP_MINFILTER, D3DTEXF_LINEAR);
			dev->SetSamplerState(0, D3DSAMP_MAGFILTER, D3DTEXF_LINEAR);
			dev->SetSamplerState(0, D3DSAMP_MIPFILTER, D3DTEXF_NONE);
			dev->SetSamplerState(0, D3DSAMP_ADDRESSU, D3DTADDRESS_CLAMP);
			dev->SetSamplerState(0, D3DSAMP_ADDRESSV, D3DTADDRESS_CLAMP);
			dev->SetRenderState(D3DRS_ZENABLE, FALSE);
			dev->SetRenderState(D3DRS_ZWRITEENABLE, FALSE);
			dev->SetRenderState(D3DRS_CULLMODE, D3DCULL_NONE);
			dev->SetRenderState(D3DRS_ALPHABLENDENABLE, TRUE);
			dev->SetRenderState(D3DRS_SEPARATEALPHABLENDENABLE, FALSE);
			dev->SetRenderState(D3DRS_BLENDOP, D3DBLENDOP_ADD);
			dev->SetRenderState(D3DRS_SRCBLEND, D3DBLEND_SRCALPHA);
			dev->SetRenderState(D3DRS_DESTBLEND, D3DBLEND_INVSRCALPHA);
			dev->SetRenderState(D3DRS_ALPHATESTENABLE, FALSE);
			dev->SetRenderState(D3DRS_STENCILENABLE, FALSE);
			dev->SetRenderState(D3DRS_COLORWRITEENABLE, 0x0F);
			dev->SetRenderState(D3DRS_SCISSORTESTENABLE, FALSE);
			dev->SetRenderState(D3DRS_LIGHTING, FALSE);
			dev->SetRenderState(D3DRS_FOGENABLE, FALSE);
			dev->SetRenderState(D3DRS_SPECULARENABLE, FALSE);
			dev->SetRenderState(D3DRS_FILLMODE, D3DFILL_SOLID);
			dev->SetRenderState(D3DRS_SHADEMODE, D3DSHADE_GOURAUD);
			dev->SetRenderState(D3DRS_SRGBWRITEENABLE, FALSE);
			dev->DrawPrimitiveUP(D3DPT_TRIANGLELIST, (UINT)(Verts().size() / 3), Verts().data(), sizeof(Vert));
			if(began) dev->EndScene();
		}

		sb->Apply();
		sb->Release();
	}

	inline HRESULT WINAPI HookPresent(IDirect3DDevice9 * dev, const RECT * src, const RECT * dst, HWND hwnd, const RGNDATA * dirty)
	{
		if(!InHudPresent() && dev)
		{
			InHudPresent() = true;
			__try { RenderHudIndependent(dev); } __except(EXCEPTION_EXECUTE_HANDLER) {}
			InHudPresent() = false;
		}
		return OrigPresent() ? OrigPresent()(dev, src, dst, hwnd, dirty) : D3D_OK;
	}

	inline bool PatchVtblPresent(void ** vtbl)
	{
		if(!vtbl || vtbl == HookedVtbl() || vtbl[17] == (void *)&HookPresent) return false;
		DWORD oldProt = 0;
		if(!VirtualProtect(&vtbl[17], sizeof(void *), PAGE_EXECUTE_READWRITE, &oldProt)) return false;
		if(!OrigPresent()) OrigPresent() = (PresentFnT)vtbl[17];
		vtbl[17] = (void *)&HookPresent;
		DWORD tmp = 0;
		VirtualProtect(&vtbl[17], sizeof(void *), oldProt, &tmp);
		HookedVtbl() = vtbl;
		return true;
	}

	inline bool InstallPresentHookFromDummy()
	{
		if(OrigPresent()) return true;
		__try
		{
			HMODULE d3d = GetModuleHandleA("d3d9.dll");
			if(!d3d) return false;
			typedef IDirect3D9 * (WINAPI * CreateFn)(UINT);
			CreateFn create9 = (CreateFn)GetProcAddress(d3d, "Direct3DCreate9");
			if(!create9) return false;
			IDirect3D9 * pD3D = create9(D3D_SDK_VERSION);
			if(!pD3D) return false;
			HWND hWnd = CreateWindowExA(0, "STATIC", "NHW", WS_OVERLAPPED, 0, 0, 16, 16, HWND_MESSAGE, nullptr, GetModuleHandleA(nullptr), nullptr);
			if(!hWnd) { pD3D->Release(); return false; }
			D3DPRESENT_PARAMETERS pp;
			memset(&pp, 0, sizeof(pp));
			pp.Windowed = TRUE;
			pp.SwapEffect = D3DSWAPEFFECT_DISCARD;
			pp.hDeviceWindow = hWnd;
			pp.BackBufferFormat = D3DFMT_UNKNOWN;
			IDirect3DDevice9 * pDev = nullptr;
			HRESULT hr = pD3D->CreateDevice(D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, hWnd, D3DCREATE_SOFTWARE_VERTEXPROCESSING | D3DCREATE_DISABLE_DRIVER_MANAGEMENT, &pp, &pDev);
			if(FAILED(hr) || !pDev)
				hr = pD3D->CreateDevice(D3DADAPTER_DEFAULT, D3DDEVTYPE_NULLREF, hWnd, D3DCREATE_SOFTWARE_VERTEXPROCESSING, &pp, &pDev);
			bool ok = false;
			if(SUCCEEDED(hr) && pDev)
			{
				ok = PatchVtblPresent(*(void ***)pDev);
				pDev->Release();
			}
			pD3D->Release();
			DestroyWindow(hWnd);
			return ok;
		}
		__except(EXCEPTION_EXECUTE_HANDLER) { return false; }
	}

	inline void RenderFrame(void * hwnd, void * devicePtr, int width, int height)
	{
		if(!devicePtr || width < 320 || height < 240) return;
		const HudState & hud = Hud();
		const bool wantHud = hud.show && (hud.hudAlpha > 0.01f || hud.alertAlpha > 0.02f || hud.perilActive);
		const bool menuOpen = IsMenuOpen();
		if(!menuOpen && !wantHud) return;

		if(menuOpen)
		{
			RefreshTheme();
			ClampPanel(width, height);
			PollInputs(hwnd, width, height);
		}
		const bool drawMenu = IsMenuOpen();
		if(!drawMenu && !wantHud) return;

		IDirect3DDevice9 * dev = (IDirect3DDevice9 *)devicePtr;
		PatchVtblPresent(*(void ***)dev);
		if(!BuildAtlas(dev)) return;

		IDirect3DStateBlock9 * sb = nullptr;
		if(FAILED(dev->CreateStateBlock(D3DSBT_ALL, &sb)) || !sb) return;
		sb->Capture();

		MenuState & st = St();
		const Theme & t = Thm();
		Verts().clear();

		if(!drawMenu)
		{
			DrawUnifiedHud(width, height, false);
		}
		else if(st.hudEditMode)
		{
			DrawUnifiedHud(width, height, true);
			const float sc = Hud().scale;
			const float bw = 228.0f * sc, bh = 68.0f * sc;
			const float cx = (Hud().posX / 100.0f) * (float)width;
			const float cy = (Hud().posY / 100.0f) * (float)height;
			const float gx = cx + bw * 0.5f - 10.0f, gy = cy + bh * 0.5f - 10.0f;
			AddRect(gx, gy, 12.0f, 12.0f, 0xEEFFD166u);
			AddBorder(cx - bw * 0.5f - 2.0f, cy - bh * 0.5f - 2.0f, bw + 4.0f, bh + 4.0f, 1.5f, 0xCCFFD166u);
			const char * hint = "EDITAR HUD | Rato: arrastar/canto | Teclado: WASD/Setas + PgUp/PgDn | Pad: Stick/DPad + LT/RT | Enter/A: guardar | Esc/B: cancelar";
			const float hw = MeasureText(hint, 12.0f) + 24.0f;
			const float hx = ((float)width - hw) * 0.5f, hy = 24.0f;
			AddRect(hx, hy, hw, 28.0f, 0xCC141923u);
			AddBorder(hx, hy, hw, 28.0f, 1.0f, 0xCCC6A15Bu);
			AddText(hx + 12.0f, hy + 7.0f, 0xFFF2F4F8u, hint, 12.0f);
		}
		else
		{

		const float px = (float)st.panelX;
		const float py = (float)st.panelY;
		const float pw = (float)st.panelW;
		const float ph = (float)st.panelH;

		// Sombra, fundo e borda principal
		AddRect(px + 4, py + 4, pw, ph, 0x66000000u);
		AddRect(px, py, pw, ph, t.bg);
		AddBorder(px, py, pw, ph, 2.0f, t.border);

		// Barra de titulo + botao fechar [X]
		AddRect(px, py, pw, 42.0f, t.header);
		AddText(px + 16.0f, py + 9.0f, t.accent, "NahIDWin", 19.0f);
		AddText(px + 114.0f, py + 12.0f, t.muted, "KHA OS", 14.0f);

		const bool xHover = (st.mouseX >= st.panelX + st.panelW - 40 && st.mouseX <= st.panelX + st.panelW - 6 &&
		                     st.mouseY >= st.panelY + 6 && st.mouseY <= st.panelY + 36);
		AddRect(px + pw - 40.0f, py + 6.0f, 32.0f, 28.0f, xHover ? 0xFFA63A3Au : t.offBg);
		AddText(px + pw - 29.0f, py + 9.0f, 0xFFFFFFFFu, "X", 16.0f);

		// Abas
		const int tc = TabCount();
		const float tabW = (pw - 24.0f) / (float)tc;
		for(int i = 0; i < tc; i++)
		{
			const float tx = px + 12.0f + tabW * i;
			const float ty = py + 46.0f;
			const bool active = (i == st.tab);
			AddRect(tx, ty, tabW - 4.0f, 30.0f, active ? t.tabActive : t.tabBg);
			if(active) AddRect(tx, ty + 27.0f, tabW - 4.0f, 3.0f, t.accent);
			const float tw = MeasureText(TabName(i), 14.0f);
			AddText(tx + (tabW - 4.0f - tw) * 0.5f, ty + 6.0f, active ? 0xFFFFFFFFu : t.muted, TabName(i), 14.0f);
		}

		// Lista de opcoes
		const std::vector<int> idxs = TabItems(st.tab);
		const int count = (int)idxs.size();
		const int vis = VisibleRows();
		EnsureSelectionInView(count);

		const int rxI = st.panelX + 16;
		const int rwI = st.panelW - 32;
		float ry = py + 88.0f;
		for(int i = 0; i < vis && (st.scroll + i) < count; i++)
		{
			const int pos = st.scroll + i;
			const int itemIdx = idxs[pos];
			const MenuItem & it = Items()[itemIdx];
			const bool hovered = (st.mouseX >= rxI && st.mouseX <= rxI + rwI &&
			                      st.mouseY >= (int)ry && st.mouseY <= (int)ry + 30);
			const bool sel = (pos == st.selected) || hovered;
			AddRect((float)rxI, ry, (float)rwI, 30.0f, sel ? t.rowSel : t.row);
			if(pos == st.selected) AddRect((float)rxI, ry, 3.0f, 30.0f, t.accent);
			AddText((float)rxI + 12.0f, ry + 6.0f, sel ? 0xFFFFFFFFu : t.text, it.label, 14.0f);

			char vbuf[64] = { 0 };
			FormatValue(it, vbuf, sizeof(vbuf));

			if(it.kind == kToggle)
			{
				const bool isOn = ReadIniI(it.sec, it.key, (int)it.defV) != 0;
				const float bw = 74.0f;
				const float bx = (float)(rxI + rwI) - bw - 8.0f;
				AddRect(bx, ry + 4.0f, bw, 22.0f, isOn ? t.onBg : t.offBg);
				AddBorder(bx, ry + 4.0f, bw, 22.0f, 1.0f, isOn ? 0xFF56B87Au : 0xFFC45B5Bu);
				const float tw = MeasureText(isOn ? "ON" : "OFF", 13.0f);
				AddText(bx + (bw - tw) * 0.5f, ry + 6.0f, 0xFFFFFFFFu, isOn ? "ON" : "OFF", 13.0f);
			}
			else if(it.kind == kFloat || it.kind == kInt)
			{
				int sx, sw, sy, sh;
				SliderRectForRow(rxI, rwI, (int)ry, sx, sw, sy, sh);
				const float cur = ReadValue(it);
				float frac = (it.maxV > it.minV) ? (cur - it.minV) / (it.maxV - it.minV) : 0.0f;
				if(frac < 0.0f) frac = 0.0f;
				if(frac > 1.0f) frac = 1.0f;
				AddRect((float)sx, (float)sy, (float)sw, (float)sh, t.track);
				AddRect((float)sx, (float)sy, (float)sw * frac, (float)sh, t.accent);
				const float kx = (float)sx + (float)sw * frac - 5.0f;
				AddRect(kx, (float)sy - 5.0f, 10.0f, (float)sh + 10.0f, 0xFFFFFFFFu);
				AddText((float)(sx + sw + 10), ry + 6.0f, t.accent, vbuf, 14.0f);
			}
			else if(it.kind == kChoice)
			{
				const float bw = 180.0f;
				const float bx = (float)(rxI + rwI) - bw - 8.0f;
				AddRect(bx, ry + 4.0f, bw, 22.0f, t.btn);
				AddBorder(bx, ry + 4.0f, bw, 22.0f, 1.0f, t.border);
				char cbuf[80]; sprintf_s(cbuf, "<  %s  >", vbuf);
				const float tw = MeasureText(cbuf, 13.0f);
				AddText(bx + (bw - tw) * 0.5f, ry + 6.0f, 0xFFFFFFFFu, cbuf, 13.0f);
			}
			else
			{
				const float bw = 110.0f;
				const float bx = (float)(rxI + rwI) - bw - 8.0f;
				AddRect(bx, ry + 4.0f, bw, 22.0f, t.btnHover);
				const float tw = MeasureText(vbuf, 13.0f);
				AddText(bx + (bw - tw) * 0.5f, ry + 6.0f, 0xFFFFFFFFu, vbuf, 13.0f);
			}
			ry += 34.0f;
		}

		// Indicador de scroll (se houver mais itens)
		if(count > vis)
		{
			const float sbX = px + pw - 10.0f;
			const float sbY = py + 88.0f;
			const float sbH = (float)vis * 34.0f - 4.0f;
			AddRect(sbX, sbY, 4.0f, sbH, t.track);
			const float thumbH = sbH * ((float)vis / (float)count);
			const float thumbY = sbY + (sbH - thumbH) * ((float)st.scroll / (float)(count - vis));
			AddRect(sbX, thumbY, 4.0f, thumbH, t.accent);
		}

		// Rodape com Repor, Status e Guardar
		AddRect(px, py + ph - 48.0f, pw, 48.0f, t.header);
		AddRect(px + 16.0f, py + ph - 40.0f, 126.0f, 30.0f, t.btn);
		AddText(px + 34.0f, py + ph - 34.0f, t.text, Tr("Reset INI", "Repor INI", "Restablecer"), 14.0f);

		AddRect(px + pw - 134.0f, py + ph - 40.0f, 118.0f, 30.0f, t.onBg);
		AddText(px + pw - 107.0f, py + ph - 34.0f, 0xFFFFFFFFu, st.savedFlash ? Tr("Saved!", "Guardado!", "Guardado!") : Tr("Save", "Guardar", "Guardar"), 14.0f);

		if(st.status[0] && GetTickCount() < st.statusUntil)
		{
			AddText(px + 158.0f, py + ph - 34.0f, 0xFF8FD18Fu, st.status, 13.0f);
		}
		else
		{
			AddText(px + 158.0f, py + ph - 34.0f, t.muted, Tr("WASD / Mouse  |  Q/R: Tabs  |  F5: Save  |  Esc/Tab: Close", "WASD / Rato  |  Q/R: Abas  |  F5: Guardar  |  Esc/Tab: Fechar", "WASD / Raton  |  Q/R: Pestanas  |  F5: Guardar  |  Esc/Tab: Cerrar"), 12.0f);
		}

		// Grip de redimensionamento no canto inferior direito
		AddTri(px + pw - 16.0f, py + ph - 2.0f, px + pw - 2.0f, py + ph - 2.0f, px + pw - 2.0f, py + ph - 16.0f, t.accent);

		// Sem preview falso: o HUD mostra apenas a evolucao real em combate

		// Cursor proprio sempre por cima
		AddCursor((float)st.mouseX, (float)st.mouseY);
		}

		// Render em unico lote D3D9 dentro de BeginScene/EndScene
		const HRESULT hrBegin = dev->BeginScene();
		const bool began = SUCCEEDED(hrBegin);

		D3DVIEWPORT9 vp = { 0, 0, (DWORD)width, (DWORD)height, 0.0f, 1.0f };
		dev->SetViewport(&vp);
		dev->SetVertexDeclaration(nullptr);
		dev->SetVertexShader(nullptr);
		dev->SetPixelShader(nullptr);
		dev->SetFVF(kFvf);
		dev->SetTexture(0, st.atlas);
		dev->SetTexture(1, nullptr);
		dev->SetTextureStageState(0, D3DTSS_COLOROP, D3DTOP_MODULATE);
		dev->SetTextureStageState(0, D3DTSS_COLORARG1, D3DTA_TEXTURE);
		dev->SetTextureStageState(0, D3DTSS_COLORARG2, D3DTA_DIFFUSE);
		dev->SetTextureStageState(0, D3DTSS_ALPHAOP, D3DTOP_MODULATE);
		dev->SetTextureStageState(0, D3DTSS_ALPHAARG1, D3DTA_TEXTURE);
		dev->SetTextureStageState(0, D3DTSS_ALPHAARG2, D3DTA_DIFFUSE);
		dev->SetTextureStageState(1, D3DTSS_COLOROP, D3DTOP_DISABLE);
		dev->SetTextureStageState(1, D3DTSS_ALPHAOP, D3DTOP_DISABLE);
		dev->SetSamplerState(0, D3DSAMP_MINFILTER, D3DTEXF_LINEAR);
		dev->SetSamplerState(0, D3DSAMP_MAGFILTER, D3DTEXF_LINEAR);
		dev->SetSamplerState(0, D3DSAMP_MIPFILTER, D3DTEXF_NONE);
		dev->SetSamplerState(0, D3DSAMP_ADDRESSU, D3DTADDRESS_CLAMP);
		dev->SetSamplerState(0, D3DSAMP_ADDRESSV, D3DTADDRESS_CLAMP);
		dev->SetRenderState(D3DRS_ZENABLE, FALSE);
		dev->SetRenderState(D3DRS_ZWRITEENABLE, FALSE);
		dev->SetRenderState(D3DRS_CULLMODE, D3DCULL_NONE);
		dev->SetRenderState(D3DRS_ALPHABLENDENABLE, TRUE);
		dev->SetRenderState(D3DRS_SEPARATEALPHABLENDENABLE, FALSE);
		dev->SetRenderState(D3DRS_BLENDOP, D3DBLENDOP_ADD);
		dev->SetRenderState(D3DRS_SRCBLEND, D3DBLEND_SRCALPHA);
		dev->SetRenderState(D3DRS_DESTBLEND, D3DBLEND_INVSRCALPHA);
		dev->SetRenderState(D3DRS_ALPHATESTENABLE, FALSE);
		dev->SetRenderState(D3DRS_STENCILENABLE, FALSE);
		dev->SetRenderState(D3DRS_COLORWRITEENABLE, 0x0F);
		dev->SetRenderState(D3DRS_SCISSORTESTENABLE, FALSE);
		dev->SetRenderState(D3DRS_LIGHTING, FALSE);
		dev->SetRenderState(D3DRS_FOGENABLE, FALSE);
		dev->SetRenderState(D3DRS_SPECULARENABLE, FALSE);
		dev->SetRenderState(D3DRS_FILLMODE, D3DFILL_SOLID);
		dev->SetRenderState(D3DRS_SHADEMODE, D3DSHADE_GOURAUD);
		dev->SetRenderState(D3DRS_SRGBWRITEENABLE, FALSE);

		if(drawMenu && !st.hudEditMode && st.tab == 5 && hud.show)
			DrawUnifiedHud(width, height, true);

		if(!Verts().empty())
			dev->DrawPrimitiveUP(D3DPT_TRIANGLELIST, (UINT)(Verts().size() / 3), Verts().data(), sizeof(Vert));

		if(began) dev->EndScene();
		sb->Apply();
		sb->Release();
	}

	inline bool ProcessWndProc(void * hwnd, unsigned int msg, uintptr_t wParam, intptr_t lParam)
	{
		if(!IsMenuOpen()) return false;
		MenuState & st = St();

		// Rato
		if(msg >= WM_MOUSEFIRST && msg <= WM_MOUSELAST)
		{
			if(msg == WM_MOUSEWHEEL)
			{
				const short delta = HIWORD(wParam);
				const std::vector<int> idxs = TabItems(st.tab);
				if(delta > 0 && st.selected > 0) st.selected--;
				else if(delta < 0 && st.selected < (int)idxs.size() - 1) st.selected++;
				EnsureSelectionInView((int)idxs.size());
				return true;
			}
			int mx = (int)(short)(lParam & 0xFFFF);
			int my = (int)(short)((lParam >> 16) & 0xFFFF);
			if(hwnd)
			{
				RECT rc;
				if(GetClientRect((HWND)hwnd, &rc) && rc.right > 0 && rc.bottom > 0 && st.screenW > 0 && st.screenH > 0)
				{
					mx = (int)(mx * (float)st.screenW / (float)rc.right);
					my = (int)(my * (float)st.screenH / (float)rc.bottom);
				}
			}
			if(msg == WM_MOUSEMOVE) HandleMouseMove(mx, my);
			else if(msg == WM_LBUTTONDOWN) { st.polledLmb = true; HandleMouseDown(mx, my); }
			else if(msg == WM_LBUTTONUP) { st.polledLmb = false; HandleMouseUp(); }
			return true;
		}

		// Teclado: consome tudo enquanto o menu esta aberto para nao afetar o jogo
		if(msg == WM_KEYDOWN || msg == WM_SYSKEYDOWN || msg == WM_KEYUP || msg == WM_SYSKEYUP || msg == WM_CHAR)
		{
			if(msg == WM_KEYDOWN || msg == WM_SYSKEYDOWN)
			{
				const UINT vk = (UINT)wParam;
				// Evita disparo duplo quando PollInputs ja captou esta tecla
				if(!(st.polledKeys[vk] & 0x8000))
				{
					HandleKey(vk);
					if(vk == 'A' || vk == 'D' || vk == VK_LEFT || vk == VK_RIGHT)
					{
						const DWORD tn = GetTickCount();
						st.holdVk = vk;
						st.holdStartTick = tn;
						st.holdLastTick = tn;
					}
				}
				st.polledKeys[vk] = (SHORT)0x8000;
			}
			else if(msg == WM_KEYUP || msg == WM_SYSKEYUP)
			{
				const UINT vk = (UINT)wParam;
				st.polledKeys[vk] = 0;
				if(st.holdVk == vk) st.holdVk = 0;
			}
			return true;
		}
		return false;
	}
}
