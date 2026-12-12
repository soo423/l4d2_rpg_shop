#if defined _RS_HIGHEND_AWAKENING_AMMO_INCLUDED
    // Prevent duplicate inclusion.
#else
#define _RS_HIGHEND_AWAKENING_AMMO_INCLUDED

#define RS_MA2_HPW_UPGRADE_INTERVAL 2.0
#define RS_MA2_HPW_INCENDIARY 1
#define RS_MA2_HPW_EXPLOSIVE 2
#define RS_MA2_HPW_AMMO_BITS 3

int g_iMA2_HPWWeaponRef[MAXPLAYERS + 1];
int g_iMA2_HPWAmmoBit[MAXPLAYERS + 1];
Handle g_hMA2_HPWUpgradeTimer[MAXPLAYERS + 1];

stock void RS_MA2_HPW_StopAmmoSequence(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    if (g_hMA2_HPWUpgradeTimer[client] != INVALID_HANDLE)
        KillTimer(g_hMA2_HPWUpgradeTimer[client]);
    g_hMA2_HPWUpgradeTimer[client] = INVALID_HANDLE;
    g_iMA2_HPWWeaponRef[client] = 0;
    g_iMA2_HPWAmmoBit[client] = 0;
}

stock void RS_MA2_HPW_ResetClient(int client)
{
    RS_MA2_HPW_StopAmmoSequence(client);
}

stock bool RS_MA2_HPW_IsSupportedWeapon(int weapon)
{
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;

    char weaponName[64];
    GetEntityClassname(weapon, weaponName, sizeof(weaponName));
    return IsAmmoUPWeapon(weaponName)
        && !StrEqual(weaponName, "weapon_pistol", false)
        && !StrEqual(weaponName, "weapon_pistol_magnum", false)
        && !StrEqual(weaponName, "weapon_rifle_m60", false)
        && !StrEqual(weaponName, "weapon_grenade_launcher", false);
}

stock int RS_MA2_HPW_FindWeapon(int client)
{
    int active = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (RS_MA2_HPW_IsSupportedWeapon(active))
        return active;

    int primary = GetPlayerWeaponSlot(client, 0);
    if (RS_MA2_HPW_IsSupportedWeapon(primary))
        return primary;

    return -1;
}

// 레이저 사이트와 같은 치트 명령으로 넣고, 무기 속성에도 직접 기록한다.
// 잔탄 수는 1바이트다. 4바이트로 쓰면 옆의 업그레이드 비트를 덮는다.
stock void RS_MA2_HPW_ApplyUpgrade(int client, int weapon, int ammoBit)
{
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return;

    bool holding = client >= 1 && client <= MaxClients && IsClientInGame(client)
        && GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") == weapon;
    if (holding)
    {
        if (ammoBit == RS_MA2_HPW_EXPLOSIVE)
            CheatCommand(client, "upgrade_add", "EXPLOSIVE_AMMO");
        else
            CheatCommand(client, "upgrade_add", "INCENDIARY_AMMO");
    }

    if (m_upgradeBitVec <= 0 || m_nUpgradedPrimaryAmmoLoaded <= 0)
        return;

    int bits = GetEntData(weapon, m_upgradeBitVec, 4);
    bits &= ~RS_MA2_HPW_AMMO_BITS;
    bits |= ammoBit;
    SetEntData(weapon, m_upgradeBitVec, bits, 4, true);

    int clip = 0;
    if (HasEntProp(weapon, Prop_Send, "m_iClip1"))
        clip = GetEntProp(weapon, Prop_Send, "m_iClip1");
    if (clip < 1)
        clip = 30;
    SetEntData(weapon, m_nUpgradedPrimaryAmmoLoaded, clip, 1, true);
}

// 각성탄 동안 같은 특수탄을 유지한다. 레벨 15 미만은 소이, 15 이상은 폭발.
// 시전 프레임의 1회 기록은 엔진이 지우는 경우가 있어 2초마다 다시 넣는다.
stock bool RS_MA2_HPW_StartAmmoSequence(int client, float duration)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || JD2[client] != 6 || MA2_HPWLv[client] <= 0 || duration <= 0.0)
        return false;

    int weapon = RS_MA2_HPW_FindWeapon(client);
    if (!RS_MA2_HPW_IsSupportedWeapon(weapon))
        return false;

    RS_MA2_HPW_StopAmmoSequence(client);

    int ammoBit = (MA2_HPWLv[client] >= RS_MA2_HPW_EXPLOSIVE_LEVEL)
        ? RS_MA2_HPW_EXPLOSIVE
        : RS_MA2_HPW_INCENDIARY;
    int weaponRef = EntIndexToEntRef(weapon);

    DataPack pack;
    g_hMA2_HPWUpgradeTimer[client] = CreateDataTimer(
        RS_MA2_HPW_UPGRADE_INTERVAL,
        RS_MA2_HPW_UpgradeTimer,
        pack,
        TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
    );
    g_iMA2_HPWWeaponRef[client] = weaponRef;
    g_iMA2_HPWAmmoBit[client] = ammoBit;
    RS_MA2_HPW_ApplyUpgrade(client, weapon, ammoBit);

    if (g_hMA2_HPWUpgradeTimer[client] == INVALID_HANDLE)
    {
        LogError("[RS] 고성능 각성탄: 특수탄 유지 타이머를 생성하지 못했습니다. client=%d", client);
        g_iMA2_HPWWeaponRef[client] = 0;
        g_iMA2_HPWAmmoBit[client] = 0;
        return true;
    }

    pack.WriteCell(GetClientUserId(client));
    pack.WriteCell(weaponRef);
    pack.WriteCell(ammoBit);
    pack.WriteFloat(GetGameTime() + duration);
    return true;
}

public Action RS_MA2_HPW_UpgradeTimer(Handle timer, DataPack pack)
{
    pack.Reset();
    int userid = pack.ReadCell();
    int weaponRef = pack.ReadCell();
    int ammoBit = pack.ReadCell();
    float endTime = pack.ReadFloat();

    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Stop;

    if (g_hMA2_HPWUpgradeTimer[client] != timer
        || g_iMA2_HPWWeaponRef[client] != weaponRef
        || g_iMA2_HPWAmmoBit[client] != ammoBit)
        return Plugin_Stop;

    if (GetGameTime() >= endTime || !IsPowerEnhanceActive(client))
    {
        g_hMA2_HPWUpgradeTimer[client] = INVALID_HANDLE;
        g_iMA2_HPWWeaponRef[client] = 0;
        g_iMA2_HPWAmmoBit[client] = 0;
        return Plugin_Stop;
    }

    int weapon = EntRefToEntIndex(weaponRef);
    if (!RS_MA2_HPW_IsSupportedWeapon(weapon))
    {
        weapon = RS_MA2_HPW_FindWeapon(client);
        if (!RS_MA2_HPW_IsSupportedWeapon(weapon))
        {
            g_hMA2_HPWUpgradeTimer[client] = INVALID_HANDLE;
            g_iMA2_HPWWeaponRef[client] = 0;
            g_iMA2_HPWAmmoBit[client] = 0;
            return Plugin_Stop;
        }
        weaponRef = EntIndexToEntRef(weapon);
        g_iMA2_HPWWeaponRef[client] = weaponRef;
    }

    RS_MA2_HPW_ApplyUpgrade(client, weapon, ammoBit);

    pack.Reset();
    pack.WriteCell(userid);
    pack.WriteCell(weaponRef);
    pack.WriteCell(ammoBit);
    pack.WriteFloat(endTime);
    return Plugin_Continue;
}

#endif
