// ParryCore.h - Nucleo unificado e script-free de Parry / Bloqueio (Skyrim LE 1.9.32.0).
// Inspirado na arquitetura do Parry-for-all (janela Normal vs Perfect, bloqueio unico no HitHook),
// desenhado por ator para suportar NPCs na Fase 2 sem reescrever a logica.
#pragma once

#include <windows.h>
#include <map>

namespace ParryCore
{
	enum ParryTier : int
	{
		kNone = 0,
		kNormal = 1,
		kPerfect = 2
	};

	struct Config
	{
		int		enabled;			// 1 = sistema de parry ativo
		int		npcEnabled;			// 0 = Fase 1 (apenas jogador); 1 = pronto para NPCs na Fase 2
		int		normalWindowMs;		// janela total de parry normal (ms desde o inicio do bloqueio)
		int		perfectWindowMs;	// sub-janela inicial de parry perfeito (ms)
		int		cooldownMs;			// intervalo minimo entre duas janelas de parry (ms)
		int		requireHeld;		// 1 = so conta enquanto o botao de bloqueio estiver pressionado
		int		checkUnblockable;	// 1 = respeita a variavel de grafo "isUnblockableHit" do atacante
	};

	struct ActorState
	{
		DWORD		blockDownTick;
		DWORD		blockUpTick;
		DWORD		lastParryTick;
		DWORD		lastTriggerTick;
		LONG		blockHeld;
		ParryTier	lastTier;
		UInt32		lastAttackerId;
		DWORD		lastHitLatchTick;
		ParryTier	lastHitLatchTier;

		ActorState() :
			blockDownTick(0), blockUpTick(0), lastParryTick(0), lastTriggerTick(0),
			blockHeld(0), lastTier(kNone), lastAttackerId(0), lastHitLatchTick(0), lastHitLatchTier(kNone) {}
	};

	inline std::map<UInt32, ActorState> & States()
	{
		static std::map<UInt32, ActorState> s_states;
		return s_states;
	}

	inline volatile LONG & Spin()
	{
		static volatile LONG s_spin = 0;
		return s_spin;
	}

	inline void Lock()   { while(InterlockedCompareExchange(&Spin(), 1, 0) != 0) Sleep(0); }
	inline void Unlock() { InterlockedExchange(&Spin(), 0); }

	inline void ClearAll()
	{
		Lock();
		States().clear();
		Unlock();
	}

	inline void OnBlockPressed(UInt32 actorId, DWORD now, const Config & cfg)
	{
		Lock();
		ActorState & st = States()[actorId];
		if(st.blockHeld)
		{
			Unlock();
			return;
		}
		st.blockHeld = 1;
		st.blockUpTick = 0;
		// Respeita cooldown: so abre uma nova janela de parry se passou tempo suficiente desde o ultimo parry/janela
		if(cfg.cooldownMs <= 0 || st.lastTriggerTick == 0 || (DWORD)(now - st.lastTriggerTick) >= (DWORD)cfg.cooldownMs)
		{
			st.blockDownTick = now;
			st.lastTriggerTick = now;
		}
		else
		{
			st.blockDownTick = 0;
		}
		Unlock();
	}

	// v0.50.2: a janela do parry conta a partir do bloqueio que o JOGO aceitou (blockStart), nao do botao. O botao so abre a janela;
	// quando o grafo aceita (60-125 ms depois) a janela recomeca nesse instante, se o aceite chegou logo a seguir ao clique.
	inline void AnchorWindow(UInt32 actorId, DWORD now, DWORD maxLagMs)
	{
		Lock();
		std::map<UInt32, ActorState>::iterator it = States().find(actorId);
		if(it != States().end() && it->second.blockHeld && it->second.blockDownTick && (DWORD)(now - it->second.blockDownTick) <= maxLagMs)
			it->second.blockDownTick = now;
		Unlock();
	}
	// Fecha a janela (stagger, queda, bleedout...): so um novo clique aceite pelo jogo abre outra.
	inline void CancelWindow(UInt32 actorId)
	{
		Lock();
		std::map<UInt32, ActorState>::iterator it = States().find(actorId);
		if(it != States().end()) it->second.blockDownTick = 0;
		Unlock();
	}

	inline void OnBlockReleased(UInt32 actorId, DWORD now)
	{
		Lock();
		ActorState & st = States()[actorId];
		st.blockUpTick = now;
		st.blockHeld = 0;
		Unlock();
	}

	// Avalia o tipo de parry (kNone / kNormal / kPerfect) para o ator defensor.
	// Na Fase 1, apenas 0x14 (jogador) retorna diferente de kNone quando cfg.npcEnabled == 0.
	inline ParryTier Evaluate(UInt32 defenderId, DWORD now, const Config & cfg)
	{
		if(!cfg.enabled) return kNone;
		if(defenderId != 0x14 && !cfg.npcEnabled) return kNone;
		if(cfg.normalWindowMs <= 0) return kNone;

		Lock();
		std::map<UInt32, ActorState>::iterator it = States().find(defenderId);
		if(it == States().end())
		{
			Unlock();
			return kNone;
		}
		const ActorState st = it->second;
		Unlock();

		if(cfg.requireHeld && !st.blockHeld) return kNone;
		if(!st.blockDownTick) return kNone;

		const DWORD elapsed = (DWORD)(now - st.blockDownTick);
		if(elapsed > (DWORD)cfg.normalWindowMs) return kNone;

		if(cfg.perfectWindowMs > 0 && elapsed <= (DWORD)cfg.perfectWindowMs)
			return kPerfect;
		return kNormal;
	}

	// Grava o veredicto do HitHook para que AdjustHealthDamage e OnHit usem a MESMA decisao.
	inline void LatchHitResult(UInt32 defenderId, UInt32 attackerId, ParryTier tier, DWORD now)
	{
		Lock();
		ActorState & st = States()[defenderId];
		st.lastAttackerId = attackerId;
		st.lastHitLatchTick = now;
		st.lastHitLatchTier = tier;
		if(tier != kNone)
		{
			st.lastTier = tier;
			st.lastParryTick = now;
		}
		Unlock();
	}

	// Consulta o ultimo resultado gravado pelo HitHook dentro de uma janela curta (ex.: 250 ms).
	inline bool PeekHitLatch(UInt32 defenderId, UInt32 attackerId, DWORD now, DWORD maxAgeMs, ParryTier * outTier)
	{
		Lock();
		std::map<UInt32, ActorState>::iterator it = States().find(defenderId);
		if(it == States().end())
		{
			Unlock();
			return false;
		}
		const ActorState st = it->second;
		Unlock();

		if(st.lastHitLatchTick == 0 || (DWORD)(now - st.lastHitLatchTick) > maxAgeMs) return false;
		if(attackerId != 0 && st.lastAttackerId != 0 && st.lastAttackerId != attackerId) return false;
		if(outTier) *outTier = st.lastHitLatchTier;
		return true;
	}

	inline const char * TierName(ParryTier t)
	{
		switch(t)
		{
			case kPerfect: return "PERFECT";
			case kNormal:  return "NORMAL";
			default:       return "NONE";
		}
	}

	// IDs locais REAIS de SNDR extraidos do NahIDWin.esp.
	inline UInt32 ResolveLocalSoundId(int leftType, int rightWeaponType, bool isParry, bool isPerfect)
	{
		// Som proprio de parry (sempre distinto do bloqueio normal)
		if(isParry || isPerfect)
		{
			if(leftType == 10) return 0xE7415D;						// NahIDWin_shd_parry_success_sfx
			if(rightWeaponType == 0) return 0xFE5A85;					// NahIDWin_fist_parry_success_sfx
			if(rightWeaponType == 4 || rightWeaponType == 6) return 0xF43A78;	// NahIDWin_blunt_parry_success_sfx
			return 0x0012D0;											// NahIDWin_parry_success_sfx
		}
		// Som distinto de bloqueio normal
		if(leftType == 10) return 0xE7415E;							// NahIDWin_shd_parry_sfx
		if(rightWeaponType == 0) return 0xFE5A87;						// NahIDWin_fist_parry_sfx
		if(rightWeaponType == 2) return 0xFBD282;						// NahIDWin_dag_parry_sfx
		if(rightWeaponType == 4 || rightWeaponType == 6) return 0xF43A76;	// NahIDWin_blunt_parry_sfx
		return 0x001D9D;												// NahIDWin_parry_sfx
	}
}
