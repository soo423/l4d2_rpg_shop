#if defined _RPG_REBIRTH_SKILLS_INCLUDED
    #endinput
#endif
#define _RPG_REBIRTH_SKILLS_INCLUDED

#include <clientprefs>

// ============================================================
// 환생 공통 특전
//
// 주의:
// - 환생 코인은 현재 RPGSHOP의 기존 reincarnationcoins[client]를 사용한다.
// - 스킬 레벨은 ClientPrefs 쿠키에 저장한다.
// - 두 스킬 모두 상시 타이머/OnGameFrame 처리를 사용하지 않는다.
// ============================================================

#define RS_REBIRTH_FIRSTAID_MAX_LEVEL RS_Balance_SkillInt(RS_SK_REBIRTH_FIRST_AID_MAX_LEVEL)
#define RS_REBIRTH_FIRSTAID_MIN_REBIRTH RS_Balance_SkillInt(RS_SK_REBIRTH_FIRST_AID_MIN_REBIRTH)

#define RS_REBIRTH_MAX_SELECTED_PERKS RS_Balance_SkillInt(RS_SK_REBIRTH_PERKS_MAX_SELECTED)
#define RS_REBIRTH_EMERGENCY_MAX_USES RS_Balance_SkillInt(RS_SK_REBIRTH_EMERGENCY_MAX_USES)
#define RS_REBIRTH_AMMO_M60_CLIP RS_Balance_SkillInt(RS_SK_REBIRTH_TWILIGHT_AMMO_M60_CLIP)

#define RS_REBIRTH_PERK_EMERGENCY          (1 << 0)
#define RS_REBIRTH_PERK_TIME_ACCELERATION  (1 << 1)
#define RS_REBIRTH_PERK_VICTORY            (1 << 2)
#define RS_REBIRTH_PERK_TWILIGHT_AMMO      (1 << 3)
#define RS_REBIRTH_PERK_COMBAT_ANALYSIS    (1 << 4)
#define RS_REBIRTH_PERK_LOOT               (1 << 5)

#define RS_REBIRTH_VICTORY_MIN_REBIRTH RS_Balance_SkillInt(RS_SK_REBIRTH_VICTORY_MIN_REBIRTH)
#define RS_REBIRTH_VICTORY_MAX_LEVEL       1
#define RS_REBIRTH_VICTORY_BONUS_COINS RS_Balance_SkillInt(RS_SK_REBIRTH_VICTORY_BONUS_COINS)
#define RS_REBIRTH_EMERGENCY_MIN_REBIRTH RS_Balance_SkillInt(RS_SK_REBIRTH_EMERGENCY_MIN_REBIRTH)
#define RS_REBIRTH_TIME_MIN_REBIRTH RS_Balance_SkillInt(RS_SK_REBIRTH_TIME_ACCEL_MIN_REBIRTH)
#define RS_REBIRTH_AMMO_MIN_REBIRTH RS_Balance_SkillInt(RS_SK_REBIRTH_TWILIGHT_AMMO_MIN_REBIRTH)
#define RS_REBIRTH_COMBAT_MIN_REBIRTH RS_Balance_SkillInt(RS_SK_REBIRTH_COMBAT_MIN_REBIRTH)
#define RS_REBIRTH_LOOT_MIN_REBIRTH RS_Balance_SkillInt(RS_SK_REBIRTH_LOOT_MIN_REBIRTH)

new Handle:RS_Rebirth_FirstAidCookie = INVALID_HANDLE;
new Handle:RS_Rebirth_LegacyVictoryCookie = INVALID_HANDLE;
new Handle:RS_Rebirth_PerksCookie = INVALID_HANDLE;
new RS_Rebirth_Perks[MAXPLAYERS + 1];
new RS_Rebirth_EmergencyUses[MAXPLAYERS + 1];
new bool:RS_Rebirth_EmergencyPending[MAXPLAYERS + 1];
new Handle:RS_Rebirth_EmergencyTimer[MAXPLAYERS + 1] = {INVALID_HANDLE, ...};
new bool:RS_Rebirth_AmmoGrantPending[MAXPLAYERS + 1];

// ------------------------------------------------------------
// 초기화
// ------------------------------------------------------------
stock void RS_RebirthSkills_Init()
{
    RS_Rebirth_FirstAidCookie = RegClientCookie(
        "rs_rebirth_firstaid_level",
        "환생 공통 스킬 - 고효능 구급약 레벨",
        CookieAccess_Private
    );

    RS_Rebirth_PerksCookie = RegClientCookie(
        "rs_rebirth_perks",
        "환생 공통 특전 선택",
        CookieAccess_Private
    );
    RS_Rebirth_LegacyVictoryCookie = RegClientCookie(
        "rs_rebirth_victory_level",
        "Legacy rebirth victory level",
        CookieAccess_Private
    );

    RegConsoleCmd("rebirthskill", RS_RebirthSkill_Command);
    RegConsoleCmd("rskill", RS_RebirthSkill_Command);

    HookEvent("pills_used", RS_Rebirth_PillsUsed, EventHookMode_Post);
    HookEvent("adrenaline_used", RS_Rebirth_AdrenalineUsed, EventHookMode_Post);
    HookEvent("player_incapacitated_start", RS_Rebirth_PlayerIncapacitated, EventHookMode_Post);
    HookEvent("player_incapacitated", RS_Rebirth_PlayerIncapacitated, EventHookMode_Post);
    HookEvent("revive_success", RS_Rebirth_ReviveSuccess, EventHookMode_Post);
    HookEvent("item_pickup", RS_Rebirth_ItemPickup, EventHookMode_Post);
    HookEvent("player_use", RS_Rebirth_PlayerUse, EventHookMode_Post);
    HookEvent("player_death", RS_Rebirth_PlayerDeath, EventHookMode_Post);
}

stock void RS_RebirthSkills_OnMapStart()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (RS_Rebirth_EmergencyTimer[client] != INVALID_HANDLE)
        {
            KillTimer(RS_Rebirth_EmergencyTimer[client]);
            RS_Rebirth_EmergencyTimer[client] = INVALID_HANDLE;
        }
        RS_Rebirth_EmergencyUses[client] = 0;
        RS_Rebirth_EmergencyPending[client] = false;
        RS_Rebirth_AmmoGrantPending[client] = false;
    }
}

// ------------------------------------------------------------
// 플레이어 초기화
// ------------------------------------------------------------
stock void RS_RebirthSkills_ClientConnected(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    RS_Rebirth_Perks[client] = 0;
    RS_Rebirth_EmergencyUses[client] = 0;
    RS_Rebirth_EmergencyPending[client] = false;
    RS_Rebirth_EmergencyTimer[client] = INVALID_HANDLE;
    RS_Rebirth_AmmoGrantPending[client] = false;
}

stock void RS_RebirthSkills_OnClientDisconnect(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    RS_Rebirth_SaveClient(client);

    RS_Rebirth_Perks[client] = 0;
    RS_Rebirth_EmergencyUses[client] = 0;
    RS_Rebirth_EmergencyPending[client] = false;
    if (RS_Rebirth_EmergencyTimer[client] != INVALID_HANDLE)
    {
        KillTimer(RS_Rebirth_EmergencyTimer[client]);
        RS_Rebirth_EmergencyTimer[client] = INVALID_HANDLE;
    }
    RS_Rebirth_AmmoGrantPending[client] = false;
}

// ClientPrefs 캐시 완료 시 레벨 복구
public void OnClientCookiesCached(int client)
{
    if (client < 1 || client > MaxClients || IsFakeClient(client))
        return;

    RS_Rebirth_LoadClient(client);
}

stock void RS_Rebirth_LoadClient(int client)
{
    if (client < 1 || client > MaxClients || IsFakeClient(client))
        return;

    // The data file is the authoritative store.  Cookie loading is retained only as
    // a legacy fallback until the player's data has been loaded.
    if (g_bRPGDataLoaded[client])
        return;

    if (!AreClientCookiesCached(client))
        return;

    decl String:value[16];

    RS_Rebirth_Perks[client] = 0;

    if (RS_Rebirth_PerksCookie != INVALID_HANDLE)
    {
        GetClientCookie(client, RS_Rebirth_PerksCookie, value, sizeof(value));
        if (value[0] != '\0')
            RS_Rebirth_Perks[client] = StringToInt(value);
    }

    if (RS_Rebirth_Perks[client] == 0)
    {
        GetClientCookie(client, RS_Rebirth_LegacyVictoryCookie, value, sizeof(value));
        if (value[0] != '\0' && StringToInt(value) > 0)
            RS_Rebirth_Perks[client] |= RS_REBIRTH_PERK_VICTORY;
    }
    RS_Rebirth_ClampLevels(client);
}

stock void RS_Rebirth_SaveClient(int client)
{
    if (client < 1 || client > MaxClients || IsFakeClient(client))
        return;

    if (!AreClientCookiesCached(client))
        return;

    RS_Rebirth_ClampLevels(client);

    decl String:value[16];

    if (RS_Rebirth_FirstAidCookie != INVALID_HANDLE)
    {
        IntToString(RS_Rebirth_GetFirstAidLevel(client), value, sizeof(value));
        SetClientCookie(client, RS_Rebirth_FirstAidCookie, value);
    }

    if (RS_Rebirth_PerksCookie != INVALID_HANDLE)
    {
        IntToString(RS_Rebirth_Perks[client], value, sizeof(value));
        SetClientCookie(client, RS_Rebirth_PerksCookie, value);
    }

    // Persist a purchase immediately instead of waiting for the autosave.
    if (g_bRPGDataReady && g_bRPGDataLoaded[client])
    {
        RS_Data_SavePlayer(client, false);
    }
}

stock void RS_Rebirth_ClampLevels(int client)
{
    RS_Rebirth_Perks[client] &= (
        RS_REBIRTH_PERK_EMERGENCY |
        RS_REBIRTH_PERK_TIME_ACCELERATION |
        RS_REBIRTH_PERK_VICTORY |
        RS_REBIRTH_PERK_TWILIGHT_AMMO |
        RS_REBIRTH_PERK_COMBAT_ANALYSIS |
        RS_REBIRTH_PERK_LOOT
    );
}

// Used by the data loader so this module retains ownership of its state.
stock void RS_Rebirth_SetLevels(int client, int firstAidLevel, int victoryLevel, int perks)
{
    if (client < 1 || client > MaxClients)
        return;

    RS_Rebirth_Perks[client] = perks;
    if (RS_Rebirth_Perks[client] == 0 && victoryLevel > 0)
        RS_Rebirth_Perks[client] |= RS_REBIRTH_PERK_VICTORY;
    RS_Rebirth_ClampLevels(client);
}

// ------------------------------------------------------------
// 레벨/효과 조회
// ------------------------------------------------------------
stock int RS_Rebirth_GetFirstAidLevel(int client)
{
    if (client < 1 || client > MaxClients)
        return 0;

    int level = reincarnation[client];
    if (level < 0)
        return 0;
    return level > RS_REBIRTH_FIRSTAID_MAX_LEVEL
        ? RS_REBIRTH_FIRSTAID_MAX_LEVEL
        : level;
}

stock int RS_Rebirth_GetVictoryLevel(int client)
{
    return RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_VICTORY) ? 1 : 0;
}

stock int RS_Rebirth_GetFirstAidPercent(int client)
{
    return RS_Rebirth_GetFirstAidLevel(client);
}

stock int RS_Rebirth_GetFirstAidBonus(int client)
{
    int healPercent = RS_Rebirth_GetFirstAidPercent(client);
    if (healPercent <= 0)
        return 0;

    return RoundToNearest(
        float(RPG_CalculateMaxHealth(client)) * float(healPercent) / 100.0
    );
}

stock int RS_Rebirth_GetVictoryHeal(int client)
{
    if (!RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_VICTORY)
        || client < 1 || client > MaxClients)
    {
        return 0;
    }

    return RoundToNearest(float(RPG_CalculateMaxHealth(client)) * RS_Balance_Skill(RS_SK_REBIRTH_VICTORY_HEAL_RATIO));
}

// Called for each survivor who dealt at least 1% of the tank's tracked damage.
// player_death only knows the last hit, and that hook runs after the
// contribution table has already been cleared.
stock void RS_Rebirth_RewardTankVictory(int client)
{
    if (!rpgson || client < 1 || client > MaxClients || !IsClientInGame(client)
        || IsFakeClient(client) || GetClientTeam(client) != TEAM_SURVIVOR
        || reincarnation[client] < RS_REBIRTH_VICTORY_MIN_REBIRTH
        || !RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_VICTORY))
    {
        return;
    }

    int healAmount = RS_Rebirth_GetVictoryHeal(client);
    RS_Rebirth_AddRealHealth(client, healAmount);
    if (g_bRPGDataReady && !g_bRPGDataLoaded[client])
        g_iTankPendingCoins[client] += RS_REBIRTH_VICTORY_BONUS_COINS;
    else
    {
        coins[client] += RS_REBIRTH_VICTORY_BONUS_COINS;
        RS_Data_MarkDirty(client);
    }
    PrintToChat(
        client,
        "\x04[RS] \x03승전보: 최대 체력의 %.0f%% (HP +%d), 코인 +%d를 획득하였습니다.",
        RS_Balance_Skill(RS_SK_REBIRTH_VICTORY_HEAL_RATIO) * 100.0,
        healAmount,
        RS_REBIRTH_VICTORY_BONUS_COINS
    );
}

stock int RS_Rebirth_GetPerkFlags(int client)
{
    if (client < 1 || client > MaxClients)
        return 0;
    return RS_Rebirth_Perks[client];
}

stock bool RS_Rebirth_HasPerk(int client, int perk)
{
    return client >= 1 && client <= MaxClients
        && (RS_Rebirth_Perks[client] & perk) != 0;
}

stock int RS_Rebirth_GetSelectedPerkCount(int client)
{
    int count = 0;
    int perks = RS_Rebirth_GetPerkFlags(client);
    int bits[] = {
        RS_REBIRTH_PERK_EMERGENCY,
        RS_REBIRTH_PERK_TIME_ACCELERATION,
        RS_REBIRTH_PERK_VICTORY,
        RS_REBIRTH_PERK_TWILIGHT_AMMO,
        RS_REBIRTH_PERK_COMBAT_ANALYSIS,
        RS_REBIRTH_PERK_LOOT
    };

    for (int i = 0; i < sizeof(bits); i++)
    {
        if ((perks & bits[i]) != 0)
            count++;
    }
    return count;
}

stock int RS_Rebirth_GetEarnedCoinLimit(int client)
{
    if (client < 1 || client > MaxClients || reincarnation[client] <= 0)
        return 0;

    int earned = reincarnation[client] / 10;
    return earned > 10 ? 10 : earned;
}

stock int RS_Rebirth_GetSkillPointBonus(int rebirthCount)
{
    int bonusSteps = rebirthCount / 20;
    if (bonusSteps > 5)
        bonusSteps = 5;
    return bonusSteps * 10;
}

stock void RS_Rebirth_ResetPerksAndRefundCoins(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    RS_Rebirth_Perks[client] = 0;
    RS_Rebirth_EmergencyUses[client] = 0;
    RS_Rebirth_EmergencyPending[client] = false;
    if (RS_Rebirth_EmergencyTimer[client] != INVALID_HANDLE)
    {
        KillTimer(RS_Rebirth_EmergencyTimer[client]);
        RS_Rebirth_EmergencyTimer[client] = INVALID_HANDLE;
    }
    reincarnationCoins[client] = RS_Rebirth_GetEarnedCoinLimit(client);
    RS_Rebirth_SaveClient(client);
}

stock float RS_Rebirth_ModifyCooldown(int client, float cooldown)
{
    if (RS_Debug_NoCooldown(client))
        return 0.0;

    if (cooldown > 0.0 && RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_TIME_ACCELERATION))
        return cooldown * RS_Balance_Skill(RS_SK_REBIRTH_TIME_ACCEL_COOLDOWN_MULTIPLIER);
    return cooldown;
}

// ------------------------------------------------------------
// 실제 HP 회복
//
// m_iHealth에 직접 적용하므로 temporary health가 아니다.
// RPGSHOP의 Health 스탯으로 결정된 m_iMaxHealth를 넘지 않도록 한다.
// ------------------------------------------------------------
stock void RS_Rebirth_AddRealHealth(int client, int amount, bool allowBot = false)
{
    if (client < 1 || client > MaxClients)
        return;

    if (amount <= 0 || !IsClientInGame(client) || (!allowBot && IsFakeClient(client)))
        return;

    if (GetClientTeam(client) != TEAM_SURVIVOR || !IsPlayerAlive(client))
        return;

    if (IsPlayerIncap(client))
        return;

    if (!RPG_EnsureHealthOffsets(client))
        return;

    int currentHealth = GetEntData(client, g_iRPGHealthOffset, 4);
    int maxHealth = GetEntData(client, g_iRPGMaxHealthOffset, 4);

    if (maxHealth < 100)
        maxHealth = 100;

    int newHealth = currentHealth + amount;

    if (newHealth > maxHealth)
        newHealth = maxHealth;

    if (newHealth > currentHealth)
    {
        SetEntData(client, g_iRPGHealthOffset, newHealth, 4, true);
    }
}

// ------------------------------------------------------------
// 고효능 구급약
// ------------------------------------------------------------
public void RS_Rebirth_PillsUsed(Handle:event, const String:event_name[], bool:dontBroadcast)
{
    if (!rpgson)
        return;

    int client = GetClientOfUserId(GetEventInt(event, "userid"));
    if (client < 1 || client > MaxClients
        || RS_Rebirth_GetFirstAidPercent(client) <= 0
        || reincarnation[client] < RS_REBIRTH_FIRSTAID_MIN_REBIRTH)
    {
        return;
    }

    int bonus = RS_Rebirth_GetFirstAidBonus(client);
    RS_Rebirth_AddRealHealth(client, bonus);
    PrintToChat(
        client,
        "\x04[RS] \x03고효능 구급약: 최대 체력의 %d%% (HP +%d)가 추가로 회복되었습니다.",
        RS_Rebirth_GetFirstAidPercent(client),
        bonus
    );
}

public void RS_Rebirth_AdrenalineUsed(Handle:event, const String:event_name[], bool:dontBroadcast)
{
    if (!rpgson)
        return;

    int client = GetClientOfUserId(GetEventInt(event, "userid"));
    if (client < 1 || client > MaxClients
        || RS_Rebirth_GetFirstAidPercent(client) <= 0
        || reincarnation[client] < RS_REBIRTH_FIRSTAID_MIN_REBIRTH)
    {
        return;
    }

    int bonus = RS_Rebirth_GetFirstAidBonus(client);
    RS_Rebirth_AddRealHealth(client, bonus);
    PrintToChat(
        client,
        "\x04[RS] \x03고효능 구급약: 최대 체력의 %d%% (HP +%d)가 추가로 회복되었습니다.",
        RS_Rebirth_GetFirstAidPercent(client),
        bonus
    );
}

// ------------------------------------------------------------
// 환생 특전 전투 효과
// ------------------------------------------------------------
public void RS_Rebirth_PlayerDeath(Handle:event, const String:event_name[], bool:dontBroadcast)
{
    int victim = GetClientOfUserId(GetEventInt(event, "userid"));
    if (victim > 0 && victim <= MaxClients && IsClientInGame(victim)
        && GetClientTeam(victim) == TEAM_SURVIVOR)
    {
        bool anySurvivorAlive = false;
        for (int client = 1; client <= MaxClients; client++)
        {
            if (IsClientInGame(client) && GetClientTeam(client) == TEAM_SURVIVOR
                && IsPlayerAlive(client))
            {
                anySurvivorAlive = true;
                break;
            }
        }

        if (!anySurvivorAlive)
        {
            for (int client = 1; client <= MaxClients; client++)
                RS_Rebirth_EmergencyUses[client] = 0;
        }
    }

    if (!rpgson)
        return;

    int attacker = GetClientOfUserId(GetEventInt(event, "attacker"));
    if (victim < 1 || victim > MaxClients || attacker < 1 || attacker > MaxClients
        || !IsClientInGame(attacker) || IsFakeClient(attacker)
        || GetClientTeam(attacker) != TEAM_SURVIVOR
        || !IsClientInGame(victim) || GetClientTeam(victim) != TEAM_INFECTED)
    {
        return;
    }

    if (RS_Rebirth_HasPerk(attacker, RS_REBIRTH_PERK_LOOT)
        && reincarnation[attacker] >= RS_REBIRTH_LOOT_MIN_REBIRTH
        && GetRandomInt(1, 100) <= 20)
    {
        RS_Rebirth_GrantLoot(attacker);
    }
}

public void RS_Rebirth_PlayerIncapacitated(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || IsFakeClient(client)
        || GetClientTeam(client) != TEAM_SURVIVOR
        || !RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_EMERGENCY)
        || reincarnation[client] < RS_REBIRTH_EMERGENCY_MIN_REBIRTH
        || RS_Rebirth_EmergencyUses[client] >= RS_REBIRTH_EMERGENCY_MAX_USES
        || RS_Rebirth_EmergencyPending[client])
    {
        return;
    }

    RS_Rebirth_EmergencyPending[client] = true;
    RS_Rebirth_EmergencyTimer[client] = CreateTimer(
        0.1,
        RS_Rebirth_TryEmergencyRevive,
        GetClientUserId(client),
        TIMER_FLAG_NO_MAPCHANGE
    );
    if (RS_Rebirth_EmergencyTimer[client] == INVALID_HANDLE)
    {
        RS_Rebirth_EmergencyPending[client] = false;
        LogError("[RS Rebirth] Failed to schedule emergency revive for client %d.", client);
    }
}

public Action RS_Rebirth_TryEmergencyRevive(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients)
        return Plugin_Stop;

    RS_Rebirth_EmergencyTimer[client] = INVALID_HANDLE;
    if (!IsClientInGame(client) || IsFakeClient(client) || !IsPlayerAlive(client)
        || GetClientTeam(client) != TEAM_SURVIVOR
        || !RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_EMERGENCY)
        || reincarnation[client] < RS_REBIRTH_EMERGENCY_MIN_REBIRTH
        || RS_Rebirth_EmergencyUses[client] >= RS_REBIRTH_EMERGENCY_MAX_USES
        || !HasEntProp(client, Prop_Send, "m_isIncapacitated")
        || GetEntProp(client, Prop_Send, "m_isIncapacitated") == 0)
    {
        RS_Rebirth_EmergencyPending[client] = false;
        return Plugin_Stop;
    }

    if (HasEntProp(client, Prop_Send, "m_isHangingFromLedge")
        && GetEntProp(client, Prop_Send, "m_isHangingFromLedge") != 0)
    {
        RS_Rebirth_EmergencyPending[client] = false;
        return Plugin_Stop;
    }

    if (GetFeatureStatus(FeatureType_Native, "L4D_ReviveSurvivor") != FeatureStatus_Available)
    {
        RS_Rebirth_EmergencyPending[client] = false;
        LogError("[RS Rebirth] L4D_ReviveSurvivor is unavailable; emergency revive skipped for client %d.", client);
        return Plugin_Stop;
    }

    L4D_ReviveSurvivor(client);
    RequestFrame(RS_Rebirth_CompleteEmergencyRevive, userid);
    return Plugin_Stop;
}

public void RS_Rebirth_CompleteEmergencyRevive(any userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || !RS_Rebirth_EmergencyPending[client])
        return;

    if (!IsPlayerAlive(client) || IsPlayerIncap(client))
    {
        LogError(
            "[RS Rebirth] L4D_ReviveSurvivor did not revive client %d (alive=%d, incapacitated=%d).",
            client,
            IsPlayerAlive(client),
            IsPlayerIncap(client)
        );
        RS_Rebirth_EmergencyPending[client] = false;
        return;
    }

    RS_Rebirth_EmergencyUses[client]++;
    RS_Rebirth_EmergencyPending[client] = false;
    int health = RoundToNearest(float(RPG_CalculateMaxHealth(client)) * 0.30);
    FakeClientCommand(client, "give health");
    SetEntProp(client, Prop_Data, "m_iHealth", health);
    PrintToChat(
        client,
        "\x04[RS] \x03응급 구조가 발동되어 최대 체력의 30%%로 회복하였습니다. (%d/%d회)",
        RS_Rebirth_EmergencyUses[client],
        RS_REBIRTH_EMERGENCY_MAX_USES
    );
}

public void RS_Rebirth_ReviveSuccess(Event event, const char[] name, bool dontBroadcast)
{
    int reviver = GetClientOfUserId(event.GetInt("userid"));
    int target = GetClientOfUserId(event.GetInt("subject"));
    if (target > 0 && target <= MaxClients
        && RS_Rebirth_EmergencyPending[target]
        && RS_Rebirth_EmergencyTimer[target] != INVALID_HANDLE)
    {
        KillTimer(RS_Rebirth_EmergencyTimer[target]);
        RS_Rebirth_EmergencyTimer[target] = INVALID_HANDLE;
        RS_Rebirth_EmergencyPending[target] = false;
    }

    if (!rpgson)
        return;

    if (reviver < 1 || reviver > MaxClients || target < 1 || target > MaxClients
        || reviver == target || !IsClientInGame(reviver) || !IsClientInGame(target)
        || IsFakeClient(reviver) || GetClientTeam(reviver) != TEAM_SURVIVOR
        || GetClientTeam(target) != TEAM_SURVIVOR
        || reincarnation[reviver] < RS_REBIRTH_EMERGENCY_MIN_REBIRTH
        || !RS_Rebirth_HasPerk(reviver, RS_REBIRTH_PERK_EMERGENCY))
    {
        return;
    }

    // revive_success runs while the target can still be incapacitated, or while
    // m_iHealth is still the downed value. Adding HP here is dropped when the
    // game then writes survivor_revive_health. Apply on the next frames.
    RS_Rebirth_ScheduleAllyReviveHeal(target, false);
}

stock void RS_Rebirth_ScheduleAllyReviveHeal(int client, bool retry)
{
    if (client < 1 || client > MaxClients)
        return;

    DataPack pack = new DataPack();
    pack.WriteCell(GetClientUserId(client));
    pack.WriteCell(retry ? 1 : 0);
    if (CreateTimer(
        retry ? 0.2 : 0.1,
        RS_Rebirth_ApplyAllyReviveHeal,
        pack,
        TIMER_FLAG_NO_MAPCHANGE
    ) == INVALID_HANDLE)
    {
        delete pack;
    }
}

public Action RS_Rebirth_ApplyAllyReviveHeal(Handle timer, DataPack pack)
{
    pack.Reset();
    int userid = pack.ReadCell();
    bool retried = pack.ReadCell() != 0;
    delete pack;

    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVOR)
    {
        return Plugin_Stop;
    }

    int currentHealth = GetClientHealth(client);
    bool stillDowned = IsPlayerIncap(client) || currentHealth >= 200;

    // Downed health stays in m_iHealth until the revive write lands.
    // Incap health on this server starts at 300, so a standing revive is below that.
    if (stillDowned)
    {
        if (!retried)
        {
            RS_Rebirth_ScheduleAllyReviveHeal(client, true);
            return Plugin_Stop;
        }
        if (IsPlayerIncap(client))
            return Plugin_Stop;

        ConVar reviveHealthCvar = FindConVar("survivor_revive_health");
        int reviveHealth = reviveHealthCvar != null ? reviveHealthCvar.IntValue : 30;
        if (reviveHealth < 1)
            reviveHealth = 30;
        if (RPG_EnsureHealthOffsets(client))
            SetEntData(client, g_iRPGHealthOffset, reviveHealth, 4, true);
    }

    if (!IsFakeClient(client))
        RPG_ApplyHealthStat(client, false);

    int maxHealth = RPG_CalculateMaxHealth(client);
    if (RPG_EnsureHealthOffsets(client))
    {
        int currentMax = GetEntData(client, g_iRPGMaxHealthOffset, 4);
        if (currentMax < maxHealth)
            SetEntData(client, g_iRPGMaxHealthOffset, maxHealth, 4, true);
    }

    int bonus = RoundToNearest(float(maxHealth) * 0.03);
    if (bonus < 1)
        bonus = 1;
    RS_Rebirth_AddRealHealth(client, bonus, true);
    PrintToChat(client, "\x04[RS] \x03응급 구조로 최대 체력의 3%% (HP +%d)가 추가로 회복되었습니다.", bonus);
    return Plugin_Stop;
}

public void RS_Rebirth_ItemPickup(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || reincarnation[client] < RS_REBIRTH_AMMO_MIN_REBIRTH
        || !RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_TWILIGHT_AMMO))
    {
        return;
    }

    char item[64];
    event.GetString("item", item, sizeof(item));
    if (StrEqual(item, "rifle_m60", false))
        CreateTimer(0.1, RS_Rebirth_SetM60Clip, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
}

public void RS_Rebirth_PlayerUse(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || !IsPlayerAlive(client) || IsFakeClient(client)
        || GetClientTeam(client) != TEAM_SURVIVOR
        || reincarnation[client] < RS_REBIRTH_AMMO_MIN_REBIRTH
        || !RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_TWILIGHT_AMMO)
        || RS_Rebirth_AmmoGrantPending[client])
    {
        return;
    }

    int target = event.GetInt("targetid");
    if (target <= MaxClients || !IsValidEntity(target))
        return;

    char targetClass[64];
    GetEntityClassname(target, targetClass, sizeof(targetClass));
    if (!StrEqual(targetClass, "weapon_ammo_spawn", false))
        return;

    RS_Rebirth_AmmoGrantPending[client] = true;
    if (CreateTimer(0.1, RS_Rebirth_GrantAmmoBonus, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE) == INVALID_HANDLE)
        RS_Rebirth_AmmoGrantPending[client] = false;
}

public Action RS_Rebirth_SetM60Clip(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || !IsPlayerAlive(client) || !RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_TWILIGHT_AMMO))
    {
        return Plugin_Stop;
    }

    int weapon = GetPlayerWeaponSlot(client, 0);
    if (weapon > MaxClients && IsValidEntity(weapon))
    {
        char classname[64];
        GetEntityClassname(weapon, classname, sizeof(classname));
        if (StrEqual(classname, "weapon_rifle_m60", false))
        {
            SetEntProp(weapon, Prop_Send, "m_iClip1", RS_REBIRTH_AMMO_M60_CLIP);
            PrintToChat(client, "\x04[RS] \x03황혼의 탄약: M60 탄약을 %d발로 지급받습니다.", RS_REBIRTH_AMMO_M60_CLIP);
        }
    }
    return Plugin_Stop;
}

stock bool RS_Rebirth_GetAmmoPool(int client, int &ammoOffset, int &baseMax)
{
    int weapon = GetPlayerWeaponSlot(client, 0);
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;

    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));

    char ammoCvar[64];
    if (StrEqual(classname, "weapon_rifle", false)
        || StrEqual(classname, "weapon_rifle_ak47", false)
        || StrEqual(classname, "weapon_rifle_desert", false)
        || StrEqual(classname, "weapon_rifle_sg552", false))
    {
        ammoOffset = 12;
        strcopy(ammoCvar, sizeof(ammoCvar), "ammo_assaultrifle_max");
    }
    else if (StrEqual(classname, "weapon_smg", false)
        || StrEqual(classname, "weapon_smg_silenced", false)
        || StrEqual(classname, "weapon_smg_mp5", false))
    {
        ammoOffset = 20;
        strcopy(ammoCvar, sizeof(ammoCvar), "ammo_smg_max");
    }
    else if (StrEqual(classname, "weapon_pumpshotgun", false)
        || StrEqual(classname, "weapon_shotgun_chrome", false))
    {
        ammoOffset = 28;
        strcopy(ammoCvar, sizeof(ammoCvar), "ammo_shotgun_max");
    }
    else if (StrEqual(classname, "weapon_autoshotgun", false)
        || StrEqual(classname, "weapon_shotgun_spas", false))
    {
        ammoOffset = 32;
        strcopy(ammoCvar, sizeof(ammoCvar), "ammo_autoshotgun_max");
    }
    else if (StrEqual(classname, "weapon_hunting_rifle", false))
    {
        ammoOffset = 36;
        strcopy(ammoCvar, sizeof(ammoCvar), "ammo_huntingrifle_max");
    }
    else if (StrEqual(classname, "weapon_sniper_military", false)
        || StrEqual(classname, "weapon_sniper_awp", false)
        || StrEqual(classname, "weapon_sniper_scout", false))
    {
        ammoOffset = 40;
        strcopy(ammoCvar, sizeof(ammoCvar), "ammo_sniperrifle_max");
    }
    else if (StrEqual(classname, "weapon_grenade_launcher", false))
    {
        ammoOffset = 68;
        strcopy(ammoCvar, sizeof(ammoCvar), "ammo_grenadelauncher_max");
    }
    else
    {
        return false;
    }

    ConVar maxAmmoCvar = FindConVar(ammoCvar);
    if (maxAmmoCvar == null)
    {
        LogError("[RS Rebirth] Missing ammo capacity ConVar: %s", ammoCvar);
        return false;
    }
    baseMax = maxAmmoCvar.IntValue;
    return baseMax > 0;
}

public Action RS_Rebirth_GrantAmmoBonus(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients)
        return Plugin_Stop;

    RS_Rebirth_AmmoGrantPending[client] = false;
    if (!IsClientInGame(client) || !IsPlayerAlive(client)
        || !RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_TWILIGHT_AMMO))
    {
        return Plugin_Stop;
    }

    int ammoOffset;
    int baseMax;
    if (!RS_Rebirth_GetAmmoPool(client, ammoOffset, baseMax))
        return Plugin_Stop;

    int ammoBase = FindDataMapInfo(client, "m_iAmmo");
    if (ammoBase < 0)
        return Plugin_Stop;

    int ammo = GetEntData(client, ammoBase + ammoOffset, 4);
    int maxAmmo = baseMax + RoundToNearest(float(baseMax) * RS_Balance_Skill(RS_SK_REBIRTH_TWILIGHT_AMMO_RESERVE_RATIO));
    if (ammo >= baseMax && ammo < maxAmmo)
    {
        SetEntData(client, ammoBase + ammoOffset, maxAmmo, 4, true);
        PrintToChat(client, "\x04[RS] \x03황혼의 탄약 효과로 예비 탄약 최대량이 %.0f%% 증가했습니다.",
            RS_Balance_Skill(RS_SK_REBIRTH_TWILIGHT_AMMO_RESERVE_RATIO) * 100.0);
    }
    return Plugin_Stop;
}

stock void RS_Rebirth_GrantLoot(int client)
{
    int reward = GetRandomInt(0, 8);
    char itemClass[64];
    char itemName[32];
    switch (reward)
    {
        case 0:
        {
            strcopy(itemClass, sizeof(itemClass), "weapon_molotov");
            strcopy(itemName, sizeof(itemName), "화염병");
        }
        case 1:
        {
            strcopy(itemClass, sizeof(itemClass), "weapon_pipe_bomb");
            strcopy(itemName, sizeof(itemName), "파이프폭탄");
        }
        case 2:
        {
            strcopy(itemClass, sizeof(itemClass), "weapon_vomitjar");
            strcopy(itemName, sizeof(itemName), "담즙통");
        }
        case 3:
        {
            strcopy(itemClass, sizeof(itemClass), "weapon_first_aid_kit");
            strcopy(itemName, sizeof(itemName), "응급치료킷");
        }
        case 4:
        {
            strcopy(itemClass, sizeof(itemClass), "weapon_defibrillator");
            strcopy(itemName, sizeof(itemName), "전기충격기");
        }
        case 5:
        {
            strcopy(itemClass, sizeof(itemClass), "weapon_adrenaline");
            strcopy(itemName, sizeof(itemName), "아드레날린");
        }
        case 6:
        {
            strcopy(itemClass, sizeof(itemClass), "weapon_pain_pills");
            strcopy(itemName, sizeof(itemName), "진통제");
        }
        case 7:
        {
            int exp = GetRandomInt(
                RS_Balance_SkillInt(RS_SK_REBIRTH_LOOT_EXP_MIN),
                RS_Balance_SkillInt(RS_SK_REBIRTH_LOOT_EXP_MAX));
            RS_Difficulty_AddExperience(client, exp);
            PrintToChat(client, "\x04[RS] \x03도벽: 경험치 +%d 획득", exp);
            return;
        }
        case 8:
        {
            int bonusCoins = GetRandomInt(
                RS_Balance_SkillInt(RS_SK_REBIRTH_LOOT_COIN_MIN),
                RS_Balance_SkillInt(RS_SK_REBIRTH_LOOT_COIN_MAX));
            coins[client] += bonusCoins;
            RS_Data_MarkDirty(client);
            PrintToChat(client, "\x04[RS] \x03도벽: 코인 +%d 획득", bonusCoins);
            return;
        }
    }

    int entity = GivePlayerItem(client, itemClass);
    if (entity == -1)
    {
        PrintToChat(client, "\x04[RS] \x03도벽 보상을 인벤토리에 지급하지 못했습니다.");
        LogError("[RS Rebirth] Failed to give loot item %s to client %d.", itemClass, client);
        return;
    }
    PrintToChat(client, "\x04[RS] \x03도벽: %s 획득", itemName);
}

// ------------------------------------------------------------
// 환생 특전 메뉴
// ------------------------------------------------------------
public Action:RS_RebirthSkill_Command(int client, int args)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Handled;

    RS_RebirthSkill_ShowMenu(client);
    return Plugin_Handled;
}

stock void RS_RebirthSkill_ShowMenu(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
        return;

    Reincarnation_Common_Choose_MenuDraw(client);
}

stock void RS_Rebirth_BuyPerk(int client, int perk, int minimumRebirth)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || IsFakeClient(client))
        return;
    if (RS_BlockIfRPGNotLoaded(client))
        return;

    if (reincarnation[client] < minimumRebirth)
    {
        PrintToChat(client, "\x04[RS] \x03이 특전은 %d환생부터 배울 수 있습니다.", minimumRebirth);
        return;
    }

    if (RS_Rebirth_HasPerk(client, perk))
    {
        PrintToChat(client, "\x04[RS] \x03이미 선택한 환생 특전입니다.");
        return;
    }

    if (RS_Rebirth_GetSelectedPerkCount(client) >= RS_REBIRTH_MAX_SELECTED_PERKS)
    {
        PrintToChat(client, "\x04[RS] \x03환생 특전은 최대 %d개까지 선택할 수 있습니다.", RS_REBIRTH_MAX_SELECTED_PERKS);
        return;
    }

    int perkCost = RS_Balance_PerkLearnCost();
    if (perkCost < 0)
        perkCost = 0;
    if (reincarnationCoins[client] < perkCost)
    {
        PrintToChat(client, "\x04[RS] \x03환생 특전 습득에 환생 코인 %d개가 필요합니다.", perkCost);
        return;
    }

    reincarnationCoins[client] -= perkCost;
    RS_Rebirth_Perks[client] |= perk;
    PrintToChat(client, "\x04[RS] \x03환생 특전을 습득했습니다. (%d/%d)", RS_Rebirth_GetSelectedPerkCount(client), RS_REBIRTH_MAX_SELECTED_PERKS);
    RS_Rebirth_SaveClient(client);
}

stock void RS_Rebirth_ShowResetConfirmation(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    Menu menu = CreateMenu(RS_Rebirth_ResetMenuHandler);
    SetMenuTitle(
        menu,
        "환생 특전 재분배\n----------------------------\n환생 특전을 재분배하면 특전을 다시 선택할 수 있습니다.\n\n보유 환생 코인은 환생 횟수에 따라 돌려받습니다.\n----------------------------");
    AddMenuItem(menu, "yes", "구매");
    AddMenuItem(menu, "no", "취소");
    DisplayMenu(menu, client, MENU_TIME_FOREVER);
}

public int RS_Rebirth_ResetMenuHandler(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_Select)
    {
        char selection[8];
        GetMenuItem(menu, item, selection, sizeof(selection));
        if (StrEqual(selection, "yes"))
        {
            if (RS_Rebirth_GetSelectedPerkCount(client) == 0)
            {
                PrintToChat(client, "\x04[RS] \x03초기화할 환생 특전이 없습니다.");
            }
            else
            {
                buyitem[client] = 55;
                ReincarnationsConfirmFunc(client);
            }
        }
    }
    else if (action == MenuAction_End)
    {
        delete menu;
    }
    return 0;
}

stock void RS_Rebirth_ResetPerks(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    if (RS_Rebirth_GetSelectedPerkCount(client) == 0)
    {
        PrintToChat(client, "\x04[RS] \x03초기화할 환생 특전이 없습니다.");
        return;
    }

    if (RS_Shop_IsPriceDisabled(55))
    {
        PrintToChat(client, "\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
        return;
    }

    int resetCost = RS_Shop_ItemPrice(client, 55);
    if (!RS_Shop_TryCharge(client, resetCost))
    {
        PrintToChat(client, "\x04[RS] \x03환생 특전 초기화에는 코인 %d개가 필요합니다.", resetCost);
        return;
    }
    RS_Rebirth_ResetPerksAndRefundCoins(client);
    PrintToChat(
        client,
        "\x04[RS] \x03환생 특전을 초기화했습니다. 환생 코인을 %d개를 다시 지급받습니다.",
        reincarnationCoins[client]
    );

    Reincarnation_Common_Choose_MenuDraw(client);
}
