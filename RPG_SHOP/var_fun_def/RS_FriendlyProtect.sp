// ============================================================
// 팀킬 방지 / 자가 피해 방지 / 폭발 비틀거림 무효화 / 폭발 귀울림(삐-) 무효화
//
// 1) rs_block_friendlyfire 1
//    생존자가 다른 생존자에게 주는 피해를 모두 막는다.
//    총알, 근접, 폭발탄, 유탄, 가스통/프로판/산소통, 화염병 불 등
//    공격자(attacker)가 생존자 클라이언트로 잡히는 피해가 대상이다.
//    자기 자신이 입히는 피해, 감염자 피해, 월드 피해(낙사 등)는 그대로 둔다.
//
// 2) rs_block_explosion_stagger 1
//    생존자가 폭발로 비틀거리는(기절) 것을 막는다.
//    - 원인이 생존자(자기 자신 포함): 막음 (폭발탄, 유탄, 파이프 폭탄, 폭발물)
//    - 원인이 감염자(부머 폭발, 차저, 헌터 착지 등): 막지 않음 (기본 게임 규칙 유지)
//    - 원인이 감염자가 아닌 물체(폭발 투사체, 폭발물 소품 등): 막음
//    - 원인이 없음(source 0): 직전에 감염자가 아닌 폭발 피해를 받은 경우만 막음
//      (left4dhooks 설명상 차저 충돌 비틀거림도 source가 0이라 일괄로 막지 않는다)
//
// 3) rs_block_explosion_ringing 1
//    생존자가 폭발 피해를 받을 때 생기는 귀울림(삐- 소리, 먹먹한 DSP 효과)을 막는다.
//    엔진은 피해 종류에 DMG_BLAST가 있으면 귀울림 효과를 건다.
//    감염자가 원인이 아닌 폭발 피해에서 DMG_BLAST만 빼고 피해량은 그대로 둔다.
//    생존자가 감염자에게 주는 폭발탄/유탄 피해는 건드리지 않는다.
//
// 4) rs_block_selfdamage 1
//    생존자가 자기 자신에게 입히는 폭발/화염 피해를 막는다.
//    (자기 폭발탄, 유탄, 파이프 폭탄, 화염병, 직접 터뜨린 가스통/프로판/산소통)
//    - 공격자가 자기 자신이거나, 공격자/가해 물체의 주인(m_hThrower, m_hOwnerEntity)이 자기 자신일 때
//    - 피해 종류에 DMG_BLAST / DMG_BLAST_SURFACE / DMG_BURN / DMG_SLOWBURN 이 있을 때만 막는다.
//    낙사, 익사 등 월드 피해, 감염자 피해, 무력화 출혈, 콘솔 kill 같은
//    다른 종류의 피해는 막지 않는다. (임시 체력 감소는 피해 처리가 아니라 영향 없음)
//
// 필요: left4dhooks (L4D2_OnStagger)
// 메인 파일의 OnPluginStart()에서 RS_FriendlyProtect_Init()을 호출한다.
// ============================================================

#define RS_FP_BLAST_WINDOW 0.2

ConVar g_hRSBlockFriendlyFire;
ConVar g_hRSBlockExplosionStagger;
ConVar g_hRSBlockExplosionRinging;
ConVar g_hRSBlockSelfDamage;
float g_fRSFPLastBlastTime[MAXPLAYERS + 1];

void RS_FriendlyProtect_Init()
{
	g_hRSBlockFriendlyFire = CreateConVar("rs_block_friendlyfire", "1",
		"생존자끼리 주는 피해(팀킬) 막기 [0=끄기, 1=켜기]", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_hRSBlockExplosionStagger = CreateConVar("rs_block_explosion_stagger", "1",
		"생존자가 폭발/폭발탄으로 비틀거리는 것 막기 [0=끄기, 1=켜기]", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_hRSBlockExplosionRinging = CreateConVar("rs_block_explosion_ringing", "1",
		"생존자가 폭발/폭발탄으로 귀울림(삐-) 효과를 받는 것 막기 [0=끄기, 1=켜기]", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	g_hRSBlockSelfDamage = CreateConVar("rs_block_selfdamage", "1",
		"생존자가 자기 폭발/화염으로 입는 자가 피해 막기 [0=끄기, 1=켜기]", FCVAR_NOTIFY, true, 0.0, true, 1.0);

	HookEvent("player_spawn", RS_FriendlyProtect_PlayerSpawn, EventHookMode_Post);

	for (int client = 1; client <= MaxClients; client++)
	{
		g_fRSFPLastBlastTime[client] = 0.0;
		if (IsClientInGame(client))
			RS_FriendlyProtect_HookClient(client);
	}
}

// 같은 콜백을 두 번 걸지 않도록 먼저 풀고 다시 건다.
stock void RS_FriendlyProtect_HookClient(int client)
{
	SDKUnhook(client, SDKHook_OnTakeDamage, RS_FriendlyProtect_OnTakeDamage);
	SDKHook(client, SDKHook_OnTakeDamage, RS_FriendlyProtect_OnTakeDamage);
}

public void RS_FriendlyProtect_PlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	g_fRSFPLastBlastTime[client] = 0.0;
	RS_FriendlyProtect_HookClient(client);
}

stock bool RS_FP_IsSurvivor(int client)
{
	return client >= 1 && client <= MaxClients && IsClientInGame(client)
		&& GetClientTeam(client) == TEAM_SURVIVOR;
}

stock bool RS_FP_IsInfectedClient(int client)
{
	return client >= 1 && client <= MaxClients && IsClientInGame(client)
		&& GetClientTeam(client) == TEAM_INFECTED;
}

// 감염자 쪽 물체인지 확인한다. (일반 좀비, 위치, 감염자가 던지거나 소유한 물체)
stock bool RS_FP_IsInfectedEntity(int entity)
{
	if (entity <= MaxClients || !IsValidEntity(entity))
		return false;

	char classname[32];
	GetEntityClassname(entity, classname, sizeof(classname));
	if (StrEqual(classname, "infected", false) || StrEqual(classname, "witch", false))
		return true;

	return RS_FP_IsInfectedClient(RS_FP_GetEntityOwner(entity));
}

// 물체를 던지거나 소유한 대상(m_hThrower, 없으면 m_hOwnerEntity)을 돌려준다. 없으면 -1.
stock int RS_FP_GetEntityOwner(int entity)
{
	if (entity <= MaxClients || !IsValidEntity(entity))
		return -1;

	int owner = -1;
	if (HasEntProp(entity, Prop_Send, "m_hThrower"))
		owner = GetEntPropEnt(entity, Prop_Send, "m_hThrower");
	if (owner < 1 && HasEntProp(entity, Prop_Send, "m_hOwnerEntity"))
		owner = GetEntPropEnt(entity, Prop_Send, "m_hOwnerEntity");
	return owner;
}

// 자가 피해인지 확인한다. 폭발/화염 종류의 피해만 대상으로 한다.
stock bool RS_FP_IsSelfDamage(int victim, int attacker, int inflictor, int damagetype)
{
	if ((damagetype & (DMG_BLAST | DMG_BLAST_SURFACE | DMG_BURN | DMG_SLOWBURN)) == 0)
		return false;

	if (attacker == victim)
		return true;

	// 공격자가 다른 플레이어면 자가 피해가 아니다.
	if (attacker >= 1 && attacker <= MaxClients)
		return false;

	return RS_FP_GetEntityOwner(attacker) == victim
		|| RS_FP_GetEntityOwner(inflictor) == victim;
}

public Action RS_FriendlyProtect_OnTakeDamage(
	int victim,
	int &attacker,
	int &inflictor,
	float &damage,
	int &damagetype
)
{
	if (!RS_FP_IsSurvivor(victim))
		return Plugin_Continue;

	// 감염자가 아닌 쪽의 폭발 피해를 받은 시각을 남긴다.
	// source 없이 들어오는 폭발 비틀거림을 구분하는 데 쓴다.
	bool blastNotInfected = (damagetype & DMG_BLAST) != 0
		&& !RS_FP_IsInfectedClient(attacker)
		&& !RS_FP_IsInfectedEntity(attacker)
		&& !RS_FP_IsInfectedEntity(inflictor);
	if (blastNotInfected)
		g_fRSFPLastBlastTime[victim] = GetGameTime();

	// 팀킬 방지: 다른 생존자가 입힌 피해는 통째로 막는다. (피해 처리 자체가 없어 귀울림도 없음)
	// 자기 자신이 입힌 피해는 팀킬이 아니므로 여기서는 넘기고, 아래 자가 피해 방지에서 따로 본다.
	if (g_hRSBlockFriendlyFire != null && g_hRSBlockFriendlyFire.BoolValue
		&& attacker != victim && RS_FP_IsSurvivor(attacker))
	{
		damage = 0.0;
		return Plugin_Handled;
	}

	// 자가 피해 방지: 자기 폭발/화염 피해는 통째로 막는다. (비틀거림 기록은 위에서 이미 남김)
	if (g_hRSBlockSelfDamage != null && g_hRSBlockSelfDamage.BoolValue
		&& RS_FP_IsSelfDamage(victim, attacker, inflictor, damagetype))
	{
		damage = 0.0;
		return Plugin_Handled;
	}

	// 귀울림 방지: 남은 폭발 피해(자기 유탄/폭발탄, 주인 없는 폭발물 등)에서 DMG_BLAST만 뺀다.
	if (blastNotInfected
		&& g_hRSBlockExplosionRinging != null && g_hRSBlockExplosionRinging.BoolValue)
	{
		damagetype &= ~DMG_BLAST;
		return Plugin_Changed;
	}

	return Plugin_Continue;
}

// left4dhooks: CTerrorPlayer::OnStaggered 직전에 호출된다.
public Action L4D2_OnStagger(int client, int source)
{
	if (g_hRSBlockExplosionStagger == null || !g_hRSBlockExplosionStagger.BoolValue)
		return Plugin_Continue;
	if (!RS_FP_IsSurvivor(client))
		return Plugin_Continue;

	if (source >= 1 && source <= MaxClients)
	{
		if (!IsClientInGame(source))
			return Plugin_Continue;
		// 부머 폭발, 헌터 착지 등 감염자 원인은 유지한다.
		if (GetClientTeam(source) == TEAM_INFECTED)
			return Plugin_Continue;
		return Plugin_Handled;
	}

	if (source > MaxClients)
	{
		if (!IsValidEntity(source) || RS_FP_IsInfectedEntity(source))
			return Plugin_Continue;
		return Plugin_Handled;
	}

	// source 없음: 차저 충돌 등도 여기로 오므로, 방금 폭발 피해를 받은 경우만 막는다.
	if (GetGameTime() - g_fRSFPLastBlastTime[client] <= RS_FP_BLAST_WINDOW)
		return Plugin_Handled;

	return Plugin_Continue;
}
