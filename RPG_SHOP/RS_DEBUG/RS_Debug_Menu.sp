//============================================================
// RS_Debug_Menu.sp
// 인게임 개발자 디버그 메뉴.
// /debugmenu (sm_debugmenu) 와 adminmenu 최상위 카테고리 "RPG TEST MODE"가
// 같은 메뉴를 연다. rpg_debug_enable 이 0이면 둘 다 사용할 수 없다.
//
// 토글이 꺼져 있으면 이벤트/후크는 바로 반환하고, 타이머도 만들지 않는다.
// 연결 종료와 맵 변경 때 전투 토글을 지운다.
// "저장 안 함"은 데이터 로드가 끝날 때까지 유지해서 시험 수치가 저장되지 않게 한다.
//============================================================

static const char g_sRSDebugSkillName[][] =
{
	"정수의 힘",
	"탄약 제작",
	"전술 매그넘",
	"쓸만한 저격소총",
	"무한 밀치기",
	"용맹한 기운",
	"화염 오로라",
	"흑월식",
	"파이어볼",
	"치명적 속도",
	"피바라기",
	"마이스터 할인",
	"탄약 강화",
	"뒷거래",
	"홀리심볼",
	"축복",
	"F-18 공습",
	"감시 포탑",
	"차지샷",
	"집중 공격",
	"피닉스 빔",
	"태양의 검",
	"썬더 볼트",
	"매직 앰플리피케이션",
	"번개검",
	"소드마스터의 긍지",
	"확산탄",
	"고성능 각성탄",
	"마이스터 예비(TR)",
	"제네시스",
	"매직 앰플리피케이션(비숍)"
};

static const int g_iRSDebugSkillMax[] =
{
	20, 50, 30, 30, 10, 40, 30, 40, 40, 30, 30,
	20, 40, 30, 30, 30, 30, 50, 50, 30, 40, 40,
	40, 30, 30, 30, 30, 30, 30, 30, 30
};

static const char g_sRSDebugJobName[][] =
{
	"없음",
	"전술가",
	"레인저",
	"팔라딘",
	"아크메이지",
	"소드마스터",
	"마이스터",
	"비숍"
};

ConVar g_hRSDebugEnable = null;
TopMenu g_hRSDebugTopMenu = null;
TopMenuObject g_RSDebugCategory = INVALID_TOPMENUOBJECT;
Handle g_hRSDebugTimer = INVALID_HANDLE;

int g_iRSDebugTarget[MAXPLAYERS + 1];
bool g_bRS_DebugNoCd[MAXPLAYERS + 1];
bool g_bRS_DebugGod[MAXPLAYERS + 1];
bool g_bRS_DebugHp[MAXPLAYERS + 1];
bool g_bRS_DebugAmmo[MAXPLAYERS + 1];
bool g_bRS_DebugDmg[MAXPLAYERS + 1];
bool g_bRS_DebugDmgChat[MAXPLAYERS + 1];
bool g_bRS_DebugFree[MAXPLAYERS + 1];
bool g_bRS_DebugXpLock[MAXPLAYERS + 1];
bool g_bRS_DebugNoSave[MAXPLAYERS + 1];
bool g_bRS_DebugDropOnReload[MAXPLAYERS + 1];
bool g_bRSDebugHooked[MAXPLAYERS + 1];
bool g_bRS_DebugForceSave = false;

bool g_bRSDebugDirectorPaused = false;
bool g_bRSDebugLimitsSaved = false;
int g_iRSDebugOldNoSpecials = 0;
int g_iRSDebugOldNoMobs = 0;
int g_iRSDebugOldNoBosses = 0;
int g_iRSDebugOldCommon = 0;

bool g_bRSDebugPrecached = false;
int g_iRSDebugDummyUserId = 0;
int g_iRSDebugDummyEnt = INVALID_ENT_REFERENCE;
bool g_bRSDebugDummyPlayer = false;
float g_fRSDebugDummyPos[3];
float g_fRSDebugDummyAng[3];
int g_iRSDebugLastUserId = 0;
int g_iRSDebugLastEnt = INVALID_ENT_REFERENCE;
bool g_bRSDebugLastPlayer = false;
float g_fRSDebugLastPos[3];
float g_fRSDebugLastAng[3];

#define RS_DEBUG_MODEL "models/infected/common_male_tshirt_cargos.mdl"
#define RS_DEBUG_DUMMY_HEALTH 1000000

stock bool RS_Debug_IsEnabled()
{
	return g_hRSDebugEnable != null && g_hRSDebugEnable.BoolValue;
}

stock bool RS_Debug_NoCooldown(int client)
{
	if (g_bRS_DebugNoCooldown)
		return true;
	if (client < 1 || client > MaxClients)
		return false;
	return g_bRS_DebugNoCd[client];
}

stock bool RS_Debug_IsXpLocked(int client)
{
	return client >= 1 && client <= MaxClients && g_bRS_DebugXpLock[client];
}

stock bool RS_Debug_IsFreeShop(int client)
{
	return RS_Debug_IsEnabled()
		&& client >= 1 && client <= MaxClients
		&& g_bRS_DebugFree[client];
}

stock bool RS_Debug_ShouldSkipSave(int client)
{
	if (g_bRS_DebugForceSave)
		return false;
	return client >= 1 && client <= MaxClients && g_bRS_DebugNoSave[client];
}

stock bool RS_Debug_CanUse(int client)
{
	if (!RS_Debug_IsEnabled())
		return false;
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
		return false;
	return CheckCommandAccess(client, "sm_debugmenu", ADMFLAG_ROOT, false);
}

stock void RS_Debug_Deny(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return;
	if (!RS_Debug_IsEnabled())
		PrintToChat(client, "\x04[RS]\x03 디버그 메뉴가 꺼져 있습니다. \x04rpg_debug_enable 1");
	else
		PrintToChat(client, "\x04[RS]\x03 루트 관리자만 디버그 메뉴를 사용할 수 있습니다.");
}

stock void RS_Debug_Log(int admin, int target, const char[] action, const char[] detail)
{
	char path[PLATFORM_MAX_PATH];
	char adminName[64];
	char targetName[64];
	char adminId[64];
	char targetId[64];
	BuildPath(Path_SM, path, sizeof(path), "logs/RS_Debug.log");
	RS_Debug_Actor(admin, adminName, sizeof(adminName), adminId, sizeof(adminId));
	RS_Debug_Actor(target, targetName, sizeof(targetName), targetId, sizeof(targetId));
	LogToFile(path, "admin=\"%s\" steam=\"%s\" target=\"%s\" steam=\"%s\" action=\"%s\" detail=\"%s\"",
		adminName, adminId, targetName, targetId, action, detail);
}

stock void RS_Debug_Actor(int client, char[] name, int nameLen, char[] auth, int authLen)
{
	strcopy(name, nameLen, "없음");
	strcopy(auth, authLen, "없음");
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return;
	GetClientName(client, name, nameLen);
	if (!GetClientAuthId(client, AuthId_Steam2, auth, authLen, false))
		strcopy(auth, authLen, "확인실패");
	else
	{
		char masked[64];
		RS_MaskSteamId(auth, masked, sizeof(masked));
		strcopy(auth, authLen, masked);
	}
}

stock void RS_Debug_Tell(int admin, int target, const char[] message)
{
	if (admin >= 1 && admin <= MaxClients && IsClientInGame(admin))
		PrintToChat(admin, "\x04[RS]\x03 %s", message);
	if (target != admin && target >= 1 && target <= MaxClients && IsClientInGame(target) && !IsFakeClient(target))
		PrintToChat(target, "\x04[RS]\x03 %s", message);
}

stock int RS_Debug_Target(int admin)
{
	int userid = g_iRSDebugTarget[admin];
	if (userid == 0)
		return admin;
	int target = GetClientOfUserId(userid);
	if (target < 1 || !IsClientInGame(target) || IsFakeClient(target))
	{
		g_iRSDebugTarget[admin] = 0;
		return admin;
	}
	return target;
}

stock bool RS_Debug_RequireLoaded(int admin, int target)
{
	if (target < 1 || target > MaxClients || !IsClientInGame(target) || IsFakeClient(target))
	{
		RS_Debug_Tell(admin, 0, "대상 플레이어를 찾을 수 없습니다.");
		return false;
	}
	if (!g_bRPGDataLoaded[target])
	{
		PrintToChat(admin, "\x04[RS]\x03 %N 님의 캐릭터 데이터를 아직 불러오지 않았습니다.", target);
		return false;
	}
	return true;
}

stock int RS_Debug_Clamp(int value, int minValue, int maxValue)
{
	if (value < minValue)
		return minValue;
	if (maxValue >= minValue && value > maxValue)
		return maxValue;
	return value;
}

stock int RS_Debug_ApplyMode(int current, const char[] mode, int minValue, int maxValue)
{
	if (StrEqual(mode, "p1"))
		current += 1;
	else if (StrEqual(mode, "p10"))
		current += 10;
	else if (StrEqual(mode, "max"))
		current = maxValue;
	else if (StrEqual(mode, "min"))
		current = minValue;
	return RS_Debug_Clamp(current, minValue, maxValue);
}

void RS_Debug_OnPluginStart()
{
	g_hRSDebugEnable = CreateConVar(
		"rpg_debug_enable",
		"0",
		"RPG 개발자 디버그 메뉴. 0이면 sm_debugmenu와 관리자 메뉴 카테고리를 사용할 수 없다.",
		FCVAR_NONE,
		true, 0.0, true, 1.0);
	g_hRSDebugEnable.AddChangeHook(RS_Debug_EnableChanged);
	RegAdminCmd("sm_debugmenu", RS_Debug_Command, ADMFLAG_ROOT, "RPG 개발자 디버그 메뉴를 엽니다.");

	HookEvent("player_hurt", RS_Debug_EventPlayerHurt, EventHookMode_Post);
	HookEvent("infected_hurt", RS_Debug_EventInfectedHurt, EventHookMode_Post);
	HookEventEx("witch_hurt", RS_Debug_EventWitchHurt, EventHookMode_Post);

	if (LibraryExists("adminmenu"))
	{
		TopMenu topmenu = GetAdminTopMenu();
		if (topmenu != null)
			OnAdminMenuReady(topmenu);
	}
}

public void RS_Debug_EnableChanged(ConVar convar, const char[] oldValue, const char[] newValue)
{
	if (!RS_Debug_IsEnabled())
		RS_Debug_ShutdownRuntime();
	RS_Debug_SyncAdminMenu();
}

public void OnPluginEnd()
{
	RS_Data_OnPluginEnd();
	RS_AgiSpeed_RestoreAll();
	RS_Debug_RemoveDummy(false);
	for (int client = 1; client <= MaxClients; client++)
	{
		if (g_bRS_DebugGod[client] && IsClientInGame(client))
			SetEntProp(client, Prop_Data, "m_takedamage", 2);
		g_bRS_DebugGod[client] = false;
		g_bRS_DebugHp[client] = false;
		g_bRS_DebugAmmo[client] = false;
		g_bRS_DebugNoCd[client] = false;
		g_bRS_DebugXpLock[client] = false;
	}
	g_bRS_DebugNoCooldown = false;
	RS_Debug_ResumeDirector();
	RS_Debug_StopTimer();
}

public Action RS_Debug_Command(int client, int args)
{
	if (client < 1 || client > MaxClients)
	{
		ReplyToCommand(client, "[RS] 디버그 메뉴는 게임 안에서만 열 수 있습니다.");
		return Plugin_Handled;
	}
	if (!RS_Debug_CanUse(client))
	{
		RS_Debug_Deny(client);
		return Plugin_Handled;
	}
	RS_Debug_DrawMain(client);
	return Plugin_Handled;
}

public void OnLibraryAdded(const char[] name)
{
	if (!StrEqual(name, "adminmenu", false))
		return;
	TopMenu topmenu = GetAdminTopMenu();
	if (topmenu != null)
		OnAdminMenuReady(topmenu);
}

public void OnLibraryRemoved(const char[] name)
{
	if (!StrEqual(name, "adminmenu", false))
		return;
	g_hRSDebugTopMenu = null;
	g_RSDebugCategory = INVALID_TOPMENUOBJECT;
}

public void OnAdminMenuReady(Handle aTopMenu)
{
	g_hRSDebugTopMenu = TopMenu.FromHandle(aTopMenu);
	g_RSDebugCategory = g_hRSDebugTopMenu.FindCategory("RSDebug");
	RS_Debug_SyncAdminMenu();
}

void RS_Debug_SyncAdminMenu()
{
	if (g_hRSDebugTopMenu == null)
		return;

	if (!RS_Debug_IsEnabled())
	{
		if (g_RSDebugCategory != INVALID_TOPMENUOBJECT)
		{
			RemoveFromTopMenu(g_hRSDebugTopMenu, g_RSDebugCategory);
			g_RSDebugCategory = INVALID_TOPMENUOBJECT;
		}
		return;
	}

	if (g_RSDebugCategory != INVALID_TOPMENUOBJECT)
		return;

	g_RSDebugCategory = AddToTopMenu(
		g_hRSDebugTopMenu,
		"RSDebug",
		TopMenuObject_Category,
		RS_Debug_TopHandler,
		INVALID_TOPMENUOBJECT,
		"sm_debugmenu",
		ADMFLAG_ROOT);
	if (g_RSDebugCategory == INVALID_TOPMENUOBJECT)
		return;

	RS_Debug_AddAdminItem("RSDebug_Main", "main");
	RS_Debug_AddAdminItem("RSDebug_Char", "char");
	RS_Debug_AddAdminItem("RSDebug_Combat", "combat");
	RS_Debug_AddAdminItem("RSDebug_Spawn", "spawn");
	RS_Debug_AddAdminItem("RSDebug_Data", "data");
}

void RS_Debug_AddAdminItem(const char[] name, const char[] info)
{
	AddToTopMenu(
		g_hRSDebugTopMenu,
		name,
		TopMenuObject_Item,
		RS_Debug_TopHandler,
		g_RSDebugCategory,
		"sm_debugmenu",
		ADMFLAG_ROOT,
		info);
}

public void RS_Debug_TopHandler(TopMenu topmenu, TopMenuAction action, TopMenuObject object_id, int param, char[] buffer, int maxlength)
{
	char info[16];
	if (action == TopMenuAction_DisplayTitle)
	{
		strcopy(buffer, maxlength, "RPG TEST MODE");
		return;
	}
	if (action == TopMenuAction_DisplayOption || action == TopMenuAction_SelectOption || action == TopMenuAction_DrawOption)
		GetTopMenuInfoString(topmenu, object_id, info, sizeof(info));

	if (action == TopMenuAction_DisplayOption)
	{
		if (StrEqual(info, "char"))
			strcopy(buffer, maxlength, "캐릭터");
		else if (StrEqual(info, "combat"))
			strcopy(buffer, maxlength, "전투와 스킬");
		else if (StrEqual(info, "spawn"))
			strcopy(buffer, maxlength, "소환과 환경");
		else if (StrEqual(info, "data"))
			strcopy(buffer, maxlength, "데이터와 저장");
		else if (StrEqual(info, "main"))
			strcopy(buffer, maxlength, "디버그 메뉴");
		else
			strcopy(buffer, maxlength, "RPG TEST MODE");
		return;
	}
	if (action == TopMenuAction_DrawOption)
	{
		if (!RS_Debug_IsEnabled())
			buffer[0] = view_as<char>(ITEMDRAW_IGNORE);
		return;
	}
	if (action != TopMenuAction_SelectOption)
		return;
	if (!RS_Debug_CanUse(param))
	{
		RS_Debug_Deny(param);
		return;
	}
	RS_Debug_OpenSection(param, info);
}

void RS_Debug_OpenSection(int client, const char[] section)
{
	if (StrEqual(section, "char"))
		RS_Debug_DrawCharacter(client);
	else if (StrEqual(section, "combat"))
		RS_Debug_DrawCombat(client);
	else if (StrEqual(section, "spawn"))
		RS_Debug_DrawSpawn(client);
	else if (StrEqual(section, "data"))
		RS_Debug_DrawData(client);
	else
		RS_Debug_DrawMain(client);
}

void RS_Debug_OnMapStart()
{
	g_bRSDebugPrecached = false;
	RS_Debug_Precache();
	g_hRSDebugTimer = INVALID_HANDLE;
	RS_Debug_ClearCombatAll();
	if (g_bRSDebugDirectorPaused)
		RS_Debug_ResumeDirector();
}

void RS_Debug_OnMapEnd()
{
	RS_Debug_DropNoSavePlayers();
	RS_Debug_RemoveDummy(false);
	RS_Debug_ClearCombatAll();
	RS_Debug_ResumeDirector();
	RS_Debug_StopTimer();
}

void RS_Debug_ShutdownRuntime()
{
	RS_Debug_DropNoSavePlayers();
	RS_Debug_RemoveDummy(false);
	RS_Debug_ClearCombatAll();
	RS_Debug_ResumeDirector();
	RS_Debug_StopTimer();
}

void RS_Debug_DropNoSavePlayers()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		if (!g_bRS_DebugNoSave[client])
			continue;
		if (RS_Data_RequestReload(client))
			g_bRS_DebugDropOnReload[client] = true;
	}
}

void RS_Debug_OnPlayerLoaded(int client)
{
	if (client < 1 || client > MaxClients || !g_bRS_DebugDropOnReload[client])
		return;
	g_bRS_DebugDropOnReload[client] = false;
	g_bRS_DebugNoSave[client] = false;
}

void RS_Debug_OnClientConnected(int client)
{
	RS_Debug_ResetClient(client);
}

void RS_Debug_OnClientDisconnect(int client)
{
	bool hadState = RS_Debug_ClientHasState(client);
	if (hadState)
		RS_Debug_Log(client, client, "연결 종료", "디버그 상태를 해제");
	if (g_bRSDebugHooked[client])
	{
		SDKUnhook(client, SDKHook_OnTakeDamage, RS_Debug_OnTakeDamage);
		g_bRSDebugHooked[client] = false;
	}
	if (g_iRSDebugDummyUserId != 0 && GetClientOfUserId(g_iRSDebugDummyUserId) == client)
		RS_Debug_RemoveDummy(false);
	RS_Debug_ResetClient(client);
	RS_Debug_EnsureTimer();
}

void RS_Debug_HookClient(int client)
{
	RS_Debug_UpdateDamageHook(client);
}

void RS_Debug_ResetClient(int client)
{
	if (client < 1 || client > MaxClients)
		return;
	g_iRSDebugTarget[client] = 0;
	g_bRS_DebugNoCd[client] = false;
	g_bRS_DebugGod[client] = false;
	g_bRS_DebugHp[client] = false;
	g_bRS_DebugAmmo[client] = false;
	g_bRS_DebugDmg[client] = false;
	g_bRS_DebugDmgChat[client] = false;
	g_bRS_DebugFree[client] = false;
	g_bRS_DebugXpLock[client] = false;
	g_bRS_DebugNoSave[client] = false;
	g_bRS_DebugDropOnReload[client] = false;
	g_bRSDebugHooked[client] = false;
}

bool RS_Debug_ClientHasState(int client)
{
	return g_bRS_DebugNoCd[client] || g_bRS_DebugGod[client] || g_bRS_DebugHp[client]
		|| g_bRS_DebugAmmo[client] || g_bRS_DebugDmg[client] || g_bRS_DebugFree[client]
		|| g_bRS_DebugXpLock[client] || g_bRS_DebugNoSave[client];
}

void RS_Debug_ClearCombatAll()
{
	g_bRS_DebugNoCooldown = false;
	for (int client = 1; client <= MaxClients; client++)
		RS_Debug_ClearCombatClient(client);
}

void RS_Debug_ClearCombatClient(int client)
{
	if (client < 1 || client > MaxClients)
		return;
	bool wasGod = g_bRS_DebugGod[client];
	g_bRS_DebugNoCd[client] = false;
	g_bRS_DebugGod[client] = false;
	g_bRS_DebugHp[client] = false;
	g_bRS_DebugAmmo[client] = false;
	g_bRS_DebugDmg[client] = false;
	g_bRS_DebugDmgChat[client] = false;
	g_bRS_DebugFree[client] = false;
	g_bRS_DebugXpLock[client] = false;
	if (wasGod && IsClientInGame(client))
		SetEntProp(client, Prop_Data, "m_takedamage", 2);
	RS_Debug_UpdateDamageHook(client);
}

void RS_Debug_UpdateDamageHook(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return;
	bool want = g_bRS_DebugGod[client] || g_bRS_DebugHp[client];
	if (want && !g_bRSDebugHooked[client])
	{
		SDKHook(client, SDKHook_OnTakeDamage, RS_Debug_OnTakeDamage);
		g_bRSDebugHooked[client] = true;
	}
	else if (!want && g_bRSDebugHooked[client])
	{
		SDKUnhook(client, SDKHook_OnTakeDamage, RS_Debug_OnTakeDamage);
		g_bRSDebugHooked[client] = false;
	}
}

public Action RS_Debug_OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
	if (victim < 1 || victim > MaxClients)
		return Plugin_Continue;
	if (g_bRS_DebugGod[victim])
	{
		damage = 0.0;
		return Plugin_Handled;
	}
	if (g_bRS_DebugHp[victim] && damage > 0.0 && IsPlayerAlive(victim))
	{
		int health = GetClientHealth(victim);
		if (health > 1 && damage >= float(health))
		{
			damage = float(health - 1);
			return Plugin_Changed;
		}
	}
	return Plugin_Continue;
}

void RS_Debug_EnsureTimer()
{
	if (!RS_Debug_NeedsTimer())
	{
		RS_Debug_StopTimer();
		return;
	}
	if (g_hRSDebugTimer != INVALID_HANDLE)
		return;
	g_hRSDebugTimer = CreateTimer(0.10, RS_Debug_Tick, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

void RS_Debug_StopTimer()
{
	if (g_hRSDebugTimer == INVALID_HANDLE)
		return;
	KillTimer(g_hRSDebugTimer);
	g_hRSDebugTimer = INVALID_HANDLE;
}

bool RS_Debug_NeedsTimer()
{
	if (g_bRSDebugDummyPlayer || g_iRSDebugDummyEnt != INVALID_ENT_REFERENCE)
		return true;
	for (int client = 1; client <= MaxClients; client++)
	{
		if (g_bRS_DebugGod[client] || g_bRS_DebugHp[client] || g_bRS_DebugAmmo[client])
			return true;
	}
	return false;
}

public Action RS_Debug_Tick(Handle timer)
{
	g_hRSDebugTimer = timer;
	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client) || IsFakeClient(client))
			continue;
		if (g_bRS_DebugGod[client])
		{
			SetEntProp(client, Prop_Data, "m_takedamage", 0);
			RS_Debug_LiftIncap(client);
			if (IsPlayerAlive(client) && !IsPlayerIncap(client))
				RPG_ApplyHealthStat(client, true);
		}
		else if (g_bRS_DebugHp[client] && IsPlayerAlive(client))
		{
			RS_Debug_LiftIncap(client);
			if (!IsPlayerIncap(client))
				RPG_ApplyHealthStat(client, true);
		}
		if (g_bRS_DebugAmmo[client] && IsPlayerAlive(client))
			RS_Debug_FillAmmo(client);
	}
	RS_Debug_PinDummy();
	if (!RS_Debug_NeedsTimer())
	{
		g_hRSDebugTimer = INVALID_HANDLE;
		return Plugin_Stop;
	}
	return Plugin_Continue;
}

void RS_Debug_LiftIncap(int client)
{
	if (!IsPlayerAlive(client) || !IsPlayerIncap(client))
		return;
	if (GetFeatureStatus(FeatureType_Native, "L4D_ReviveSurvivor") != FeatureStatus_Available)
		return;
	L4D_ReviveSurvivor(client);
}

void RS_Debug_FillAmmo(int client)
{
	int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	if (weapon <= MaxClients || !IsValidEntity(weapon))
		return;
	if (HasEntProp(weapon, Prop_Send, "m_iClip1"))
	{
		int clip = GetEntProp(weapon, Prop_Send, "m_iClip1");
		if (clip >= 0 && clip < 250)
			SetEntProp(weapon, Prop_Send, "m_iClip1", 250);
	}
	if (!HasEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType"))
		return;
	int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
	int ammoOffset = FindDataMapInfo(client, "m_iAmmo");
	if (ammoType < 0 || ammoType > 31 || ammoOffset == -1)
		return;
	SetEntData(client, ammoOffset + (ammoType * 4), 999, 4, true);
}

stock bool RS_Debug_WantsDamage(int attacker)
{
	return RS_Debug_IsEnabled()
		&& attacker >= 1 && attacker <= MaxClients
		&& IsClientInGame(attacker)
		&& g_bRS_DebugDmg[attacker];
}

public void RS_Debug_EventPlayerHurt(Event event, const char[] name, bool dontBroadcast)
{
	int attacker = GetClientOfUserId(event.GetInt("attacker"));
	if (!RS_Debug_WantsDamage(attacker))
		return;
	int damage = event.GetInt("dmg_health");
	if (damage < 1)
		return;
	int victim = GetClientOfUserId(event.GetInt("userid"));
	char kind[48];
	RS_Debug_PlayerKind(victim, kind, sizeof(kind));
	RS_Debug_ShowDamage(attacker, kind, damage, event.GetInt("health"));
}

public void RS_Debug_EventInfectedHurt(Event event, const char[] name, bool dontBroadcast)
{
	int attacker = GetClientOfUserId(event.GetInt("attacker"));
	if (!RS_Debug_WantsDamage(attacker))
		return;
	int damage = event.GetInt("amount");
	if (damage < 1)
		return;
	int health = RS_Debug_EntityHealth(event.GetInt("entityid"));
	RS_Debug_ShowDamage(attacker, "일반 좀비", damage, health);
}

public void RS_Debug_EventWitchHurt(Event event, const char[] name, bool dontBroadcast)
{
	int attacker = GetClientOfUserId(event.GetInt("userid"));
	if (!RS_Debug_WantsDamage(attacker))
		return;
	int damage = event.GetInt("damage");
	if (damage < 1)
		return;
	int health = RS_Debug_EntityHealth(event.GetInt("witchid"));
	RS_Debug_ShowDamage(attacker, "위치", damage, health);
}

void RS_Debug_PlayerKind(int client, char[] buffer, int maxlen)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
	{
		strcopy(buffer, maxlen, "대상");
		return;
	}
	if (GetClientTeam(client) != TEAM_INFECTED)
	{
		strcopy(buffer, maxlen, "생존자");
		return;
	}
	int zombie = GetEntProp(client, Prop_Send, "m_zombieClass");
	switch (zombie)
	{
		case ZC_SMOKER: strcopy(buffer, maxlen, "스모커");
		case ZC_BOOMER: strcopy(buffer, maxlen, "부머");
		case ZC_HUNTER: strcopy(buffer, maxlen, "헌터");
		case ZC_SPITTER: strcopy(buffer, maxlen, "스피터");
		case ZC_JOCKEY: strcopy(buffer, maxlen, "조키");
		case ZC_CHARGER: strcopy(buffer, maxlen, "차저");
		case ZC_TANK: strcopy(buffer, maxlen, "탱크");
		default: strcopy(buffer, maxlen, "특수 감염자");
	}
}

int RS_Debug_EntityHealth(int entity)
{
	if (entity <= 0 || !IsValidEntity(entity) || !HasEntProp(entity, Prop_Data, "m_iHealth"))
		return 0;
	return GetEntProp(entity, Prop_Data, "m_iHealth");
}

void RS_Debug_ShowDamage(int attacker, const char[] kind, int damage, int health)
{
	PrintHintText(attacker, "피해 %d | %s | 체력 %d", damage, kind, health);
	PrintToConsole(attacker, "[RS Debug] 피해 %d | %s | 체력 %d", damage, kind, health);
	if (g_bRS_DebugDmgChat[attacker])
		PrintToChat(attacker, "\x04[RS Debug]\x03 피해 \x04%d\x03 | %s | 체력 \x04%d", damage, kind, health);
}

void RS_Debug_Toggle(int admin, int target, const char[] action, bool &flag)
{
	flag = !flag;
	char detail[64];
	Format(detail, sizeof(detail), flag ? "켬" : "끔");
	RS_Debug_Log(admin, target, action, detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | %s: \x04%s", target, action, detail);
	if (StrEqual(action, "쿨타임 자동 해제") && flag)
		RS_Debug_ClearClientCooldowns(target);
	if (StrEqual(action, "무적") && !flag && IsClientInGame(target))
		SetEntProp(target, Prop_Data, "m_takedamage", 2);
	RS_Debug_UpdateDamageHook(target);
	RS_Debug_EnsureTimer();
}

void RS_Debug_RefreshBody(int client)
{
	RS_Debug_ClearReadyFlags(client);
	InitSkillReadyFlags(client);
	if (JD2[client] == 3 && WA2_PHMLv[client] > 0)
		RS_WA2_InitializeClient(client);
	if (MA1_PWLv[client] >= 40 && JD[client] == 6)
		MA1_PWBL[client] = true;
	RS_ResetSurvivorLaggedMovement(client);
	RebuildStatus(client);
	if (IsPlayerAlive(client))
		RPG_ApplyHealthStat(client, false);
	RS_Data_MarkDirty(client);
}

void RS_Debug_ClearReadyFlags(int client)
{
	TC1_MABL[client] = false;
	TC1_SABL[client] = false;
	WA1_BSBL[client] = false;
	AM1_BZBL[client] = false;
	AM1_INBL[client] = false;
	MA1_BTBL[client] = false;
	MA1_PWBL[client] = false;
	BS1_HSBL[client] = false;
	BS1_BBL[client] = false;
	TC2_F18BL[client] = false;
	TC2_SMBL[client] = false;
	AM2_LFBL[client] = false;
	WA2_PHM[client] = false;
	BS2_GSBL[client] = false;
}

stock int RS_Debug_GetSkill(int client, int id)
{
	switch (id)
	{
		case 0: return C_EP[client];
		case 1: return TC1_MALv[client];
		case 2: return TC1_TMLv[client];
		case 3: return RG1_PRLv[client];
		case 4: return RG1_ISLv[client];
		case 5: return WA1_BSLv[client];
		case 6: return WA1_FALv[client];
		case 7: return AM1_BZLv[client];
		case 8: return AM1_INLv[client];
		case 9: return SM_GSLv[client];
		case 10: return SM_LSLv[client];
		case 11: return MA1_DCLv[client];
		case 12: return MA1_PWLv[client];
		case 13: return MA1_BTLv[client];
		case 14: return BS1_HSLv[client];
		case 15: return BS1_HLv[client];
		case 16: return TC2_F18Lv[client];
		case 17: return TC2_SMLv[client];
		case 18: return RG2_CRLv[client];
		case 19: return RG2_FCLv[client];
		case 20: return WA2_PHMLv[client];
		case 21: return WA2_DOELv[client];
		case 22: return AM2_LFLv[client];
		case 23: return AM2_MALv[client];
		case 24: return SM2_LSLv[client];
		case 25: return SM2_PDLv[client];
		case 26: return MA2_LSWLv[client];
		case 27: return MA2_HPWLv[client];
		case 28: return MA2_TRLv[client];
		case 29: return BS2_GSLv[client];
		case 30: return BS2_MALv[client];
	}
	return 0;
}

stock void RS_Debug_SetSkill(int client, int id, int value)
{
	switch (id)
	{
		case 0: C_EP[client] = value;
		case 1: TC1_MALv[client] = value;
		case 2: TC1_TMLv[client] = value;
		case 3: RG1_PRLv[client] = value;
		case 4: RG1_ISLv[client] = value;
		case 5: WA1_BSLv[client] = value;
		case 6: WA1_FALv[client] = value;
		case 7: AM1_BZLv[client] = value;
		case 8: AM1_INLv[client] = value;
		case 9: SM_GSLv[client] = value;
		case 10: SM_LSLv[client] = value;
		case 11: MA1_DCLv[client] = value;
		case 12: MA1_PWLv[client] = value;
		case 13: MA1_BTLv[client] = value;
		case 14: BS1_HSLv[client] = value;
		case 15: BS1_HLv[client] = value;
		case 16: TC2_F18Lv[client] = value;
		case 17: TC2_SMLv[client] = value;
		case 18: RG2_CRLv[client] = value;
		case 19: RG2_FCLv[client] = value;
		case 20: WA2_PHMLv[client] = value;
		case 21: WA2_DOELv[client] = value;
		case 22: AM2_LFLv[client] = value;
		case 23: AM2_MALv[client] = value;
		case 24: SM2_LSLv[client] = value;
		case 25: SM2_PDLv[client] = value;
		case 26: MA2_LSWLv[client] = value;
		case 27: MA2_HPWLv[client] = value;
		case 28: MA2_TRLv[client] = value;
		case 29: BS2_GSLv[client] = value;
		case 30: BS2_MALv[client] = value;
	}
}

int RS_Debug_StatValue(int client, int stat)
{
	switch (stat)
	{
		case 0: return Str[client];
		case 1: return Agi[client];
		case 2: return Endurance[client];
		case 3: return Intelligence[client];
		case 4: return StatusPoint[client];
		case 5: return SkillPoint[client];
	}
	return 0;
}

void RS_Debug_SetStatValue(int client, int stat, int value)
{
	switch (stat)
	{
		case 0: Str[client] = value;
		case 1: Agi[client] = value;
		case 2: Endurance[client] = value;
		case 3: Intelligence[client] = value;
		case 4: StatusPoint[client] = value;
		case 5: SkillPoint[client] = value;
	}
}

int RS_Debug_StatLimit(int stat)
{
	switch (stat)
	{
		case 0: return GetConVarInt(strlimit);
		case 1: return GetConVarInt(agilimit);
		case 2: return GetConVarInt(endurancelimit);
		case 3: return GetConVarInt(intelligencelimit);
		case 4, 5: return 9999;
	}
	return 0;
}

void RS_Debug_StatName(int stat, char[] buffer, int maxlen)
{
	switch (stat)
	{
		case 0: strcopy(buffer, maxlen, "힘");
		case 1: strcopy(buffer, maxlen, "민첩");
		case 2: strcopy(buffer, maxlen, "인내");
		case 3: strcopy(buffer, maxlen, "지능");
		case 4: strcopy(buffer, maxlen, "남은 스탯 포인트");
		case 5: strcopy(buffer, maxlen, "남은 스킬 포인트");
		default: strcopy(buffer, maxlen, "스탯");
	}
}

int RS_Debug_MaxLevel()
{
	int maxLevel = GetConVarInt(maxlevel);
	if (maxLevel < 1)
		maxLevel = 1;
	return maxLevel;
}

int RS_Debug_MaxReincarnation()
{
	int maxValue = GetConVarInt(maxreincarnation);
	if (maxValue < 0)
		maxValue = 0;
	return maxValue;
}

int RS_Debug_ExpCap(int client)
{
	if (Lv[client] < 0 || Lv[client] >= RS_Debug_MaxLevel())
		return 0;
	int index = Lv[client];
	if (index >= sizeof(LvUpExp))
		index = sizeof(LvUpExp) - 1;
	int cap = LvUpExp[index] - 1;
	if (cap < 0)
		cap = 0;
	return cap;
}

void RS_Debug_SetJob(int admin, int target, int tier, int job)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	if (job < 0 || job > 7)
		return;
	char jobName[32];
	strcopy(jobName, sizeof(jobName), g_sRSDebugJobName[job]);
	if (tier == 1)
	{
		JD[target] = job;
		JDG[target] = job;
		JobChooseBool[target] = job != 0;
	}
	else
	{
		JD2[target] = job;
		JDG2[target] = job;
		JobChooseBool2[target] = job != 0;
	}
	RS_Debug_RefreshBody(target);
	if (IsPlayerAlive(target))
		UpEpat(target);
	char detail[64];
	Format(detail, sizeof(detail), "%d차 = %s (%d)", tier, jobName, job);
	RS_Debug_Log(admin, target, "직업 변경", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | %d차 직업: \x04%s", target, tier, jobName);
}

void RS_Debug_AdjustLevel(int admin, int target, const char[] mode)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	int before = Lv[target];
	int maxLevel = RS_Debug_MaxLevel();
	if (StrEqual(mode, "min"))
	{
		Lv[target] = 1;
		EXP[target] = 0;
	}
	else
	{
		int goal = RS_Debug_ApplyMode(before, mode, 1, maxLevel);
		int delta = goal - before;
		if (delta > 0)
			RS_Cmd_GiveLevels(target, delta);
		else
			Lv[target] = goal;
	}
	RS_Debug_RefreshBody(target);
	char detail[64];
	Format(detail, sizeof(detail), "%d -> %d", before, Lv[target]);
	RS_Debug_Log(admin, target, "레벨", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | 레벨 \x04%s", target, detail);
}

void RS_Debug_AdjustExp(int admin, int target, const char[] mode)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	int before = EXP[target];
	EXP[target] = RS_Debug_ApplyMode(before, mode, 0, RS_Debug_ExpCap(target));
	RS_Data_MarkDirty(target);
	char detail[64];
	Format(detail, sizeof(detail), "%d -> %d", before, EXP[target]);
	RS_Debug_Log(admin, target, "경험치", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | 경험치 \x04%s\x03 (레벨은 변하지 않습니다)", target, detail);
}

void RS_Debug_AdjustCoins(int admin, int target, const char[] mode)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	int before = coins[target];
	coins[target] = RS_Debug_ApplyMode(before, mode, 0, RPG_MAP_COIN_LIMIT);
	RS_Data_MarkDirty(target);
	char detail[64];
	Format(detail, sizeof(detail), "%d -> %d", before, coins[target]);
	RS_Debug_Log(admin, target, "코인", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | 코인 \x04%s", target, detail);
}

void RS_Debug_AdjustReincarnation(int admin, int target, const char[] mode)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	int before = reincarnation[target];
	reincarnation[target] = RS_Debug_ApplyMode(before, mode, 0, RS_Debug_MaxReincarnation());
	RS_Debug_RefreshBody(target);
	char detail[64];
	Format(detail, sizeof(detail), "%d -> %d", before, reincarnation[target]);
	RS_Debug_Log(admin, target, "환생", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | 환생 \x04%s", target, detail);
}

void RS_Debug_AdjustReincarnationCoins(int admin, int target, const char[] mode)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	int before = reincarnationCoins[target];
	reincarnationCoins[target] = RS_Debug_ApplyMode(before, mode, 0, 10);
	RS_Data_MarkDirty(target);
	char detail[64];
	Format(detail, sizeof(detail), "%d -> %d", before, reincarnationCoins[target]);
	RS_Debug_Log(admin, target, "환생 코인", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | 환생 코인 \x04%s", target, detail);
}

void RS_Debug_AdjustStat(int admin, int target, int stat, const char[] mode)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	if (stat < 0 || stat > 5)
		return;
	int before = RS_Debug_StatValue(target, stat);
	int value = RS_Debug_ApplyMode(before, mode, 0, RS_Debug_StatLimit(stat));
	RS_Debug_SetStatValue(target, stat, value);
	RS_Debug_RefreshBody(target);
	char statName[32];
	char detail[64];
	RS_Debug_StatName(stat, statName, sizeof(statName));
	Format(detail, sizeof(detail), "%s %d -> %d", statName, before, value);
	RS_Debug_Log(admin, target, "스탯", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | %s", target, detail);
}

void RS_Debug_SetAllStats(int admin, int target, bool maximum)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	for (int stat = 0; stat <= 3; stat++)
		RS_Debug_SetStatValue(target, stat, maximum ? RS_Debug_StatLimit(stat) : 0);
	RS_Debug_RefreshBody(target);
	RS_Debug_Log(admin, target, "스탯 일괄", maximum ? "최대" : "초기화");
	PrintToChat(admin, "\x04[RS]\x03 %N | 힘/민첩/인내/지능을 %s했습니다.", target, maximum ? "최대로 맞췄" : "초기화");
}

void RS_Debug_AdjustSkill(int admin, int target, int skill, const char[] mode)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	if (skill < 0 || skill >= sizeof(g_iRSDebugSkillMax))
		return;
	int before = RS_Debug_GetSkill(target, skill);
	int value = RS_Debug_ApplyMode(before, mode, 0, g_iRSDebugSkillMax[skill]);
	RS_Debug_SetSkill(target, skill, value);
	RS_Debug_RefreshBody(target);
	char detail[96];
	Format(detail, sizeof(detail), "%s %d -> %d", g_sRSDebugSkillName[skill], before, value);
	RS_Debug_Log(admin, target, "스킬", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N | %s", target, detail);
}

void RS_Debug_SetAllSkills(int admin, int target, bool maximum)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	for (int skill = 0; skill < sizeof(g_iRSDebugSkillMax); skill++)
		RS_Debug_SetSkill(target, skill, maximum ? g_iRSDebugSkillMax[skill] : 0);
	RS_Debug_RefreshBody(target);
	RS_Debug_Log(admin, target, "스킬 일괄", maximum ? "최대" : "초기화");
	PrintToChat(admin, "\x04[RS]\x03 %N | 모든 스킬 레벨을 %s했습니다.", target, maximum ? "최대로 맞췄" : "초기화");
}

void RS_Debug_Precache()
{
	if (g_bRSDebugPrecached)
		return;
	PrecacheModel(RS_DEBUG_MODEL, true);
	g_bRSDebugPrecached = true;
}

bool RS_Debug_AimPosition(int client, float outPos[3], float outAng[3])
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return false;
	float start[3];
	float angles[3];
	GetClientEyePosition(client, start);
	GetClientEyeAngles(client, angles);
	outAng[0] = 0.0;
	outAng[1] = angles[1];
	outAng[2] = 0.0;
	TR_TraceRayFilter(start, angles, MASK_SOLID, RayType_Infinite, RS_Debug_TraceFilter, client);
	if (!TR_DidHit(null))
	{
		float direction[3];
		GetAngleVectors(angles, direction, NULL_VECTOR, NULL_VECTOR);
		outPos[0] = start[0] + direction[0] * 128.0;
		outPos[1] = start[1] + direction[1] * 128.0;
		outPos[2] = start[2];
		return true;
	}
	float endPos[3];
	float direction[3];
	TR_GetEndPosition(endPos, null);
	GetAngleVectors(angles, direction, NULL_VECTOR, NULL_VECTOR);
	outPos[0] = endPos[0] - direction[0] * 48.0;
	outPos[1] = endPos[1] - direction[1] * 48.0;
	outPos[2] = endPos[2] - direction[2] * 48.0 + 8.0;
	return true;
}

public bool RS_Debug_TraceFilter(int entity, int contentsMask, any data)
{
	if (entity >= 1 && entity <= MaxClients)
		return false;
	return entity != data || contentsMask == CONTENTS_SOLID || contentsMask == 0;
}

void RS_Debug_RememberSpawn(int entity, bool isPlayer, const float pos[3], const float ang[3])
{
	g_bRSDebugLastPlayer = isPlayer;
	RS_Debug_CopyVec(g_fRSDebugLastPos, pos);
	RS_Debug_CopyVec(g_fRSDebugLastAng, ang);
	if (isPlayer)
	{
		g_iRSDebugLastUserId = GetClientUserId(entity);
		g_iRSDebugLastEnt = INVALID_ENT_REFERENCE;
	}
	else
	{
		g_iRSDebugLastUserId = 0;
		g_iRSDebugLastEnt = EntIndexToEntRef(entity);
	}
}

void RS_Debug_SpawnCommand(int admin, const char[] className)
{
	CheatCommand(admin, "z_spawn", className);
}

int RS_Debug_SpawnSpecial(int admin, int zombieClass, const char[] className, const float pos[3], const float ang[3])
{
	if (GetFeatureStatus(FeatureType_Native, "L4D2_SpawnSpecial") == FeatureStatus_Available)
		return L4D2_SpawnSpecial(zombieClass, pos, ang);
	RS_Debug_SpawnCommand(admin, className);
	return 0;
}

int RS_Debug_SpawnTankAt(int admin, const float pos[3], const float ang[3])
{
	if (GetFeatureStatus(FeatureType_Native, "L4D2_SpawnTank") == FeatureStatus_Available)
		return L4D2_SpawnTank(pos, ang);

	RS_Debug_SpawnCommand(admin, "tank");
	return 0;
}

int RS_Debug_SpawnWitchAt(int admin, const float pos[3], const float ang[3])
{
	if (GetFeatureStatus(FeatureType_Native, "L4D2_SpawnWitch") == FeatureStatus_Available)
		return L4D2_SpawnWitch(pos, ang);
	RS_Debug_SpawnCommand(admin, "witch");
	return 0;
}

int RS_Debug_SpawnCommonAt(const float pos[3], const float ang[3], int health)
{
	RS_Debug_Precache();
	int infected = CreateEntityByName("infected");
	if (infected == -1)
		return -1;
	TeleportEntity(infected, pos, ang, NULL_VECTOR);
	DispatchSpawn(infected);
	if (!IsValidEntity(infected))
		return -1;
	ActivateEntity(infected);
	TeleportEntity(infected, pos, ang, NULL_VECTOR);
	if (HasEntProp(infected, Prop_Data, "m_iMaxHealth"))
	{
		SetEntProp(infected, Prop_Data, "m_iMaxHealth", health);
		SetEntProp(infected, Prop_Data, "m_iHealth", health);
	}
	SetEntityModel(infected, RS_DEBUG_MODEL);
	return infected;
}

void RS_Debug_DoSpawn(int admin, const char[] kind)
{
	float pos[3];
	float ang[3];
	if (!RS_Debug_AimPosition(admin, pos, ang))
	{
		RS_Debug_Tell(admin, 0, "조준 위치를 얻지 못했습니다.");
		return;
	}
	int entity = -1;
	bool isPlayer = false;
	char label[48];
	if (StrEqual(kind, "common"))
	{
		entity = RS_Debug_SpawnCommonAt(pos, ang, 50);
		strcopy(label, sizeof(label), "일반 좀비");
	}
	else if (StrEqual(kind, "dummy"))
	{
		entity = RS_Debug_SpawnCommonAt(pos, ang, RS_DEBUG_DUMMY_HEALTH);
		strcopy(label, sizeof(label), "고정 더미");
	}
	else if (StrEqual(kind, "smoker"))
	{
		entity = RS_Debug_SpawnSpecial(admin, ZC_SMOKER, "smoker", pos, ang);
		isPlayer = true;
		strcopy(label, sizeof(label), "스모커");
	}
	else if (StrEqual(kind, "boomer"))
	{
		entity = RS_Debug_SpawnSpecial(admin, ZC_BOOMER, "boomer", pos, ang);
		isPlayer = true;
		strcopy(label, sizeof(label), "부머");
	}
	else if (StrEqual(kind, "hunter"))
	{
		entity = RS_Debug_SpawnSpecial(admin, ZC_HUNTER, "hunter", pos, ang);
		isPlayer = true;
		strcopy(label, sizeof(label), "헌터");
	}
	else if (StrEqual(kind, "spitter"))
	{
		entity = RS_Debug_SpawnSpecial(admin, ZC_SPITTER, "spitter", pos, ang);
		isPlayer = true;
		strcopy(label, sizeof(label), "스피터");
	}
	else if (StrEqual(kind, "jockey"))
	{
		entity = RS_Debug_SpawnSpecial(admin, ZC_JOCKEY, "jockey", pos, ang);
		isPlayer = true;
		strcopy(label, sizeof(label), "조키");
	}
	else if (StrEqual(kind, "charger"))
	{
		entity = RS_Debug_SpawnSpecial(admin, ZC_CHARGER, "charger", pos, ang);
		isPlayer = true;
		strcopy(label, sizeof(label), "차저");
	}
	else if (StrEqual(kind, "witch"))
	{
		entity = RS_Debug_SpawnWitchAt(admin, pos, ang);
		strcopy(label, sizeof(label), "위치");
	}
	else if (StrEqual(kind, "tank"))
	{
		entity = RS_Debug_SpawnTankAt(admin, pos, ang);
		isPlayer = true;
		strcopy(label, sizeof(label), "탱크");
	}
	else
	{
		return;
	}

	char detail[96];
	Format(detail, sizeof(detail), "%s entity=%d pos=%.0f %.0f %.0f", label, entity, pos[0], pos[1], pos[2]);
	RS_Debug_Log(admin, admin, "소환", detail);
	if (entity <= 0)
	{
		PrintToChat(admin, "\x04[RS]\x03 %s 소환에 실패했습니다. 클래스 제한이나 내비 메시를 확인하세요.", label);
		return;
	}
	RS_Debug_RememberSpawn(entity, isPlayer, pos, ang);
	if (StrEqual(kind, "dummy"))
		RS_Debug_BeginDummy(entity, false, pos, ang);
	PrintToChat(admin, "\x04[RS]\x03 %s 을(를) 조준 위치에 소환했습니다.", label);
}

void RS_Debug_BeginDummy(int entity, bool isPlayer, const float pos[3], const float ang[3])
{
	RS_Debug_RemoveDummy(false);
	g_bRSDebugDummyPlayer = isPlayer;
	RS_Debug_CopyVec(g_fRSDebugDummyPos, pos);
	RS_Debug_CopyVec(g_fRSDebugDummyAng, ang);
	if (isPlayer)
	{
		g_iRSDebugDummyUserId = GetClientUserId(entity);
		g_iRSDebugDummyEnt = INVALID_ENT_REFERENCE;
	}
	else
	{
		g_iRSDebugDummyUserId = 0;
		g_iRSDebugDummyEnt = EntIndexToEntRef(entity);
	}
	RS_Debug_PinDummy();
	int pinned = RS_Debug_DummyEntity();
	if (pinned > 0)
		SDKHook(pinned, SDKHook_OnTakeDamagePost, RS_Debug_DummyHurtPost);
	RS_Debug_EnsureTimer();
}

int RS_Debug_DummyEntity()
{
	if (g_bRSDebugDummyPlayer)
		return GetClientOfUserId(g_iRSDebugDummyUserId);
	if (g_iRSDebugDummyEnt == INVALID_ENT_REFERENCE)
		return -1;
	return EntRefToEntIndex(g_iRSDebugDummyEnt);
}

void RS_Debug_PinDummy()
{
	int entity = RS_Debug_DummyEntity();
	if (entity <= 0 || !IsValidEntity(entity))
		return;
	float velocity[3];
	velocity[0] = 0.0;
	velocity[1] = 0.0;
	velocity[2] = 0.0;
	TeleportEntity(entity, g_fRSDebugDummyPos, g_fRSDebugDummyAng, velocity);
	SetEntityMoveType(entity, MOVETYPE_NONE);
	if (HasEntProp(entity, Prop_Data, "m_flLaggedMovementValue"))
		SetEntPropFloat(entity, Prop_Data, "m_flLaggedMovementValue", 0.0);
	if (HasEntProp(entity, Prop_Data, "m_fFlags"))
	{
		int flags = GetEntProp(entity, Prop_Data, "m_fFlags");
		SetEntProp(entity, Prop_Data, "m_fFlags", flags | 32);
	}
	if (HasEntProp(entity, Prop_Data, "m_iHealth"))
	{
		int health = GetEntProp(entity, Prop_Data, "m_iHealth");
		if (health < RS_DEBUG_DUMMY_HEALTH)
		{
			SetEntProp(entity, Prop_Data, "m_iMaxHealth", RS_DEBUG_DUMMY_HEALTH);
			SetEntProp(entity, Prop_Data, "m_iHealth", RS_DEBUG_DUMMY_HEALTH);
		}
	}
}

public void RS_Debug_DummyHurtPost(int victim, int attacker, int inflictor, float damage, int damagetype)
{
	if (victim != RS_Debug_DummyEntity())
		return;
	RS_Debug_PinDummy();
}

void RS_Debug_RemoveDummy(bool killEntity)
{
	int entity = RS_Debug_DummyEntity();
	g_iRSDebugDummyUserId = 0;
	g_iRSDebugDummyEnt = INVALID_ENT_REFERENCE;
	g_bRSDebugDummyPlayer = false;
	if (entity <= 0 || !IsValidEntity(entity))
		return;
	SDKUnhook(entity, SDKHook_OnTakeDamagePost, RS_Debug_DummyHurtPost);
	if (killEntity)
	{
		if (entity <= MaxClients)
			ForcePlayerSuicide(entity);
		else
			AcceptEntityInput(entity, "Kill");
		return;
	}
	SetEntityMoveType(entity, MOVETYPE_WALK);
	if (HasEntProp(entity, Prop_Data, "m_flLaggedMovementValue"))
		SetEntPropFloat(entity, Prop_Data, "m_flLaggedMovementValue", 1.0);
	if (HasEntProp(entity, Prop_Data, "m_fFlags"))
	{
		int flags = GetEntProp(entity, Prop_Data, "m_fFlags");
		SetEntProp(entity, Prop_Data, "m_fFlags", flags & ~32);
	}
}

void RS_Debug_FreezeLast(int admin)
{
	int entity = -1;
	if (g_bRSDebugLastPlayer)
		entity = GetClientOfUserId(g_iRSDebugLastUserId);
	else if (g_iRSDebugLastEnt != INVALID_ENT_REFERENCE)
		entity = EntRefToEntIndex(g_iRSDebugLastEnt);
	if (entity <= 0 || !IsValidEntity(entity))
	{
		RS_Debug_Tell(admin, 0, "고정할 마지막 소환이 없습니다.");
		return;
	}
	RS_Debug_BeginDummy(entity, g_bRSDebugLastPlayer, g_fRSDebugLastPos, g_fRSDebugLastAng);
	RS_Debug_Log(admin, admin, "더미 고정", "마지막 소환");
	RS_Debug_Tell(admin, 0, "마지막 소환을 제자리에 고정했습니다. 맞아도 체력이 복구됩니다.");
}

void RS_Debug_SetDirector(int admin, bool pause)
{
	if (pause == g_bRSDebugDirectorPaused)
	{
		PrintToChat(admin, "\x04[RS]\x03 감염자 스폰 정지는 이미 \x04%s\x03 입니다.", pause ? "켬" : "끔");
		return;
	}
	if (pause)
		RS_Debug_PauseDirector();
	else
		RS_Debug_ResumeDirector();
	RS_Debug_Log(admin, admin, "감염자 스폰", pause ? "정지" : "재개");
	PrintToChat(admin, "\x04[RS]\x03 감염자 자동 스폰을 \x04%s\x03했습니다.", pause ? "멈췄" : "다시 시작");
}

void RS_Debug_PauseDirector()
{
	if (g_bRSDebugDirectorPaused)
		return;
	RS_Debug_StoreLimit("director_no_specials", g_iRSDebugOldNoSpecials, 1);
	RS_Debug_StoreLimit("director_no_mobs", g_iRSDebugOldNoMobs, 1);
	RS_Debug_StoreLimit("director_no_bosses", g_iRSDebugOldNoBosses, 1);
	RS_Debug_StoreLimit("z_common_limit", g_iRSDebugOldCommon, 0);
	g_bRSDebugLimitsSaved = true;
	ServerCommand("director_stop");
	g_bRSDebugDirectorPaused = true;
}

void RS_Debug_StoreLimit(const char[] name, int &saved, int newValue)
{
	ConVar convar = FindConVar(name);
	if (convar == null)
		return;
	saved = convar.IntValue;
	convar.IntValue = newValue;
}

void RS_Debug_ResumeDirector()
{
	if (!g_bRSDebugDirectorPaused && !g_bRSDebugLimitsSaved)
		return;
	if (g_bRSDebugLimitsSaved)
	{
		RS_Debug_RestoreLimit("director_no_specials", g_iRSDebugOldNoSpecials);
		RS_Debug_RestoreLimit("director_no_mobs", g_iRSDebugOldNoMobs);
		RS_Debug_RestoreLimit("director_no_bosses", g_iRSDebugOldNoBosses);
		RS_Debug_RestoreLimit("z_common_limit", g_iRSDebugOldCommon);
		g_bRSDebugLimitsSaved = false;
	}
	if (g_bRSDebugDirectorPaused)
		ServerCommand("director_start");
	g_bRSDebugDirectorPaused = false;
}

void RS_Debug_RestoreLimit(const char[] name, int saved)
{
	ConVar convar = FindConVar(name);
	if (convar != null)
		convar.IntValue = saved;
}

void RS_Debug_KillInfected(int admin)
{
	RS_Debug_RemoveDummy(false);
	int entity = -1;
	while ((entity = FindEntityByClassname(entity, "infected")) != -1)
		AcceptEntityInput(entity, "Kill");
	entity = -1;
	while ((entity = FindEntityByClassname(entity, "witch")) != -1)
		AcceptEntityInput(entity, "Kill");
	entity = -1;
	while ((entity = FindEntityByClassname(entity, "witch_bride")) != -1)
		AcceptEntityInput(entity, "Kill");
	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client) || !IsPlayerAlive(client))
			continue;
		if (GetClientTeam(client) == TEAM_INFECTED)
			ForcePlayerSuicide(client);
	}
	g_iRSDebugLastUserId = 0;
	g_iRSDebugLastEnt = INVALID_ENT_REFERENCE;
	RS_Debug_Log(admin, admin, "감염자 제거", "전원");
	RS_Debug_Tell(admin, 0, "감염자를 제거했습니다.");
}

void RS_Debug_ForceDifficulty(int admin, int difficulty)
{
	if (difficulty < RS_DIFF_EASY || difficulty > RS_DIFF_ULTIMA)
		return;
	g_RS_Difficulty = difficulty;
	switch (difficulty)
	{
		case RS_DIFF_EASY: g_RS_DifficultyMultiplier = 1.00;
		case RS_DIFF_NORMAL: g_RS_DifficultyMultiplier = 1.10;
		case RS_DIFF_ADVANCED: g_RS_DifficultyMultiplier = 1.20;
		case RS_DIFF_EXPERT: g_RS_DifficultyMultiplier = 1.30;
		case RS_DIFF_MASTER: g_RS_DifficultyMultiplier = 1.40;
		case RS_DIFF_ULTIMA: g_RS_DifficultyMultiplier = 1.75;
	}
	g_RS_DifficultyReady = true;
	RS_Difficulty_UnfreezeAll();
	for (int client = 1; client <= MaxClients; client++)
	{
		if (IsClientInGame(client) && IsPlayerAlive(client) && GetClientTeam(client) == TEAM_INFECTED)
			RS_Difficulty_ApplySpecialHealth(client);
	}
	char difficultyName[32];
	char detail[64];
	RS_Difficulty_GetName(difficulty, difficultyName, sizeof(difficultyName));
	Format(detail, sizeof(detail), "%s x%.2f", difficultyName, g_RS_DifficultyMultiplier);
	RS_Debug_Log(admin, admin, "난이도", detail);
	PrintToChatAll("\x04[RS]\x03 디버그로 이번 맵 난이도를 \x04%s\x03 (x%.2f)로 바꿨습니다.", difficultyName, g_RS_DifficultyMultiplier);
}

void RS_Debug_TeleportTarget(int admin, int target)
{
	if (!IsPlayerAlive(target))
	{
		PrintToChat(admin, "\x04[RS]\x03 %N 님은 살아 있지 않습니다. 부활 뒤 이동하세요.", target);
		return;
	}
	float pos[3];
	float ang[3];
	if (!RS_Debug_AimPosition(admin, pos, ang))
	{
		RS_Debug_Tell(admin, 0, "조준 위치를 얻지 못했습니다.");
		return;
	}
	TeleportEntity(target, pos, NULL_VECTOR, NULL_VECTOR);
	char detail[64];
	Format(detail, sizeof(detail), "%.0f %.0f %.0f", pos[0], pos[1], pos[2]);
	RS_Debug_Log(admin, target, "텔레포트", detail);
	PrintToChat(admin, "\x04[RS]\x03 %N 님을 조준 위치로 옮겼습니다.", target);
}

void RS_Debug_ReviveTarget(int admin, int target)
{
	if (GetClientTeam(target) != TEAM_SURVIVOR)
	{
		PrintToChat(admin, "\x04[RS]\x03 %N 님은 생존자가 아닙니다.", target);
		return;
	}
	if (!IsPlayerAlive(target))
	{
		if (GetFeatureStatus(FeatureType_Native, "L4D_RespawnPlayer") != FeatureStatus_Available)
		{
			RS_Debug_Tell(admin, 0, "L4D_RespawnPlayer 를 사용할 수 없습니다.");
			return;
		}
		L4D_RespawnPlayer(target);
		CreateTimer(0.2, RS_Debug_DelayedHeal, GetClientUserId(target), TIMER_FLAG_NO_MAPCHANGE);
		RS_Debug_Log(admin, target, "부활", "리스폰");
		PrintToChat(admin, "\x04[RS]\x03 %N 님을 부활시켰습니다.", target);
		return;
	}
	if (IsPlayerIncap(target))
	{
		RS_Debug_LiftIncap(target);
		RPG_ApplyHealthStat(target, true);
		RS_Debug_Log(admin, target, "부활", "쓰러짐 해제");
		PrintToChat(admin, "\x04[RS]\x03 %N 님의 쓰러짐을 풀고 체력을 채웠습니다.", target);
		return;
	}
	RPG_ApplyHealthStat(target, true);
	RS_Debug_Log(admin, target, "부활", "체력 회복");
	PrintToChat(admin, "\x04[RS]\x03 %N 님은 이미 살아 있어 체력만 채웠습니다.", target);
}

public Action RS_Debug_DelayedHeal(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client > 0 && IsClientInGame(client) && IsPlayerAlive(client))
		RPG_ApplyHealthStat(client, true);
	return Plugin_Stop;
}

void RS_Debug_Dump(int admin, int target)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	char job1[32];
	char job2[32];
	int first = JD[target];
	int second = JD2[target];
	if (first < 0 || first > 7)
		first = 0;
	if (second < 0 || second > 7)
		second = 0;
	strcopy(job1, sizeof(job1), g_sRSDebugJobName[first]);
	strcopy(job2, sizeof(job2), g_sRSDebugJobName[second]);
	PrintToChat(admin, "\x04[RS]\x03 %N | Lv.%d EXP %d/%d | 코인 %d | 환생 %d (%d코인)",
		target, Lv[target], EXP[target], RS_Debug_ExpCap(target), coins[target], reincarnation[target], reincarnationCoins[target]);
	PrintToChat(admin, "\x04[RS]\x03 1차 %s / 2차 %s | 힘 %d 민첩 %d 인내 %d 지능 %d | 스탯P %d 스킬P %d",
		job1, job2, Str[target], Agi[target], Endurance[target], Intelligence[target], StatusPoint[target], SkillPoint[target]);
	PrintToChat(admin, "\x04[RS]\x03 전체 수치는 콘솔(~)에 출력했습니다.");
	PrintToConsole(admin, "[RS Debug] %N Lv=%d EXP=%d coins=%d rein=%d reinCoins=%d",
		target, Lv[target], EXP[target], coins[target], reincarnation[target], reincarnationCoins[target]);
	PrintToConsole(admin, "[RS Debug] job=%s(%d) job2=%s(%d) str=%d agi=%d end=%d int=%d stp=%d skp=%d",
		job1, JD[target], job2, JD2[target], Str[target], Agi[target], Endurance[target], Intelligence[target], StatusPoint[target], SkillPoint[target]);
	PrintToConsole(admin, "[RS Debug] save=%s dirty=%s xpLock=%s freeShop=%s god=%s hp=%s ammo=%s noCd=%s",
		g_bRS_DebugNoSave[target] ? "skip" : "on",
		g_bRPGDataDirty[target] ? "yes" : "no",
		g_bRS_DebugXpLock[target] ? "yes" : "no",
		g_bRS_DebugFree[target] ? "yes" : "no",
		g_bRS_DebugGod[target] ? "yes" : "no",
		g_bRS_DebugHp[target] ? "yes" : "no",
		g_bRS_DebugAmmo[target] ? "yes" : "no",
		g_bRS_DebugNoCd[target] ? "yes" : "no");
	for (int skill = 0; skill < sizeof(g_iRSDebugSkillMax); skill++)
	{
		PrintToConsole(admin, "[RS Debug] skill %s = %d/%d",
			g_sRSDebugSkillName[skill], RS_Debug_GetSkill(target, skill), g_iRSDebugSkillMax[skill]);
	}
	RS_Debug_Log(admin, target, "데이터 출력", "채팅/콘솔");
}

void RS_Debug_ForceSave(int admin, int target)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	g_bRS_DebugForceSave = true;
	RS_Data_SavePlayer(target, false, RPG_DATA_SAVE_NOTIFY_CLIENT);
	g_bRS_DebugForceSave = false;
	RS_Debug_Log(admin, target, "강제 저장", g_bRS_DebugNoSave[target] ? "저장안함 무시" : "일반");
	PrintToChat(admin, "\x04[RS]\x03 %N 님의 데이터를 지금 저장하도록 요청했습니다.", target);
}

void RS_Debug_Reload(int admin, int target)
{
	if (target < 1 || !IsClientInGame(target) || IsFakeClient(target))
	{
		RS_Debug_Tell(admin, 0, "대상 플레이어를 찾을 수 없습니다.");
		return;
	}
	if (g_bRPGDataLoaded[target] && RS_Debug_ShouldSkipSave(target))
	{
		RS_Debug_Tell(admin, target, "저장 안 함이 켜져 있어 재로드를 취소했습니다. 메모리 변경을 버리려면 저장 없이 되돌리기를 사용하세요.");
		RS_Debug_Log(admin, target, "저장 후 재로드", "저장 안 함으로 취소");
		return;
	}
	int result = RS_Data_RequestSaveThenReload(target);
	if (result < 0)
	{
		PrintToChat(admin, "\x04[RS]\x03 %N 님의 파일 재로드를 시작하지 않았습니다. 메모리 데이터는 그대로입니다.", target);
		RS_Debug_Log(admin, target, "저장 후 재로드", "취소");
		return;
	}
	RS_Debug_Log(admin, target, "저장 후 재로드", "완료");
	PrintToChat(admin, "\x04[RS]\x03 %N 님의 데이터를 저장 파일에서 다시 불러옵니다.", target);
}

void RS_Debug_ReloadDiscard(int admin, int target)
{
	if (target < 1 || !IsClientInGame(target) || IsFakeClient(target))
	{
		RS_Debug_Tell(admin, 0, "대상 플레이어를 찾을 수 없습니다.");
		return;
	}
	if (!RS_Data_RequestReload(target))
	{
		PrintToChat(admin, "\x04[RS]\x03 %N 님의 파일 재로드를 시작하지 못했습니다.", target);
		RS_Debug_Log(admin, target, "파일 재로드", "저장 없이 되돌리기 실패");
		return;
	}
	RS_Debug_Log(admin, target, "파일 재로드", "저장 없이 되돌림");
	PrintToChat(admin, "\x04[RS]\x03 %N 님의 메모리 변경을 저장하지 않고 저장 파일의 값으로 되돌립니다.", target);
}

void RS_Debug_ToggleNoSave(int admin, int target)
{
	if (!RS_Debug_RequireLoaded(admin, target))
		return;
	g_bRS_DebugNoSave[target] = !g_bRS_DebugNoSave[target];
	RS_Debug_Log(admin, target, "저장 안 함", g_bRS_DebugNoSave[target] ? "켬" : "끔");
	PrintToChat(admin, "\x04[RS]\x03 %N | 저장 안 함: \x04%s", target, g_bRS_DebugNoSave[target] ? "켬" : "끔");
	if (g_bRS_DebugNoSave[target])
		PrintToChat(admin, "\x04[RS]\x03 이 대상의 변경은 자동 저장, 맵 종료, 퇴장 저장에서 제외됩니다.");
}

Menu RS_Debug_CreateMenu(const char[] title)
{
	Menu menu = new Menu(RS_Debug_MenuHandler);
	menu.SetTitle("%s\n--------------------ǂ", title);
	menu.ExitButton = true;
	return menu;
}

void RS_Debug_Show(int client, Menu menu)
{
	menu.Display(client, MENU_TIME_FOREVER);
}

void RS_Debug_DrawMain(int client)
{
	if (!RS_Debug_CanUse(client))
	{
		RS_Debug_Deny(client);
		return;
	}
	int target = RS_Debug_Target(client);
	char title[128];
	Format(title, sizeof(title), "RPG TEST MODE | TARGET: %N", target);
	Menu menu = RS_Debug_CreateMenu(title);
	menu.AddItem("nav:who", "대상 선택");
	menu.AddItem("nav:char", "캐릭터");
	menu.AddItem("nav:combat", "전투와 스킬");
	menu.AddItem("nav:spawn", "소환과 환경");
	menu.AddItem("nav:data", "데이터와 저장");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawTarget(int client)
{
	Menu menu = RS_Debug_CreateMenu("디버그 대상");
	menu.AddItem("who:0", "나");
	for (int target = 1; target <= MaxClients; target++)
	{
		if (!IsClientInGame(target) || IsFakeClient(target))
			continue;
		char info[16];
		char display[64];
		Format(info, sizeof(info), "who:%d", GetClientUserId(target));
		Format(display, sizeof(display), "%N", target);
		menu.AddItem(info, display);
	}
	menu.AddItem("nav:main", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawCharacter(int client)
{
	int target = RS_Debug_Target(client);
	int firstJob = JD[target];
	int secondJob = JD2[target];
	if (firstJob < 0 || firstJob > 7)
		firstJob = 0;
	if (secondJob < 0 || secondJob > 7)
		secondJob = 0;
	char title[160];
	Format(title, sizeof(title), "캐릭터 | %N | Lv.%d", target, Lv[target]);
	Menu menu = RS_Debug_CreateMenu(title);
	char line[96];
	Format(line, sizeof(line), "1차 직업: %s", g_sRSDebugJobName[firstJob]);
	menu.AddItem("nav:job1", line);
	Format(line, sizeof(line), "2차 직업: %s", g_sRSDebugJobName[secondJob]);
	menu.AddItem("nav:job2", line);
	Format(line, sizeof(line), "레벨 [%d/%d]", Lv[target], RS_Debug_MaxLevel());
	menu.AddItem("nav:lv", line);
	Format(line, sizeof(line), "경험치 [%d] (잠금: %s)", EXP[target], g_bRS_DebugXpLock[target] ? "켬" : "끔");
	menu.AddItem("nav:exp", line);
	menu.AddItem("tg:xplock", g_bRS_DebugXpLock[target] ? "경험치 레벨 잠금: 켬" : "경험치 레벨 잠금: 끔");
	Format(line, sizeof(line), "코인 [%d/%d]", coins[target], RPG_MAP_COIN_LIMIT);
	menu.AddItem("nav:coin", line);
	Format(line, sizeof(line), "환생 [%d/%d]", reincarnation[target], RS_Debug_MaxReincarnation());
	menu.AddItem("nav:rein", line);
	Format(line, sizeof(line), "환생 코인 [%d/10]", reincarnationCoins[target]);
	menu.AddItem("nav:rcoin", line);
	menu.AddItem("nav:stats", "스탯");
	menu.AddItem("nav:skills", "스킬 레벨");
	menu.AddItem("nav:main", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawJobs(int client, int tier)
{
	int target = RS_Debug_Target(client);
	int current = tier == 1 ? JD[target] : JD2[target];
	if (current < 0 || current > 7)
		current = 0;
	char title[64];
	Format(title, sizeof(title), "%d차 직업 | 현재 %s", tier, g_sRSDebugJobName[current]);
	Menu menu = RS_Debug_CreateMenu(title);
	for (int job = 0; job <= 7; job++)
	{
		char info[16];
		Format(info, sizeof(info), "job:%d:%d", tier, job);
		menu.AddItem(info, g_sRSDebugJobName[job]);
	}
	menu.AddItem("nav:char", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawAdjust(int client, const char[] key, const char[] label, int current, int maxValue)
{
	char title[128];
	Format(title, sizeof(title), "%s | 현재 %d / 최대 %d", label, current, maxValue);
	Menu menu = RS_Debug_CreateMenu(title);
	char info[32];
	Format(info, sizeof(info), "set:%s:p1", key);
	menu.AddItem(info, "+1");
	Format(info, sizeof(info), "set:%s:p10", key);
	menu.AddItem(info, "+10");
	Format(info, sizeof(info), "set:%s:max", key);
	menu.AddItem(info, "최대");
	Format(info, sizeof(info), "set:%s:min", key);
	menu.AddItem(info, "초기화");
	if (strncmp(key, "st", 2) == 0)
		menu.AddItem("nav:stats", "뒤로");
	else if (strncmp(key, "sk", 2) == 0)
		menu.AddItem("nav:skills", "뒤로");
	else
		menu.AddItem("nav:char", "뒤로");
	RS_Debug_Show(client, menu);
}

stock void RS_Debug_CopyVec(float dest[3], const float src[3])
{
	dest[0] = src[0];
	dest[1] = src[1];
	dest[2] = src[2];
}

void RS_Debug_DrawStats(int client)
{
	int target = RS_Debug_Target(client);
	Menu menu = RS_Debug_CreateMenu("스탯");
	menu.AddItem("stall:max", "스탯 모두 최대");
	menu.AddItem("stall:min", "스탯 모두 초기화");
	for (int stat = 0; stat <= 5; stat++)
	{
		char info[16];
		char name[32];
		char display[64];
		RS_Debug_StatName(stat, name, sizeof(name));
		Format(info, sizeof(info), "nav:st%d", stat);
		Format(display, sizeof(display), "%s [%d/%d]", name, RS_Debug_StatValue(target, stat), RS_Debug_StatLimit(stat));
		menu.AddItem(info, display);
	}
	menu.AddItem("nav:char", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawSkills(int client)
{
	int target = RS_Debug_Target(client);
	Menu menu = RS_Debug_CreateMenu("스킬 레벨");
	menu.AddItem("skall:max", "모든 스킬 최대");
	menu.AddItem("skall:min", "모든 스킬 초기화");
	for (int skill = 0; skill < sizeof(g_iRSDebugSkillMax); skill++)
	{
		char info[16];
		char display[96];
		Format(info, sizeof(info), "nav:sk%d", skill);
		Format(display, sizeof(display), "%s [%d/%d]", g_sRSDebugSkillName[skill], RS_Debug_GetSkill(target, skill), g_iRSDebugSkillMax[skill]);
		menu.AddItem(info, display);
	}
	menu.AddItem("nav:char", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawCombat(int client)
{
	int target = RS_Debug_Target(client);
	char title[128];
	Format(title, sizeof(title), "전투와 스킬 | %N", target);
	Menu menu = RS_Debug_CreateMenu(title);
	menu.AddItem("tg:nocd", g_bRS_DebugNoCd[target] ? "쿨타임 자동 해제: 켬" : "쿨타임 자동 해제: 끔");
	menu.AddItem("tg:god", g_bRS_DebugGod[target] ? "무적: 켬" : "무적: 끔");
	menu.AddItem("tg:hp", g_bRS_DebugHp[target] ? "체력 자동 회복: 켬" : "체력 자동 회복: 끔");
	menu.AddItem("tg:ammo", g_bRS_DebugAmmo[target] ? "무한 탄약: 켬" : "무한 탄약: 끔");
	menu.AddItem("tg:dmg", g_bRS_DebugDmg[target] ? "피해량 표시: 켬" : "피해량 표시: 끔");
	menu.AddItem("tg:dmgchat", g_bRS_DebugDmgChat[target] ? "피해량 채팅: 켬" : "피해량 채팅: 끔");
	menu.AddItem("tg:free", g_bRS_DebugFree[target] ? "상점 무료: 켬" : "상점 무료: 끔");
	menu.AddItem("nav:main", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawSpawn(int client)
{
	char title[96];
	Format(title, sizeof(title), "소환과 환경 | 스폰정지: %s", g_bRSDebugDirectorPaused ? "켬" : "끔");
	Menu menu = RS_Debug_CreateMenu(title);
	menu.AddItem("sp:common", "일반 좀비");
	menu.AddItem("sp:smoker", "스모커");
	menu.AddItem("sp:boomer", "부머");
	menu.AddItem("sp:hunter", "헌터");
	menu.AddItem("sp:spitter", "스피터");
	menu.AddItem("sp:jockey", "조키");
	menu.AddItem("sp:charger", "차저");
	menu.AddItem("sp:witch", "위치");
	menu.AddItem("sp:tank", "탱크");
	menu.AddItem("sp:dummy", "고정 더미 소환");
	menu.AddItem("sp:freeze", "마지막 소환을 고정");
	menu.AddItem("sp:undummy", "더미 제거");
	menu.AddItem("sp:pause", g_bRSDebugDirectorPaused ? "감염자 스폰 재개" : "감염자 스폰 정지");
	menu.AddItem("sp:kill", "감염자 모두 제거");
	menu.AddItem("nav:diff", "난이도 변경");
	menu.AddItem("sp:tp", "조준 지점으로 이동");
	menu.AddItem("sp:rev", "부활");
	menu.AddItem("nav:main", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawDifficulty(int client)
{
	char current[32];
	RS_Difficulty_GetName(g_RS_Difficulty, current, sizeof(current));
	char title[96];
	Format(title, sizeof(title), "난이도 | 현재 %s x%.2f", current, g_RS_DifficultyMultiplier);
	Menu menu = RS_Debug_CreateMenu(title);
	menu.AddItem("df:0", "EASY");
	menu.AddItem("df:1", "NORMAL");
	menu.AddItem("df:2", "ADVANCED");
	menu.AddItem("df:3", "EXPERT");
	menu.AddItem("df:4", "MASTER");
	menu.AddItem("df:5", "ULTIMA");
	menu.AddItem("nav:spawn", "뒤로");
	RS_Debug_Show(client, menu);
}

void RS_Debug_DrawData(int client)
{
	int target = RS_Debug_Target(client);
	char title[128];
	Format(title, sizeof(title), "데이터 | %N | 저장안함: %s", target, g_bRS_DebugNoSave[target] ? "켬" : "끔");
	Menu menu = RS_Debug_CreateMenu(title);
	menu.AddItem("data:dump", "대상 데이터 출력");
	menu.AddItem("data:save", "지금 저장");
	menu.AddItem("data:load", "저장 후 저장 파일에서 다시 불러오기");
	menu.AddItem("data:discard", "저장 없이 저장 파일의 값으로 되돌리기");
	menu.AddItem("data:nosave", g_bRS_DebugNoSave[target] ? "저장 안 함: 켬" : "저장 안 함: 끔");
	menu.AddItem("data:balance", "밸런스 파일 다시 읽기");
	menu.AddItem("nav:main", "뒤로");
	RS_Debug_Show(client, menu);
}

public int RS_Debug_MenuHandler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_End)
	{
		delete menu;
		return 0;
	}
	if (action != MenuAction_Select)
		return 0;
	if (!RS_Debug_CanUse(param1))
	{
		RS_Debug_Deny(param1);
		return 0;
	}
	char info[32];
	if (!menu.GetItem(param2, info, sizeof(info)))
		return 0;
	RS_Debug_OnSelect(param1, info);
	return 0;
}

void RS_Debug_OnSelect(int client, const char[] info)
{
	char part[4][16];
	int count = ExplodeString(info, ":", part, 4, 16);
	if (count < 1)
		return;
	int target = RS_Debug_Target(client);

	if (StrEqual(part[0], "nav"))
	{
		RS_Debug_OpenNav(client, part[1]);
		return;
	}
	if (StrEqual(part[0], "who"))
	{
		int userid = StringToInt(part[1]);
		if (userid != 0 && GetClientOfUserId(userid) < 1)
			userid = 0;
		g_iRSDebugTarget[client] = userid;
		int chosen = RS_Debug_Target(client);
		RS_Debug_Log(client, chosen, "대상 선택", userid == 0 ? "자기 자신" : "다른 플레이어");
		RS_Debug_DrawMain(client);
		return;
	}
	if (StrEqual(part[0], "job") && count >= 3)
	{
		RS_Debug_SetJob(client, target, StringToInt(part[1]), StringToInt(part[2]));
		RS_Debug_DrawJobs(client, StringToInt(part[1]));
		return;
	}
	if (StrEqual(part[0], "set") && count >= 3)
	{
		RS_Debug_ApplySet(client, target, part[1], part[2]);
		return;
	}
	if (StrEqual(part[0], "tg"))
	{
		RS_Debug_ApplyToggle(client, target, part[1]);
		if (StrEqual(part[1], "xplock"))
			RS_Debug_DrawCharacter(client);
		else
			RS_Debug_DrawCombat(client);
		return;
	}
	if (StrEqual(part[0], "stall"))
	{
		RS_Debug_SetAllStats(client, target, StrEqual(part[1], "max"));
		RS_Debug_DrawStats(client);
		return;
	}
	if (StrEqual(part[0], "skall"))
	{
		RS_Debug_SetAllSkills(client, target, StrEqual(part[1], "max"));
		RS_Debug_DrawSkills(client);
		return;
	}
	if (StrEqual(part[0], "sp"))
	{
		RS_Debug_ApplySpawn(client, target, part[1]);
		RS_Debug_DrawSpawn(client);
		return;
	}
	if (StrEqual(part[0], "df"))
	{
		RS_Debug_ForceDifficulty(client, StringToInt(part[1]));
		RS_Debug_DrawDifficulty(client);
		return;
	}
	if (StrEqual(part[0], "data"))
	{
		RS_Debug_ApplyData(client, target, part[1]);
		RS_Debug_DrawData(client);
		return;
	}
}

void RS_Debug_OpenNav(int client, const char[] name)
{
	if (StrEqual(name, "main"))
		RS_Debug_DrawMain(client);
	else if (StrEqual(name, "who"))
		RS_Debug_DrawTarget(client);
	else if (StrEqual(name, "char"))
		RS_Debug_DrawCharacter(client);
	else if (StrEqual(name, "job1"))
		RS_Debug_DrawJobs(client, 1);
	else if (StrEqual(name, "job2"))
		RS_Debug_DrawJobs(client, 2);
	else if (StrEqual(name, "lv"))
		RS_Debug_DrawAdjust(client, "lv", "레벨", Lv[RS_Debug_Target(client)], RS_Debug_MaxLevel());
	else if (StrEqual(name, "exp"))
		RS_Debug_DrawAdjust(client, "exp", "경험치", EXP[RS_Debug_Target(client)], RS_Debug_ExpCap(RS_Debug_Target(client)));
	else if (StrEqual(name, "coin"))
		RS_Debug_DrawAdjust(client, "coin", "코인", coins[RS_Debug_Target(client)], RPG_MAP_COIN_LIMIT);
	else if (StrEqual(name, "rein"))
		RS_Debug_DrawAdjust(client, "rein", "환생", reincarnation[RS_Debug_Target(client)], RS_Debug_MaxReincarnation());
	else if (StrEqual(name, "rcoin"))
		RS_Debug_DrawAdjust(client, "rcoin", "환생 코인", reincarnationCoins[RS_Debug_Target(client)], 10);
	else if (StrEqual(name, "stats"))
		RS_Debug_DrawStats(client);
	else if (StrEqual(name, "skills"))
		RS_Debug_DrawSkills(client);
	else if (StrEqual(name, "combat"))
		RS_Debug_DrawCombat(client);
	else if (StrEqual(name, "spawn"))
		RS_Debug_DrawSpawn(client);
	else if (StrEqual(name, "diff"))
		RS_Debug_DrawDifficulty(client);
	else if (StrEqual(name, "data"))
		RS_Debug_DrawData(client);
	else if (strncmp(name, "st", 2) == 0 && strlen(name) == 3)
	{
		int stat = StringToInt(name[2]);
		int target = RS_Debug_Target(client);
		char key[8];
		char label[32];
		Format(key, sizeof(key), "st%d", stat);
		RS_Debug_StatName(stat, label, sizeof(label));
		RS_Debug_DrawAdjust(client, key, label, RS_Debug_StatValue(target, stat), RS_Debug_StatLimit(stat));
	}
	else if (strncmp(name, "sk", 2) == 0)
	{
		int skill = StringToInt(name[2]);
		if (skill < 0 || skill >= sizeof(g_iRSDebugSkillMax))
			return;
		int target = RS_Debug_Target(client);
		char key[8];
		Format(key, sizeof(key), "sk%d", skill);
		RS_Debug_DrawAdjust(client, key, g_sRSDebugSkillName[skill], RS_Debug_GetSkill(target, skill), g_iRSDebugSkillMax[skill]);
	}
}

void RS_Debug_ApplySet(int client, int target, const char[] key, const char[] mode)
{
	if (StrEqual(key, "lv"))
	{
		RS_Debug_AdjustLevel(client, target, mode);
		RS_Debug_DrawAdjust(client, key, "레벨", Lv[target], RS_Debug_MaxLevel());
	}
	else if (StrEqual(key, "exp"))
	{
		RS_Debug_AdjustExp(client, target, mode);
		RS_Debug_DrawAdjust(client, key, "경험치", EXP[target], RS_Debug_ExpCap(target));
	}
	else if (StrEqual(key, "coin"))
	{
		RS_Debug_AdjustCoins(client, target, mode);
		RS_Debug_DrawAdjust(client, key, "코인", coins[target], RPG_MAP_COIN_LIMIT);
	}
	else if (StrEqual(key, "rein"))
	{
		RS_Debug_AdjustReincarnation(client, target, mode);
		RS_Debug_DrawAdjust(client, key, "환생", reincarnation[target], RS_Debug_MaxReincarnation());
	}
	else if (StrEqual(key, "rcoin"))
	{
		RS_Debug_AdjustReincarnationCoins(client, target, mode);
		RS_Debug_DrawAdjust(client, key, "환생 코인", reincarnationCoins[target], 10);
	}
	else if (strncmp(key, "st", 2) == 0)
	{
		int stat = StringToInt(key[2]);
		RS_Debug_AdjustStat(client, target, stat, mode);
		char label[32];
		RS_Debug_StatName(stat, label, sizeof(label));
		RS_Debug_DrawAdjust(client, key, label, RS_Debug_StatValue(target, stat), RS_Debug_StatLimit(stat));
	}
	else if (strncmp(key, "sk", 2) == 0)
	{
		int skill = StringToInt(key[2]);
		RS_Debug_AdjustSkill(client, target, skill, mode);
		if (skill >= 0 && skill < sizeof(g_iRSDebugSkillMax))
			RS_Debug_DrawAdjust(client, key, g_sRSDebugSkillName[skill], RS_Debug_GetSkill(target, skill), g_iRSDebugSkillMax[skill]);
	}
}

void RS_Debug_ApplyToggle(int client, int target, const char[] name)
{
	if (!IsClientInGame(target))
		return;
	if (StrEqual(name, "xplock"))
	{
		if (!RS_Debug_RequireLoaded(client, target))
			return;
		g_bRS_DebugXpLock[target] = !g_bRS_DebugXpLock[target];
		RS_Debug_Log(client, target, "경험치 잠금", g_bRS_DebugXpLock[target] ? "켬" : "끔");
		PrintToChat(client, "\x04[RS]\x03 %N | 경험치 레벨 잠금: \x04%s", target, g_bRS_DebugXpLock[target] ? "켬" : "끔");
		if (!g_bRS_DebugXpLock[target])
			RS_TryLevelUp(target);
	}
	else if (StrEqual(name, "nocd"))
		RS_Debug_Toggle(client, target, "쿨타임 자동 해제", g_bRS_DebugNoCd[target]);
	else if (StrEqual(name, "god"))
		RS_Debug_Toggle(client, target, "무적", g_bRS_DebugGod[target]);
	else if (StrEqual(name, "hp"))
		RS_Debug_Toggle(client, target, "체력 자동 회복", g_bRS_DebugHp[target]);
	else if (StrEqual(name, "ammo"))
		RS_Debug_Toggle(client, target, "무한 탄약", g_bRS_DebugAmmo[target]);
	else if (StrEqual(name, "dmg"))
		RS_Debug_Toggle(client, target, "피해량 표시", g_bRS_DebugDmg[target]);
	else if (StrEqual(name, "dmgchat"))
		RS_Debug_Toggle(client, target, "피해량 채팅", g_bRS_DebugDmgChat[target]);
	else if (StrEqual(name, "free"))
	{
		if (!RS_Debug_RequireLoaded(client, target))
			return;
		RS_Debug_Toggle(client, target, "상점 무료", g_bRS_DebugFree[target]);
	}
}

void RS_Debug_ApplySpawn(int client, int target, const char[] name)
{
	if (StrEqual(name, "pause"))
		RS_Debug_SetDirector(client, !g_bRSDebugDirectorPaused);
	else if (StrEqual(name, "kill"))
		RS_Debug_KillInfected(client);
	else if (StrEqual(name, "freeze"))
		RS_Debug_FreezeLast(client);
	else if (StrEqual(name, "undummy"))
	{
		RS_Debug_RemoveDummy(true);
		RS_Debug_Log(client, client, "더미 제거", "제거");
		RS_Debug_Tell(client, 0, "고정 더미를 제거했습니다.");
		RS_Debug_EnsureTimer();
	}
	else if (StrEqual(name, "tp"))
		RS_Debug_TeleportTarget(client, target);
	else if (StrEqual(name, "rev"))
		RS_Debug_ReviveTarget(client, target);
	else if (StrEqual(name, "tank"))
		RS_Debug_DoSpawn(client, "tank");
	else
		RS_Debug_DoSpawn(client, name);
}

void RS_Debug_ApplyData(int client, int target, const char[] name)
{
	if (StrEqual(name, "dump"))
		RS_Debug_Dump(client, target);
	else if (StrEqual(name, "save"))
		RS_Debug_ForceSave(client, target);
	else if (StrEqual(name, "load"))
		RS_Debug_Reload(client, target);
	else if (StrEqual(name, "discard"))
		RS_Debug_ReloadDiscard(client, target);
	else if (StrEqual(name, "nosave"))
		RS_Debug_ToggleNoSave(client, target);
	else if (StrEqual(name, "balance"))
	{
		RS_Balance_Reload(client);
		RS_Debug_Log(client, client, "밸런스 리로드", "balance.cfg");
	}
}
