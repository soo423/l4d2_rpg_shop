stock Float:RS_GetAgiMoveScale(client)
{
	return 1.0 + (Agi[client] * 0.001);
}

stock Action RS_ApplyAgiTopSpeed(int target, float &retVal)
{
	if (target < 1 || target > MaxClients || !IsClientInGame(target)
		|| !IsPlayerAlive(target) || GetClientTeam(target) != TEAM_SURVIVOR)
	{
		return Plugin_Continue;
	}

	float scale = RS_GetAgiMoveScale(target);
	if (FloatAbs(scale - 1.0) <= 0.0001)
		return Plugin_Continue;

	retVal *= scale;
	return Plugin_Handled;
}

#define RS_AGI_SPEED_CVAR_COUNT 2
char g_sAgiSpeedCvarName[RS_AGI_SPEED_CVAR_COUNT][32] = {"survivor_speed", "survivor_crouch_speed"};
ConVar g_hAgiSpeedCvar[RS_AGI_SPEED_CVAR_COUNT];
float g_fAgiSpeedSent[MAXPLAYERS+1];

stock void RS_AgiSpeed_Init()
{
	for (int i = 0; i < RS_AGI_SPEED_CVAR_COUNT; i++)
	{
		g_hAgiSpeedCvar[i] = FindConVar(g_sAgiSpeedCvarName[i]);
		if (g_hAgiSpeedCvar[i] == null)
		{
			LogMessage("[RS] 민첩 속도 convar를 찾지 못했습니다: %s", g_sAgiSpeedCvarName[i]);
			continue;
		}

		if (!(g_hAgiSpeedCvar[i].Flags & FCVAR_REPLICATED))
			LogMessage("[RS] %s는 복제되지 않는 convar라 클라이언트 예측 보정이 동작하지 않습니다.", g_sAgiSpeedCvarName[i]);
	}

	for (int client = 1; client <= MaxClients; client++)
		g_fAgiSpeedSent[client] = 1.0;
}

stock void RS_SendAgiSpeedCvars(int client, float scale)
{
	char value[16];
	for (int i = 0; i < RS_AGI_SPEED_CVAR_COUNT; i++)
	{
		if (g_hAgiSpeedCvar[i] == null)
			continue;

		Format(value, sizeof(value), "%.3f", g_hAgiSpeedCvar[i].FloatValue * scale);
		SendConVarValue(client, g_hAgiSpeedCvar[i], value);
	}
	g_fAgiSpeedSent[client] = scale;
}

stock void RS_SyncAgiSpeedCvars(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client)
		|| IsFakeClient(client) || GetClientTeam(client) != TEAM_SURVIVOR)
	{
		return;
	}

	float scale = RS_GetAgiMoveScale(client);
	if (FloatAbs(g_fAgiSpeedSent[client] - scale) > 0.0001)
		RS_SendAgiSpeedCvars(client, scale);
}

stock void RS_AgiSpeed_ForceResync()
{
	for (int client = 1; client <= MaxClients; client++)
		g_fAgiSpeedSent[client] = 0.0;
}

stock void RS_AgiSpeed_RestoreAll()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		if (IsClientInGame(client) && !IsFakeClient(client))
			RS_SendAgiSpeedCvars(client, 1.0);
	}
}

public Action L4D_OnGetRunTopSpeed(int target, float &retVal)
{
	return RS_ApplyAgiTopSpeed(target, retVal);
}

public Action L4D_OnGetWalkTopSpeed(int target, float &retVal)
{
	return RS_ApplyAgiTopSpeed(target, retVal);
}

public Action L4D_OnGetCrouchTopSpeed(int target, float &retVal)
{
	return RS_ApplyAgiTopSpeed(target, retVal);
}

stock void RS_RebuildSurvivorMovement(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client)
		|| GetClientTeam(client) != TEAM_SURVIVOR
		|| !HasEntProp(client, Prop_Data, "m_flLaggedMovementValue"))
	{
		return;
	}

	float current = GetEntPropFloat(client, Prop_Data, "m_flLaggedMovementValue");
	if (FloatAbs(current - 1.0) > 0.0001)
		SetEntPropFloat(client, Prop_Data, "m_flLaggedMovementValue", 1.0);
}

stock void RS_ResetSurvivorLaggedMovement(int client)
{
	RS_RebuildSurvivorMovement(client);
}

stock void RS_ResetAllSurvivorLaggedMovement()
{
	for (int client = 1; client <= MaxClients; client++)
		RS_ResetSurvivorLaggedMovement(client);
}

stock void RS_ClearAndResetAllSurvivorMovement()
{
	RS_ResetAllSurvivorLaggedMovement();
}
