//============================================================
// 용맹한 기운: 지속시간 동안 최대 체력 비례 회복 및 피해 감소
// + 화염 오로라 (WA1_FALv 마스터 Lv.30 시 비콘 범위 화염 피해)
//   - 처치 시 코인/경험치 보상 지급 (일반/특수 감염자)
//============================================================

int g_iWA1_BSFlameParticleRef[MAXPLAYERS + 1];
int g_iWA1_BSFeetFireRef[MAXPLAYERS + 1];
int g_iWA1_BSFeetLightRef[MAXPLAYERS + 1];

// 3000K 온백. light_dynamic의 _light는 "R G B 밝기".
#define WA1_BS_FEET_LIGHT_COLOR "255 177 109 255"
#define WA1_BS_FEET_LIGHT_DISTANCE 200.0

void KillBioShieldTimer(Handle &timer)
{
	if(timer == INVALID_HANDLE)
		return;

	Handle timerToKill = timer;
	timer = INVALID_HANDLE;
	if(IsValidHandle(timerToKill))
	{
		KillTimer(timerToKill);
	}
}

void WA1_BS_KillParticle(int &particleRef)
{
	int particle = EntRefToEntIndex(particleRef);
	particleRef = 0;
	if(particle > MaxClients && IsValidEntity(particle))
	{
		AcceptEntityInput(particle, "Stop");
		AcceptEntityInput(particle, "Kill");
	}
}

void WA1_BS_StopFlameParticle(int client)
{
	if(client < 1 || client > MaxClients)
		return;

	WA1_BS_KillParticle(g_iWA1_BSFlameParticleRef[client]);
	WA1_BS_KillParticle(g_iWA1_BSFeetFireRef[client]);

	int light = EntRefToEntIndex(g_iWA1_BSFeetLightRef[client]);
	g_iWA1_BSFeetLightRef[client] = 0;
	if(light > MaxClients && IsValidEntity(light))
		AcceptEntityInput(light, "Kill");
}

int WA1_BS_AttachParticle(int client, const char[] effectName, float height)
{
	int particle = CreateEntityByName("info_particle_system");
	if(particle == -1 || !IsValidEntity(particle))
	{
		LogError("[RS] 용맹한 기운: 파티클을 생성하지 못했습니다. effect=%s client=%d", effectName, client);
		return 0;
	}

	DispatchKeyValue(particle, "effect_name", effectName);
	DispatchSpawn(particle);
	ActivateEntity(particle);
	SetVariantString("!activator");
	AcceptEntityInput(particle, "SetParent", client, particle, 0);

	float localOffset[3] = {0.0, 0.0, 0.0};
	localOffset[2] = height;
	TeleportEntity(particle, localOffset, NULL_VECTOR, NULL_VECTOR);
	AcceptEntityInput(particle, "Start");
	return EntIndexToEntRef(particle);
}

void WA1_BS_StartFeetLight(int client)
{
	int light = CreateEntityByName("light_dynamic");
	if(light == -1 || !IsValidEntity(light))
	{
		LogError("[RS] 용맹한 기운: 발밑 조명을 생성하지 못했습니다. client=%d", client);
		return;
	}

	DispatchKeyValue(light, "_light", WA1_BS_FEET_LIGHT_COLOR);
	DispatchKeyValue(light, "brightness", "3");
	DispatchKeyValue(light, "style", "0");
	DispatchKeyValueFloat(light, "spotlight_radius", 32.0);
	DispatchKeyValueFloat(light, "distance", WA1_BS_FEET_LIGHT_DISTANCE);
	DispatchSpawn(light);

	SetVariantString("!activator");
	AcceptEntityInput(light, "SetParent", client, light, 0);

	float localOffset[3] = {0.0, 0.0, 16.0};
	TeleportEntity(light, localOffset, NULL_VECTOR, NULL_VECTOR);
	AcceptEntityInput(light, "TurnOn");
	g_iWA1_BSFeetLightRef[client] = EntIndexToEntRef(light);
}

void WA1_BS_StartFlameParticle(int client)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
		return;

	WA1_BS_StopFlameParticle(client);

	g_iWA1_BSFeetFireRef[client] = WA1_BS_AttachParticle(client, "fire_medium_01_glow", 2.0);
	WA1_BS_StartFeetLight(client);

	if(WA1_FALv[client] >= 30)
		g_iWA1_BSFlameParticleRef[client] = WA1_BS_AttachParticle(client, "embers_small_01", 4.0);
}

void CreateBioShieldGlow(int client)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	WA1_BSPrevGlowType[client] = GetEntProp(client, Prop_Send, "m_iGlowType");
	WA1_BSPrevGlowColor[client] = GetEntProp(client, Prop_Send, "m_glowColorOverride");

	// RGB 115,215,255
	SetEntProp(client, Prop_Send, "m_iGlowType", 3);
	SetEntProp(client, Prop_Send, "m_glowColorOverride", 255 | (0 << 8) | (0 << 16));
	SetEntProp(client, Prop_Send, "m_nGlowRange", 0);
}

void RemoveBioShieldGlow(int client)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	SetEntProp(client, Prop_Send, "m_iGlowType", WA1_BSPrevGlowType[client]);
	SetEntProp(client, Prop_Send, "m_glowColorOverride", WA1_BSPrevGlowColor[client]);
}

public Action WA1_BSHealTimer(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);

	if(client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client) || !WA1_BSActive[client])
	{
		if(client > 0 && client <= MaxClients && WA1_BSHealHandle[client] == timer)
			WA1_BSHealHandle[client] = INVALID_HANDLE;
		return Plugin_Stop;
	}

	if(!HasEntProp(client, Prop_Data, "m_iMaxHealth"))
		return Plugin_Continue;

	int maxHealth = GetEntProp(client, Prop_Data, "m_iMaxHealth");
	int health = GetClientHealth(client);
	if(maxHealth <= 0 || health <= 0)
		return Plugin_Continue;

	if(health < maxHealth)
	{
		int oldHealth = health;
		int healAmount = RoundToNearest(float(maxHealth) * RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_HEAL_RATIO));
		if(healAmount < 1)
			healAmount = 1;
		health += healAmount;
		if(health > maxHealth)
			health = maxHealth;
		SetEntityHealth(client, health);

		if(health > oldHealth)
		{
			EmitSoundToClient(
				client,
				SOUND_BEEP01,
				client,
				SNDCHAN_AUTO,
				SNDLEVEL_NORMAL,
				SND_NOFLAGS,
				0.8
			);
		}
	}

	return Plugin_Continue;
}

//------------------------------------------------------------
// 화염 오로라 처치 보상: 특수 감염자
//------------------------------------------------------------
void FlameAurora_RewardSpecial(int attacker, int victim)
{
	if(attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker) || IsFakeClient(attacker))
		return;

	if(victim < 1 || victim > MaxClients || !IsClientInGame(victim))
		return;

	int zombieClass = GetEntProp(victim, Prop_Send, "m_zombieClass");
	int coinReward = 0;
	int expReward = 0;
	char className[16];

	switch (zombieClass)
	{
		case 1: { coinReward = GetConVarInt(SmoCoin); expReward = GetConVarInt(SmoExp); strcopy(className, sizeof(className), "스모커"); }
		case 2: { coinReward = GetConVarInt(BooCoin); expReward = GetConVarInt(BooExp); strcopy(className, sizeof(className), "부머"); }
		case 3: { coinReward = GetConVarInt(HunCoin); expReward = GetConVarInt(HunExp); strcopy(className, sizeof(className), "헌터"); }
		case 4: { coinReward = GetConVarInt(SpiCoin); expReward = GetConVarInt(SpiExp); strcopy(className, sizeof(className), "스피터"); }
		case 5: { coinReward = GetConVarInt(JocCoin); expReward = GetConVarInt(JocExp); strcopy(className, sizeof(className), "자키"); }
		case 6: { coinReward = GetConVarInt(ChaCoin); expReward = GetConVarInt(ChaExp); strcopy(className, sizeof(className), "차져"); }
		case 8: { coinReward = GetConVarInt(TakCoin); expReward = GetConVarInt(TakExp); strcopy(className, sizeof(className), "탱크"); }
		default: return;
	}

	int scaledCoinReward = RS_Difficulty_GetSpecialCoinRewardForPlayer(attacker, coinReward);
	int scaledExpReward = RS_Difficulty_GetSpecialRewardForPlayer(attacker, expReward);

	if(pointson)
	{
		coins[attacker] += scaledCoinReward;
		RS_Data_MarkDirty(attacker);
		PrintToChat(attacker, "\x04[RS] \x03%s(\x04%N\x03)처치: \x04%d\x03 코인 \x04%d\x03 EXP", className, victim, scaledCoinReward, scaledExpReward);
	}

	if(rpgson)
		RS_Difficulty_GiveSpecialExperience(attacker, expReward);
}

//------------------------------------------------------------
// 화염 오로라 처치 보상: 일반 좀비는 경험치만
//------------------------------------------------------------
void FlameAurora_RewardCommon(int attacker)
{
	if(attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker) || IsFakeClient(attacker))
		return;

	ComClientCount[attacker] += 1;

	if(rpgson)
	{
		RS_Difficulty_GiveCommonExperience(attacker, GetConVarInt(ComExp));
	}
}

public Action WA1_BSBeaconTimer(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if(client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client) || !WA1_BSActive[client])
	{
		if(client > 0 && client <= MaxClients && WA1_BSBeaconHandle[client] == timer)
			WA1_BSBeaconHandle[client] = INVALID_HANDLE;
		return Plugin_Stop;
	}

	float pos[3];
	GetClientAbsOrigin(client, pos);
	pos[2] += 10.0;

	// 비콘 (기본 범위 350)
	int color[4] = {255, 0, 0, 255};
	TE_SetupBeamRingPoint(pos, 10.0, 350.0, g_BeamSprite, g_HaloSprite, 0, 10, 0.5, 3.0, 0.0, color, 10, 0);
	TE_SendToAll();

	//============================================================
	// 화염 오로라 (WA1_FALv) - 마스터(레벨 30) 시에만 작동
	// 비콘 범위 내 감염자에게 화염 부여 + 피해 + 처치 보상
	//============================================================
	if(WA1_FALv[client] >= 30)
	{
		float FA_RANGE = 350.0;
		float FA_DAMAGE = 35.0;		// 틱당 피해 (2초마다)
		float FA_IGNITE_TIME = 4.0;	// 화염 지속 시간

		float clientPos[3];
		GetClientAbsOrigin(client, clientPos);

		// 특수 감염자 (플레이어)
		for(int i = 1; i <= MaxClients; i++)
		{
			if(i == client || !IsClientInGame(i) || !IsPlayerAlive(i))
				continue;

			if(GetClientTeam(i) != TEAM_INFECTED)
				continue;

			if(IsPlayerGhost(i))
				continue;

			float targetPos[3];
			GetClientAbsOrigin(i, targetPos);

			if(GetVectorDistance(clientPos, targetPos) > FA_RANGE)
				continue;

			int hp = GetClientHealth(i);

			// 이 틱 피해로 처치되는 경우 보상 선지급 (사망 이벤트 미크레딧 방지)
			if(hp > 0 && float(hp) <= FA_DAMAGE)
			{
				FlameAurora_RewardSpecial(client, i);
			}

			IgniteEntity(i, FA_IGNITE_TIME);
			DamageEffect(i, FA_DAMAGE);
		}

		// 일반 좀비 / 위치 등 (엔티티)
		int maxEnts = GetMaxEntities();
		char mName[64];
		float entPos[3];

		for(int i = MaxClients + 1; i <= maxEnts; i++)
		{
			if(!IsValidEdict(i) || !IsValidEntity(i))
				continue;

			GetEntPropString(i, Prop_Data, "m_ModelName", mName, sizeof(mName));

			// infected 또는 witch 모델만 대상
			if(StrContains(mName, "infected", false) == -1 && StrContains(mName, "witch", false) == -1)
				continue;

			GetEntPropVector(i, Prop_Send, "m_vecOrigin", entPos);
			entPos[2] += 30.0;

			if(GetVectorDistance(clientPos, entPos) > FA_RANGE)
				continue;

			int hp = GetEntProp(i, Prop_Data, "m_iHealth");

			// 처치 보상 (일반 좀비 / 위치)
			if(hp > 0 && float(hp) <= FA_DAMAGE)
			{
				if(StrContains(mName, "infected", false) != -1)
				{
					FlameAurora_RewardCommon(client);
				}
				else if(StrContains(mName, "witch", false) != -1)
				{
					if(pointson)
					{
						coins[client] += GetConVarInt(WitCoin);
						RS_Data_MarkDirty(client);
						PrintToChat(client, "\x04[RS] \x03위치 처치: \x04%d\x03 코인 \x04%d\x03 EXP", GetConVarInt(WitCoin), GetConVarInt(WitExp));
					}
					if(rpgson)
					{
						RS_Difficulty_AddExperience(client, GetConVarInt(WitExp));
					}
				}
			}
			IgniteEntity(i, FA_IGNITE_TIME);
			DamageEffect(i, FA_DAMAGE);
		}
	}

	return Plugin_Continue;
}

public Action WA1_BioShieldEnd(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if(client <= 0 || client > MaxClients)
		return Plugin_Stop;

	WA1_BSHandle[client] = INVALID_HANDLE;

	KillBioShieldTimer(WA1_BSHealHandle[client]);
	KillBioShieldTimer(WA1_BSSoundHandle[client]);
	KillBioShieldTimer(WA1_BSBeaconHandle[client]);
	WA1_BS_StopFlameParticle(client);

	WA1_BSActive[client] = false;
	RemoveBioShieldGlow(client);

	if(IsClientInGame(client))
		PrintToChat(client, "\x04[RS] 용맹한 기운\x03 가동시간이 끝났습니다.");

	return Plugin_Stop;
}

public Action WA1_BioShieldReset(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if(client <= 0 || client > MaxClients)
		return Plugin_Stop;

	ResetWA1_BSHandle[client] = INVALID_HANDLE;
	WA1_BSBL[client] = true;

	if(IsClientInGame(client))
		PrintToChat(client, "\x04[RS] \x03용맹한 기운 스킬을 다시 사용할 수 있습니다.");

	return Plugin_Stop;
}
