SonTimer()
{
	RefreshModeFlags();
}

stock void RefreshModeFlags()
{
	new String:CurrentMode[64];
	if (Gamemode == INVALID_HANDLE)
		Gamemode = FindConVar("mp_gamemode");
	GetConVarString(Gamemode, CurrentMode, sizeof(CurrentMode));
	
	pointson = GetConVarBool(pointsoncvar);
	rpgson = GetConVarBool(rpgsoncvar);
	
	if(StrEqual(CurrentMode, "realism", true))
	{
		if(!GetConVarBool(pointsonrealism))
			pointson = false;
		if(!GetConVarBool(rpgsonrealism))
			rpgson = false;
	}
	else if(StrEqual(CurrentMode, "coop", true))
	{
		if (!GetConVarBool(pointsoncoop))
			pointson = false;
		if (!GetConVarBool(rpgsoncoop))
			rpgson = false;
	}
	else if(StrEqual(CurrentMode, "scavenger", true))
	{
		if (!GetConVarBool(pointsonscavenger))
			pointson = false;
		if (!GetConVarBool(rpgsonscavenger))
			rpgson = false;
	}
	else if(StrEqual(CurrentMode, "versus", true))
	{
		if (!GetConVarBool(pointsonversus))
			pointson = false;
		if (!GetConVarBool(rpgsonversus))
			rpgson = false;
	}
	else if(StrEqual(CurrentMode, "survival", true))
	{
		if (!GetConVarBool(pointsonsurvival))
			pointson = false;
		if (!GetConVarBool(rpgsonsurvival))
			rpgson = false;
	}
}

public RS_ModeFlags_OnConVarChanged(Handle:convar, const String:oldValue[], const String:newValue[])
{
	RefreshModeFlags();
}

stock void RS_HookModeFlagConVars()
{
	if (Gamemode == INVALID_HANDLE)
		Gamemode = FindConVar("mp_gamemode");

	if (Gamemode != INVALID_HANDLE)
		HookConVarChange(Gamemode, RS_ModeFlags_OnConVarChanged);

	HookConVarChange(pointsoncvar, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(rpgsoncvar, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(pointsonrealism, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(rpgsonrealism, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(pointsoncoop, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(rpgsoncoop, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(pointsonscavenger, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(rpgsonscavenger, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(pointsonversus, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(rpgsonversus, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(pointsonsurvival, RS_ModeFlags_OnConVarChanged);
	HookConVarChange(rpgsonsurvival, RS_ModeFlags_OnConVarChanged);
}

// EXP 증가 직후 호출. 기존 2초 반복 LevelUpCheck 타이머를 대체한다.
// (non-stock: RS_Difficulty 등 선행 include에서도 호출)
void RS_TryLevelUp(int target)
{
	if (target <= 0 || target > MaxClients)
		return;
	if (!IsClientInGame(target) || IsFakeClient(target))
		return;
	if (!rpgson)
		return;
	if (RS_Debug_IsXpLocked(target))
		return;

	new maxLevelValue = GetConVarInt(maxlevel);
	new bool:leveled = false;

	while (Lv[target] < maxLevelValue && EXP[target] >= LvUpExp[Lv[target]])
	{
		new needExp = LvUpExp[Lv[target]];
		EXP[target] -= needExp;

		Lv[target] += 1;
		StatusPoint[target] += 5;
		SkillPoint[target] += 1;
		leveled = true;
		EmitSoundToClient(target, "level/gnomeftw.wav");
		PrintToChat(target, "\x04:: 레벨 %d :: \x05레벨이 올랐습니다! \x03 :: 스탯 포인트 +5 스킬 포인트 +1 ::", Lv[target]);
		AttachParticleV2(target, "achieved");
		AttachParticleV2(target, "mini_fireworks");
	}

	if (Lv[target] >= maxLevelValue)
		EXP[target] = 0;

	if (leveled)
		RS_Data_MarkDirty(target);
}

// 하위 호환: 타이머 핸들러가 남아 있어도 TryLevelUp으로 위임
public Action:LevelUpCheck(Handle:timer, any:target)
{
	RS_TryLevelUp(target);
	return Plugin_Continue;
}

Timers_Reset(client, Disconnet)
{
	if(Disconnet == 0)
		KillSkillTimer(LevelUPHandle[client]);

	KillSkillTimer(TC1_MAHandle[client]);
	KillSkillTimer(TC1_SAHandle[client]);
	KillSkillTimer(WA1_BSHandle[client]);
	KillSkillTimer(ResetWA1_BSHandle[client]);
	KillSkillTimer(WA1_BSHealHandle[client]);
	KillSkillTimer(WA1_BSSoundHandle[client]);
	KillSkillTimer(WA1_BSBeaconHandle[client]);
	KillSkillTimer(MA1_BTHandle[client]);
	KillSkillTimer(MA1_PWHandle[client]);
	KillSkillTimer(MA1_PWBuffEndHandle[client]);
	KillSkillTimer(BS1_HSHandle[client]);
	KillSkillTimer(ResetBS1_HSHandle[client]);
	KillSkillTimer(BS1_BHandle[client]);
	KillSkillTimer(AM1_INHandle[client]);
	KillSkillTimer(AM1_BZHandle[client]);
	KillSkillTimer(PG_DBHandle[client]);
	KillSkillTimer(TC2_F18Handle[client]);
	KillSkillTimer(TC2_SMHandle[client]);
	KillSkillTimer(AM2_LFHandle[client]);
	KillSkillTimer(AM2_LFFieldHandle[client]);
	KillSkillTimer(g_hWA2_PHMRechargeTimer[client]);
	KillSkillTimer(BS2_GSHandle[client]);
}

// 탄약 제작 스킬 쿨타임 종료 콜백
public Action:TC1_MADelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client >= 1 && client <= MaxClients && IsClientInGame(client))
		TC1_MABL[client] = true;
	if(client >= 1 && client <= MaxClients)
		TC1_MAHandle[client] = INVALID_HANDLE;
	return Plugin_Stop;
}

public Action:TC1_SADelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client >= 1 && client <= MaxClients && IsClientInGame(client))
		TC1_SABL[client] = true;
	if(client >= 1 && client <= MaxClients)
		TC1_SAHandle[client] = INVALID_HANDLE;
	return Plugin_Stop;
}

public Action:WA1_BSDelay(Handle:timer, any:client) //현재 미사용
{
	// KillTimer(timer);
	// WA1_BSHandle[client] = INVALID_HANDLE;
	// if(!IsClientInGame(client)) return;
	// SetEntProp(client, Prop_Data, "m_takedamage", 2, 1);
	// PrintToChat(client, "\x04[RS] 용맹한 기운\x03 가동시간이 끝났습니다.");
}
					
public Action:ResetWA1_BSDelay(Handle:timer, any:client)
{
	KillTimer(timer);
	ResetWA1_BSHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return;
	WA1_BSBL[client] = true;
	PrintToChat(client, "\x04[RS] 용맹한 기운\x03을(를) 사용할 수 있습니다.");
}

public Action:MA1_BTDelay(Handle:timer, any:client)
{
	KillTimer(timer);
	MA1_BTHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return;
	MA1_BTBL[client] = true;
	PrintToChat(client, "\x04[RS] 뒷거래\x03을(를) 사용할 수 있습니다.");
}

public Action:AM1_BZDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	KillTimer(timer);
	AM1_BZHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return Plugin_Stop;
	AM1_BZBL[client] = true;
	PrintToChat(client, "\x04[RS] 흑월식\x03을(를) 사용할 수 있습니다.");
	return Plugin_Stop;
}

public Action:AM1_INDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	KillTimer(timer);
	AM1_INHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return Plugin_Stop;
	AM1_INBL[client] = true;
	PrintToChat(client, "\x04[RS] 파이어볼\x03을(를) 사용할 수 있습니다.");
	return Plugin_Stop;
}

public Action:BS1_HSDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	KillTimer(timer);
	BS1_HSHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return Plugin_Stop;
	BS1_HS_Cheak[client] = false;
	PHSU = false;
	HolySymbol_ClearEffects();
	PrintToChatAll("\x04[RS] 홀리심볼\x03 가동시간이 끝났습니다.");
	return Plugin_Stop;
}

public Action:ResetBS1_HSDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	KillTimer(timer);
	ResetBS1_HSHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return Plugin_Stop;
	BS1_HSBL[client] = true;
	PrintToChat(client, "\x04[RS] 홀리심볼\x03을(를) 사용할 수 있습니다.");
	return Plugin_Stop;
}

public Action:BS1_BDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	KillTimer(timer);
	BS1_BHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return Plugin_Stop;
	BS1_BBL[client] = true;
	PrintToChat(client, "\x04[RS] 축복 \x03을(를) 사용할 수 있습니다.");
	return Plugin_Stop;
}

public Action:TC2_SMDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	KillTimer(timer);
	TC2_SMHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return Plugin_Stop;
	TC2_SMBL[client] = true;
	PrintToChat(client, "\x04[RS] 감시 포탑 \x03을(를) 사용할 수 있습니다.");
	return Plugin_Stop;
}

public Action:BS2_GSDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	KillTimer(timer);
	BS2_GSHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client)) return Plugin_Stop;
	BS2_GSBL[client] = true;
	PrintToChat(client, "\x04[RS] 제네시스 \x03을(를) 사용할 수 있습니다.");
	return Plugin_Stop;
}


public Action AM2_LFDelay(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;

	AM2_LFHandle[client] = INVALID_HANDLE;
	if(!IsClientInGame(client) || AM2_LFLv[client] <= 0)
		return Plugin_Stop;

	AM2_LFBL[client] = true;
	PrintToChat(client, "\x04[RS] 썬더 볼트 \x03을(를) 사용할 수 있습니다.");
	return Plugin_Stop;
}
