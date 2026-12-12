//472 라인 : 피해량 조절 가능
#if defined _RS_WA2_SKILLS_INCLUDED
 #endinput
#endif
#define _RS_WA2_SKILLS_INCLUDED

#define WA2_PHM_MAX_LEVEL RS_Balance_SkillInt(RS_SK_PALADIN_WA2_PHM_MAX_LEVEL)
#define WA2_PHM_MAX_CHARGES RS_Balance_SkillInt(RS_SK_PALADIN_WA2_PHM_MAX_CHARGES)
#define WA2_PHM_RANGE RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_RANGE)
#define WA2_PHM_PROJECTILE_TICK 0.04
#define WA2_PHM_PROJECTILE_SPEED 3000.0
#define WA2_PHM_BLAST_RADIUS RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_BLAST_RADIUS)
#define WA2_PHM_FLAME_SOUND "ambient/fire/gascan_ignite1.wav"
#define WA2_DOE_HEAL_TICK 0.25

int g_iWA2_PHMCharges[MAXPLAYERS + 1];
Handle g_hWA2_DOEHealTimer[MAXPLAYERS + 1];
bool g_bWA2_DOEUsedThisMap[MAXPLAYERS + 1];
bool g_bWA2_WasBlackWhite[MAXPLAYERS + 1];
bool g_bWA2_TeamWipeCheckPending;

stock float RS_WA2_PHMCooldown(int client)
{
    int level = WA2_PHMLv[client];
    if (level < 1)
        level = 1;
    if (level > WA2_PHM_MAX_LEVEL)
        level = WA2_PHM_MAX_LEVEL;

    float cooldown = RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_COOLDOWN_BASE) - float(level);
    float minimum = RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_COOLDOWN_MIN);
    return cooldown < minimum ? minimum : cooldown;
}

stock int RS_WA2_GetCharges(int client)
{
    if (client < 1 || client > MaxClients)
        return 0;
    return g_iWA2_PHMCharges[client];
}

stock void RS_WA2_InitializeClient(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    if (WA2_PHMLv[client] > 0 && g_iWA2_PHMCharges[client] == 0
        && g_hWA2_PHMRechargeTimer[client] == INVALID_HANDLE)
    {
        g_iWA2_PHMCharges[client] = WA2_PHM_MAX_CHARGES;
    }
    WA2_PHM[client] = g_iWA2_PHMCharges[client] > 0;
}

stock void RS_WA2_ResetClient(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    KillSkillTimer(g_hWA2_PHMRechargeTimer[client]);
    KillSkillTimer(g_hWA2_DOEHealTimer[client]);
    g_iWA2_PHMCharges[client] = 0;
    WA2_PHM[client] = false;
    WA2_PHMCoolTime[client] = 0.0;
    g_bWA2_WasBlackWhite[client] = false;
}

stock void RS_WA2_OnMapStart()
{
    PrecacheSound(WA2_PHM_FLAME_SOUND, true);
    g_bWA2_TeamWipeCheckPending = false;

    for (int client = 1; client <= MaxClients; client++)
    {
        KillSkillTimer(g_hWA2_PHMRechargeTimer[client]);
        KillSkillTimer(g_hWA2_DOEHealTimer[client]);
        g_iWA2_PHMCharges[client] = 0;
        WA2_PHM[client] = false;
        WA2_PHMCoolTime[client] = 0.0;
        g_bWA2_DOEUsedThisMap[client] = false;
        g_bWA2_WasBlackWhite[client] = false;
        if (IsClientInGame(client))
            RS_WA2_InitializeClient(client);
    }
}

stock void RS_WA2_StartRecharge(int client)
{
    if (client < 1 || client > MaxClients
        || g_iWA2_PHMCharges[client] >= WA2_PHM_MAX_CHARGES
        || g_hWA2_PHMRechargeTimer[client] != INVALID_HANDLE)
    {
        return;
    }

    float cooldown = RS_WA2_PHMCooldown(client);
    float adjustedCooldown = RS_Rebirth_ModifyCooldown(client, cooldown);
    if (adjustedCooldown <= 0.0)
    {
        g_iWA2_PHMCharges[client] = WA2_PHM_MAX_CHARGES;
        WA2_PHM[client] = true;
        WA2_PHMCoolTime[client] = 0.0;
        return;
    }

    g_hWA2_PHMRechargeTimer[client] = CreateTimer(
        adjustedCooldown,
        RS_WA2_PHMRecharge,
        GetClientUserId(client)
    );
    SetSkillCooldown(client, cooldown, WA2_PHMCoolTime[client]);
}

public Action RS_WA2_PHMRecharge(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients)
        return Plugin_Stop;

    g_hWA2_PHMRechargeTimer[client] = INVALID_HANDLE;
    if (!IsClientInGame(client) || WA2_PHMLv[client] <= 0)
        return Plugin_Stop;

    if (g_iWA2_PHMCharges[client] < WA2_PHM_MAX_CHARGES)
        g_iWA2_PHMCharges[client]++;

    WA2_PHM[client] = g_iWA2_PHMCharges[client] > 0;
    if (g_iWA2_PHMCharges[client] < WA2_PHM_MAX_CHARGES)
    {
        RS_WA2_StartRecharge(client);
    }
    else
    {
        WA2_PHMCoolTime[client] = 0.0;
    }

    PrintToChat(client, "\x04[RS] \x03피닉스 빔 충전: \x04%d/%d",
        g_iWA2_PHMCharges[client], WA2_PHM_MAX_CHARGES);
    return Plugin_Stop;
}

public bool RS_WA2_TraceFilter(int entity, int contentsMask, any attacker)
{
    if (entity == attacker)
        return false;

    if (entity >= 1 && entity <= MaxClients)
    {
        return IsClientInGame(entity)
            && IsPlayerAlive(entity)
            && GetClientTeam(entity) == TEAM_INFECTED
            && !IsPlayerGhost(entity);
    }

    return entity == 0 || IsValidEntity(entity);
}

stock bool RS_WA2_IsInfectedTarget(int entity)
{
    if (entity >= 1 && entity <= MaxClients)
    {
        return IsClientInGame(entity)
            && IsPlayerAlive(entity)
            && GetClientTeam(entity) == TEAM_INFECTED
            && !IsPlayerGhost(entity);
    }

    if (entity <= MaxClients || !IsValidEntity(entity))
        return false;

    char classname[32];
    GetEntityClassname(entity, classname, sizeof(classname));
    if (!StrEqual(classname, "infected", false)
        && !StrEqual(classname, "witch", false))
    {
        return false;
    }

    return HasEntProp(entity, Prop_Data, "m_iHealth")
        && GetEntProp(entity, Prop_Data, "m_iHealth") > 0;
}

stock void RS_WA2_Beam(const float start[3], const float end[3], const int color[4], float life, float width, float endWidth, float amplitude)
{
    TE_SetupBeamPoints(start, end, g_BeamSprite, 0, 0, 0,
        life, width, endWidth, 1, amplitude, color, 0);
    TE_SendToAll();
}

// 날개 뿌리에서 옆으로 벌어지며 뒤로 젖혀지는 깃털 호.
stock void RS_WA2_DrawWing(const float root[3], const float direction[3], const float side[3], const float up[3], float span, float trail, float lift, int segments, float life, float width)
{
    int flame[4] = {255, 118, 22, 255};
    int edge[4] = {255, 244, 170, 255};

    float prev[3];
    prev[0] = root[0];
    prev[1] = root[1];
    prev[2] = root[2];

    for (int i = 1; i <= segments; i++)
    {
        float t = float(i) / float(segments);
        float arch = Sine(t * 3.14159265);
        float point[3];
        point[0] = root[0] + side[0] * span * t - direction[0] * trail * t * t + up[0] * lift * arch;
        point[1] = root[1] + side[1] * span * t - direction[1] * trail * t * t + up[1] * lift * arch;
        point[2] = root[2] + side[2] * span * t - direction[2] * trail * t * t + up[2] * lift * arch;

        if (i == segments)
            RS_WA2_Beam(prev, point, edge, life, width * 0.5, width * 0.22, 0.0);
        else
            RS_WA2_Beam(prev, point, flame, life, width, width * 0.7, 0.0);

        prev[0] = point[0];
        prev[1] = point[1];
        prev[2] = point[2];
    }
}

stock void RS_WA2_DrawPhoenix(const float center[3], const float direction[3], const float right[3], const float up[3], float span, float life, float width)
{
    float left[3];
    left[0] = -right[0];
    left[1] = -right[1];
    left[2] = -right[2];

    int segments = span > 140.0 ? 5 : 3;
    float trail = span * 0.46;
    float lift = span * 0.34;
    RS_WA2_DrawWing(center, direction, right, up, span, trail, lift, segments, life, width);
    RS_WA2_DrawWing(center, direction, left, up, span, trail, lift, segments, life, width);

    int flame[4] = {255, 110, 18, 255};
    int core[4] = {255, 248, 210, 255};
    float tail[3];
    float head[3];
    for (int axis = 0; axis < 3; axis++)
    {
        tail[axis] = center[axis] - direction[axis] * span * 0.32;
        head[axis] = center[axis] + direction[axis] * span * 0.16 + up[axis] * span * 0.1;
    }

    RS_WA2_Beam(tail, center, flame, life, width * 1.25, width * 0.75, 2.5);
    RS_WA2_Beam(center, head, core, life, width * 0.4, width * 0.16, 0.0);
}

stock void RS_WA2_DrawProjectileTrail(const float start[3], const float end[3], const float direction[3], const float right[3], const float up[3], float travelled)
{
    int flame[4] = {255, 112, 16, 255};
    int core[4] = {255, 246, 190, 255};
    RS_WA2_Beam(start, end, flame, 0.24, 16.0, 7.0, 4.0);
    RS_WA2_Beam(start, end, core, 0.16, 4.5, 1.6, 0.0);

    float flap = Sine(travelled * 0.006);
    float root[3];
    float left[3];
    for (int axis = 0; axis < 3; axis++)
    {
        root[axis] = end[axis] - direction[axis] * 26.0;
        left[axis] = -right[axis];
    }

    float lift = 18.0 + flap * 24.0;
    RS_WA2_DrawWing(root, direction, right, up, 76.0, 58.0, lift, 3, 0.12, 8.0);
    RS_WA2_DrawWing(root, direction, left, up, 76.0, 58.0, lift, 3, 0.12, 8.0);
}

stock void RS_WA2_ApplyPhoenixBlast(int client, const float impact[3], float damage)
{
    float radiusSquared = WA2_PHM_BLAST_RADIUS * WA2_PHM_BLAST_RADIUS;
    int commonHits = 0;

    for (int target = 1; target <= MaxClients; target++)
    {
        if (!RS_WA2_IsInfectedTarget(target))
            continue;

        float targetPosition[3];
        GetClientAbsOrigin(target, targetPosition);
        if (GetVectorDistance(impact, targetPosition, true) > radiusSquared)
            continue;

        if (GetClientHealth(target) <= RoundToCeil(damage))
        {
            RS_GiveSpecialKillReward(
                client,
                target,
                GetEntProp(target, Prop_Send, "m_zombieClass")
            );
        }

        IgniteEntity(target, 4.0);
        DamageEffect(target, damage);
    }

    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "infected")) != -1)
    {
        float targetPosition[3];
        GetEntPropVector(entity, Prop_Send, "m_vecOrigin", targetPosition);
        targetPosition[2] += 35.0;
        if (GetVectorDistance(impact, targetPosition, true) > radiusSquared)
            continue;

        IgniteEntity(entity, 4.0);
        DamageEffect(entity, damage);
        commonHits++;
    }

    entity = -1;
    while ((entity = FindEntityByClassname(entity, "witch")) != -1)
    {
        float targetPosition[3];
        GetEntPropVector(entity, Prop_Send, "m_vecOrigin", targetPosition);
        targetPosition[2] += 35.0;
        if (GetVectorDistance(impact, targetPosition, true) > radiusSquared)
            continue;

        IgniteEntity(entity, 4.0);
        DamageEffect(entity, damage);
    }

    if (commonHits > 0)
    {
        RS_AddCommonExpBatch(client, commonHits);
        if (pointson)
        {
            ComClientCount[client] += commonHits;
            int coinLimit = GetConVarInt(ComLimitCount);
            while (coinLimit > 0 && ComClientCount[client] >= coinLimit)
            {
                int coinReward = RS_Difficulty_GetPersonalCoinReward(
                    client, GetConVarInt(ComCoin)
                );
                coins[client] += coinReward;
                ComClientCount[client] -= coinLimit;
                PrintToChat(client, "\x04[RS] \x03일반 감염자 처치 보상: \x04%d 코인", coinReward);
            }
        }
    }
}

public Action RS_WA2_PhoenixProjectile(Handle timer, DataPack pack)
{
    pack.Reset();
    int userid = pack.ReadCell();
    float position[3], direction[3], right[3], up[3];
    for (int axis = 0; axis < 3; axis++)
        position[axis] = pack.ReadFloat();
    for (int axis = 0; axis < 3; axis++)
        direction[axis] = pack.ReadFloat();
    for (int axis = 0; axis < 3; axis++)
        right[axis] = pack.ReadFloat();
    for (int axis = 0; axis < 3; axis++)
        up[axis] = pack.ReadFloat();
    float damage = pack.ReadFloat();
    float travelled = pack.ReadFloat();

    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Stop;

    float nextPosition[3];
    float stepDistance = WA2_PHM_PROJECTILE_SPEED * WA2_PHM_PROJECTILE_TICK;
    if (travelled + stepDistance > WA2_PHM_RANGE)
        stepDistance = WA2_PHM_RANGE - travelled;
    for (int axis = 0; axis < 3; axis++)
        nextPosition[axis] = position[axis] + direction[axis] * stepDistance;

    Handle trace = TR_TraceRayFilterEx(
        position, nextPosition, MASK_SHOT, RayType_EndPoint,
        RS_WA2_TraceFilter, client
    );
    bool didHit = TR_DidHit(trace);
    if (didHit)
        TR_GetEndPosition(nextPosition, trace);
    int hitEntity = didHit ? TR_GetEntityIndex(trace) : -1;
    delete trace;

    RS_WA2_DrawProjectileTrail(position, nextPosition, direction, right, up, travelled);
    RS_FireballSpawnParticle(nextPosition, "flare_burning", 0.12);

    travelled += GetVectorDistance(position, nextPosition);
    if (didHit || travelled >= WA2_PHM_RANGE)
    {
        if (didHit && RS_WA2_IsInfectedTarget(hitEntity))
        {
            float hitPosition[3];
            GetEntPropVector(hitEntity, Prop_Send, "m_vecOrigin", hitPosition);
            if (hitEntity <= MaxClients)
                GetClientAbsOrigin(hitEntity, hitPosition);
            for (int axis = 0; axis < 3; axis++)
                nextPosition[axis] = hitPosition[axis];
        }

        float visual[3];
        visual[0] = nextPosition[0];
        visual[1] = nextPosition[1];
        visual[2] = nextPosition[2] + 40.0;

        RS_WA2_DrawPhoenix(visual, direction, right, up, 230.0, 0.48, 14.0);
        RS_WA2_ApplyPhoenixBlast(client, nextPosition, damage);
        RS_FireballSpawnParticle(visual, "gas_explosion_main", 1.2);
        TE_SetupBeamRingPoint(
            visual,
            24.0,
            WA2_PHM_BLAST_RADIUS,
            g_BeamSprite,
            g_HaloSprite,
            0,
            10,
            0.50,
            14.0,
            0.4,
            {255, 132, 28, 230},
            0,
            0
        );
        TE_SendToAll();
        TE_SetupBeamRingPoint(
            visual,
            10.0,
            130.0,
            g_BeamSprite,
            g_HaloSprite,
            0,
            12,
            0.32,
            6.0,
            0.0,
            {255, 236, 160, 240},
            0,
            0
        );
        TE_SendToAll();
        return Plugin_Stop;
    }

    pack.Reset();
    pack.WriteCell(userid);
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(nextPosition[axis]);
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(direction[axis]);
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(right[axis]);
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(up[axis]);
    pack.WriteFloat(damage);
    pack.WriteFloat(travelled);
    return Plugin_Continue;
}

stock void RS_WA2_FirePhoenixBeam(int client)
{
    float start[3], angles[3], direction[3], right[3], up[3];
    GetClientEyePosition(client, start);
    GetClientEyeAngles(client, angles);
    GetAngleVectors(angles, direction, right, up);
    NormalizeVector(direction, direction);
    for (int axis = 0; axis < 3; axis++)
        start[axis] += direction[axis] * 45.0;

    //피해 조절: 50 + 레벨 x 5 + 힘 x 2 + 환생 x 7 + 태양의 검 x 10 (레벨 최대 40)
    // 공식은 RS_RPG_Skill_Details_Stats.sp 의 RS_Calc_WA2_PHM_Damage()
    float damage = RS_Calc_WA2_PHM_Damage(client);

    g_iWA2_PHMCharges[client]--;
    WA2_PHM[client] = g_iWA2_PHMCharges[client] > 0;
    RS_WA2_StartRecharge(client);

    DataPack pack;
    CreateDataTimer(
        WA2_PHM_PROJECTILE_TICK,
        RS_WA2_PhoenixProjectile,
        pack,
        TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
    );
    pack.WriteCell(GetClientUserId(client));
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(start[axis]);
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(direction[axis]);
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(right[axis]);
    for (int axis = 0; axis < 3; axis++)
        pack.WriteFloat(up[axis]);
    pack.WriteFloat(damage);
    pack.WriteFloat(0.0);
    RS_WA2_DrawPhoenix(start, direction, right, up, 72.0, 0.28, 8.0);
    EmitAmbientSound(WA2_PHM_FLAME_SOUND, start, SOUND_FROM_WORLD, SNDLEVEL_NORMAL);

    PrintHintText(client, "피닉스 빔을 발사하였습니다. 충전: \x04%d/%d",
        g_iWA2_PHMCharges[client], WA2_PHM_MAX_CHARGES);
}

stock void RS_WA2_OnWeaponFire(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || IsFakeClient(client) || !IsPlayerAlive(client)
        || GetClientTeam(client) != TEAM_SURVIVOR
        || JD2[client] != 3
        || SkillConfirm[client] != RS_SKILL_CONFIRM_PHOENIX_BEAM
        || WA2_PHMLv[client] <= 0)
    {
        return;
    }

    char weaponName[64];
    GetClientWeapon(client, weaponName, sizeof(weaponName));
    if (!StrEqual(weaponName, "weapon_melee", false))
        return;

    if (g_iWA2_PHMCharges[client] <= 0)
    {
        //PrintHintText(client, "피닉스 빔 충전 중입니다.");
        return;
    }

    RS_WA2_FirePhoenixBeam(client);
}

stock bool RS_WA2_IsBlackWhite(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || !IsPlayerAlive(client) || IsPlayerIncap(client)
        || GetClientTeam(client) != TEAM_SURVIVOR)
    {
        return false;
    }

    return HasEntProp(client, Prop_Send, "m_bIsOnThirdStrike")
        && GetEntProp(client, Prop_Send, "m_bIsOnThirdStrike") != 0;
}

stock void RS_WA2_StartRescue(int client)
{
    int level = WA2_DOELv[client];
    if (level < 20 || level > WA2_PHM_MAX_LEVEL
        || g_bWA2_DOEUsedThisMap[client]
        || g_hWA2_DOEHealTimer[client] != INVALID_HANDLE)
    {
        return;
    }

    g_bWA2_DOEUsedThisMap[client] = true;
    float duration = 2.5 + float(level - 20) * 0.125;
    int ticks = RoundToCeil(duration / WA2_DOE_HEAL_TICK);
    int healPercent = RoundToNearest(20.0 + float(level - 20) * 0.75);
    int totalHeal = RoundToNearest(float(RPG_CalculateMaxHealth(client)) * float(healPercent) / 100.0);

    DataPack pack;
    g_hWA2_DOEHealTimer[client] = CreateDataTimer(
        WA2_DOE_HEAL_TICK,
        RS_WA2_DOEHealTick,
        pack,
        TIMER_REPEAT
    );
    pack.WriteCell(GetClientUserId(client));
    pack.WriteCell(0);
    pack.WriteCell(ticks);
    pack.WriteCell(totalHeal);

    PrintToChat(client, "\x04[RS] \x03눈부신 구원이 발동되어 \x04%.1f초 동안 최대 체력의 %d%% 회복됩니다.", duration, healPercent);
}

public Action RS_WA2_DOEHealTick(Handle timer, DataPack pack)
{
    pack.Reset();
    int userid = pack.ReadCell();
    int tick = pack.ReadCell() + 1;
    int ticks = pack.ReadCell();
    int totalHeal = pack.ReadCell();

    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || !IsPlayerAlive(client) || IsPlayerIncap(client))
    {
        if (client >= 1 && client <= MaxClients)
            g_hWA2_DOEHealTimer[client] = INVALID_HANDLE;
        return Plugin_Stop;
    }

    int currentHealth = GetClientHealth(client);
    int maxHealth = RPG_CalculateMaxHealth(client);
    int previousTarget = RoundToNearest(float(totalHeal) * float(tick - 1) / float(ticks));
    int nextTarget = RoundToNearest(float(totalHeal) * float(tick) / float(ticks));
    int heal = nextTarget - previousTarget;
    if (currentHealth < maxHealth && heal > 0)
    {
        int newHealth = currentHealth + heal;
        SetEntProp(client, Prop_Data, "m_iHealth", newHealth > maxHealth ? maxHealth : newHealth);
    }

    if (tick >= ticks)
    {
        g_hWA2_DOEHealTimer[client] = INVALID_HANDLE;
        return Plugin_Stop;
    }

    pack.Reset();
    pack.WriteCell(userid);
    pack.WriteCell(tick);
    pack.WriteCell(ticks);
    pack.WriteCell(totalHeal);
    return Plugin_Continue;
}

stock void RS_WA2_OnRunCmd(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    bool blackWhite = RS_WA2_IsBlackWhite(client);
    if (blackWhite && !g_bWA2_WasBlackWhite[client]
        && !g_bWA2_DOEUsedThisMap[client]
        && WA2_DOELv[client] >= 20)
    {
        RS_WA2_StartRescue(client);
    }
    g_bWA2_WasBlackWhite[client] = blackWhite;
}

stock void RS_WA2_OnDeath(int client)
{
    if (client >= 1 && client <= MaxClients)
        g_bWA2_WasBlackWhite[client] = false;
}

public void RS_WA2_OnPlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    if (g_bWA2_TeamWipeCheckPending)
        return;

    g_bWA2_TeamWipeCheckPending = true;
    CreateTimer(0.1, RS_WA2_CheckTeamWipe, _, TIMER_FLAG_NO_MAPCHANGE);
}

public Action RS_WA2_CheckTeamWipe(Handle timer)
{
    g_bWA2_TeamWipeCheckPending = false;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client)
            && GetClientTeam(client) == TEAM_SURVIVOR
            && IsPlayerAlive(client))
        {
            return Plugin_Stop;
        }
    }

    for (int client = 1; client <= MaxClients; client++)
    {
        g_bWA2_DOEUsedThisMap[client] = false;
        g_bWA2_WasBlackWhite[client] = false;
    }
    return Plugin_Stop;
}

stock void RS_WA2_OnClientDisconnect(int client)
{
    RS_WA2_ResetClient(client);
    if (client >= 1 && client <= MaxClients)
        g_bWA2_DOEUsedThisMap[client] = false;
}
