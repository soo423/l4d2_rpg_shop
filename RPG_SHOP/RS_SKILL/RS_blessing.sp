// ============================================================
// RS_blessing.sp
// Bishop 1st skill - 축복
// ============================================================

#define RS_BLESSING_MAX_LEVEL RS_Balance_SkillInt(RS_SK_BISHOP_BS1_B_MAX_LEVEL)
#define RS_BLESSING_RANGE RS_Balance_Skill(RS_SK_BISHOP_BS1_B_RANGE)
#define RS_BLESSING_BEACON_DURATION        3.0
#define RS_BLESSING_BEACON_WIDTH           10.0
#define RS_BLESSING_WHITE_BEACON_RADIUS    18.0
#define RS_BLESSING_WHITE_BEACON_WIDTH     15.0
#define RS_BLESSING_HEAL_DURATION RS_Balance_Skill(RS_SK_BISHOP_BS1_B_HEAL_DURATION)
#define RS_BLESSING_HEAL_TICK RS_Balance_Skill(RS_SK_BISHOP_BS1_B_HEAL_TICK)
#define RS_BLESSING_OVER_TIME_PERCENT RS_Balance_SkillInt(RS_SK_BISHOP_BS1_B_OVER_TIME_PERCENT)
#define RS_BLESSING_MAX_AMPLIFICATION RS_Balance_SkillInt(RS_SK_BISHOP_BS1_B_MAX_AMPLIFICATION)
#define RS_BLESSING_MAX_HEAL_DURATION RS_Balance_Skill(RS_SK_BISHOP_BS1_B_MAX_HEAL_DURATION)
#define RS_BLESSING_MAX_OVER_TIME_PERCENT RS_Balance_SkillInt(RS_SK_BISHOP_BS1_B_MAX_OVER_TIME_PERCENT)

bool g_bBlessingGlowApplied[MAXPLAYERS + 1];
int g_iBlessingActiveHeals[MAXPLAYERS + 1];
int g_iBlessingGeneration[MAXPLAYERS + 1];
int g_iBlessingPreviousGlowType[MAXPLAYERS + 1];
int g_iBlessingPreviousGlowColor[MAXPLAYERS + 1];
int g_iBlessingPreviousGlowRange[MAXPLAYERS + 1];
int g_iBlessingFeetParticleRef[MAXPLAYERS + 1];
int g_iBlessingLegParticleRef[MAXPLAYERS + 1];

public void RS_Blessing_Precache()
{
    PrecacheSound(SOUND_BEEP01, true);
    PrecacheParticle("embers_small_01");
    PrecacheParticle("fire_medium_01_glow");
}

public void RS_Blessing_ResetClient(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    g_iBlessingGeneration[client]++;
    g_iBlessingActiveHeals[client] = 0;

    RS_Blessing_StopParticle(g_iBlessingFeetParticleRef[client]);
    RS_Blessing_StopParticle(g_iBlessingLegParticleRef[client]);
    g_iBlessingFeetParticleRef[client] = 0;
    g_iBlessingLegParticleRef[client] = 0;
    RS_Blessing_RemoveGlow(client);
}

public void RS_Blessing_OnPlayerRunCmd(int client, bool zoomPressed)
{
    if (!zoomPressed || client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    if (!IsPlayerAlive(client)
        || GetClientTeam(client) != TEAM_SURVIVOR
        || JD[client] != 7
        || BS1_HLv[client] <= 0
        || SkillConfirm[client] != RS_SKILL_CONFIRM_BLESSING)
    {
        return;
    }

    if (!BS1_BBL[client])
        return;

    RS_Blessing_Cast(client);
}

public void RS_Blessing_Cast(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVOR
        || JD[client] != 7 || BS1_HLv[client] <= 0 || !BS1_BBL[client])
    {
        return;
    }

    BS1_BBL[client] = false;

    if (BS1_BHandle[client] != INVALID_HANDLE)
    {
        KillTimer(BS1_BHandle[client]);
        BS1_BHandle[client] = INVALID_HANDLE;
    }

    int level = BS1_HLv[client];
    if (level > RS_BLESSING_MAX_LEVEL)
        level = RS_BLESSING_MAX_LEVEL;

    // 재사용 대기시간: 200초 - 축복Lv - 앰플Lv - (환생 10회당 2초) (최소 1초)
    float cooldown = RS_Calc_BS1_B_Cooldown(client);

    float adjustedCooldown = RS_Rebirth_ModifyCooldown(client, cooldown);
    BS1_BHandle[client] = RS_CreateCooldownTimer(
        adjustedCooldown,
        BS1_BDelay,
        GetClientUserId(client),
        TIMER_FLAG_NO_MAPCHANGE
    );
    if (BS1_BHandle[client] == INVALID_HANDLE)
    {
        BS1_BBL[client] = true;
        if (adjustedCooldown > 0.0)
        {
            LogError("[RS] 축복: 재사용 대기시간 타이머 생성에 실패했습니다. client=%d", client);
            return;
        }
    }
    SetSkillCooldown(client, cooldown, BS1_BCoolTime[client]);

    PrintToChat(client, "\x04[RS] \x03스킬 \x04축복\x03이(가) 시전되었습니다.");
    PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04%.0f\x03초", adjustedCooldown);

    float center[3];
    GetClientAbsOrigin(client, center);
    RS_Blessing_ShowBeacon(center);

    char healerName[MAX_NAME_LENGTH];
    GetClientName(client, healerName, sizeof(healerName));

    float radiusSquared = RS_BLESSING_RANGE * RS_BLESSING_RANGE;
    for (int target = 1; target <= MaxClients; target++)
    {
        if (!IsClientInGame(target) || !IsPlayerAlive(target)
            || GetClientTeam(target) != TEAM_SURVIVOR)
        {
            continue;
        }

        float targetPosition[3];
        GetClientAbsOrigin(target, targetPosition);
        if (RS_Blessing_DistanceSquared(center, targetPosition) > radiusSquared)
            continue;

        bool maxAmplification = BS2_MALv[client] >= RS_BLESSING_MAX_AMPLIFICATION;
        float healDuration = maxAmplification
            ? RS_BLESSING_MAX_HEAL_DURATION
            : RS_BLESSING_HEAL_DURATION;
        int overTimePercent = maxAmplification
            ? RS_BLESSING_MAX_OVER_TIME_PERCENT
            : RS_BLESSING_OVER_TIME_PERCENT;
        RS_Blessing_HealTarget(target, level, healDuration, overTimePercent, healerName);
    }
}

void RS_Blessing_ShowBeacon(const float center[3])
{
    int gold[4] = {247, 245, 116, 100};
    int white[4] = {255, 255, 255, 50};

    TE_SetupBeamRingPoint(
        center, 0.0, RS_BLESSING_RANGE + RS_BLESSING_WHITE_BEACON_RADIUS,
        g_BeamSprite, g_HaloSprite,
        0, 1, RS_BLESSING_BEACON_DURATION,
        RS_BLESSING_WHITE_BEACON_WIDTH, 0.0,
        white, 1, 0
    );
    TE_SendToAll();

    TE_SetupBeamRingPoint(
        center, 0.0, RS_BLESSING_RANGE,
        g_BeamSprite, g_HaloSprite,
        0, 1, RS_BLESSING_BEACON_DURATION,
        RS_BLESSING_BEACON_WIDTH, 0.0,
        gold, 1, 0
    );
    TE_SendToAll();
}

void RS_Blessing_HealTarget(
    int target,
    int level,
    float healDuration,
    int overTimePercent,
    const char[] healerName
)
{
    if (!IsPlayerAlive(target))
        return;

    int maxHealth = RPG_CalculateMaxHealth(target);
    int currentHealth = GetClientHealth(target);
    if (maxHealth <= 0 || currentHealth <= 0)
        return;

    int instantHeal = RoundToNearest(float(maxHealth) * float(level) / 100.0);
    if (instantHeal < 1)
        instantHeal = 1;
    int newHealth = currentHealth + instantHeal;
    if (newHealth > maxHealth)
        newHealth = maxHealth;
    int actualInstantHeal = newHealth - currentHealth;
    if (actualInstantHeal > 0)
        SetEntProp(target, Prop_Data, "m_iHealth", newHealth);

    int overTimeHeal = RoundToNearest(
        float(maxHealth) * float(overTimePercent) / 100.0
    );
    if (overTimeHeal < 1)
        overTimeHeal = 1;

    if (g_iBlessingActiveHeals[target] == 0)
        RS_Blessing_StartHealingEffects(target);
    g_iBlessingActiveHeals[target]++;

    EmitSoundToClient(target, SOUND_BEEP01);

    int ticks = RoundToNearest(healDuration / RS_BLESSING_HEAL_TICK);
    DataPack pack;
    Handle healTimer = CreateDataTimer(
        RS_BLESSING_HEAL_TICK,
        RS_Blessing_HealTick,
        pack,
        TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
    );
    if (healTimer == INVALID_HANDLE)
    {
        LogError("[RS] 축복: 지속 회복 타이머 생성에 실패했습니다. client=%d", target);
        PrintHintText(
            target,
            "%s님이 축복을 사용하여 체력이 회복되었습니다.(%d 회복)",
            healerName,
            actualInstantHeal
        );
        RS_Blessing_EndHealing(target);
        return;
    }
    pack.WriteCell(GetClientUserId(target));
    pack.WriteCell(g_iBlessingGeneration[target]);
    pack.WriteString(healerName);
    pack.WriteCell(ticks);
    pack.WriteCell(0);
    pack.WriteCell(overTimeHeal);
    pack.WriteCell(actualInstantHeal);
}

public Action RS_Blessing_HealTick(Handle timer, DataPack pack)
{
    pack.Reset();
    int targetUserId = pack.ReadCell();
    int generation = pack.ReadCell();
    char healerName[MAX_NAME_LENGTH];
    pack.ReadString(healerName, sizeof(healerName));
    int ticks = pack.ReadCell();
    int tick = pack.ReadCell() + 1;
    int totalHeal = pack.ReadCell();
    int actualHeal = pack.ReadCell();

    int target = GetClientOfUserId(targetUserId);
    if (target < 1 || target > MaxClients
        || generation != g_iBlessingGeneration[target]
        || !IsClientInGame(target) || !IsPlayerAlive(target))
    {
        if (target >= 1 && target <= MaxClients
            && generation == g_iBlessingGeneration[target])
        {
            RS_Blessing_EndHealing(target);
        }
        return Plugin_Stop;
    }

    int maxHealth = RPG_CalculateMaxHealth(target);
    int currentHealth = GetClientHealth(target);
    int previousTarget = RoundToNearest(float(totalHeal) * float(tick - 1) / float(ticks));
    int nextTarget = RoundToNearest(float(totalHeal) * float(tick) / float(ticks));
    int healAmount = nextTarget - previousTarget;
    if (currentHealth > 0 && currentHealth < maxHealth && healAmount > 0)
    {
        int newHealth = currentHealth + healAmount;
        if (newHealth > maxHealth)
            newHealth = maxHealth;
        actualHeal += newHealth - currentHealth;
        SetEntProp(target, Prop_Data, "m_iHealth", newHealth);
    }

    if (tick >= ticks)
    {
        PrintHintText(
            target,
            "%s님이 축복을 사용하여 %d 체력이 회복되었습니다.",
            healerName,
            actualHeal
        );
        RS_Blessing_EndHealing(target);
        return Plugin_Stop;
    }

    pack.Reset();
    pack.WriteCell(targetUserId);
    pack.WriteCell(generation);
    pack.WriteString(healerName);
    pack.WriteCell(ticks);
    pack.WriteCell(tick);
    pack.WriteCell(totalHeal);
    pack.WriteCell(actualHeal);
    return Plugin_Continue;
}

void RS_Blessing_StartHealingEffects(int target)
{
    if (!IsClientInGame(target) || !IsPlayerAlive(target))
        return;

    g_iBlessingPreviousGlowType[target] = GetEntProp(target, Prop_Send, "m_iGlowType");
    g_iBlessingPreviousGlowColor[target] = GetEntProp(target, Prop_Send, "m_glowColorOverride");
    g_iBlessingPreviousGlowRange[target] = GetEntProp(target, Prop_Send, "m_nGlowRange");

    SetEntProp(target, Prop_Send, "m_iGlowType", 3);
    SetEntProp(
        target,
        Prop_Send,
        "m_glowColorOverride",
        250 | (236 << 8) | (204 << 16)
    );
    SetEntProp(target, Prop_Send, "m_nGlowRange", 0);
    g_bBlessingGlowApplied[target] = true;

    g_iBlessingFeetParticleRef[target] = RS_Blessing_CreateAttachedParticle(
        target,
        "embers_small_01",
        4.0
    );
    g_iBlessingLegParticleRef[target] = RS_Blessing_CreateAttachedParticle(
        target,
        "fire_medium_01_glow",
        34.0
    );
}

int RS_Blessing_CreateAttachedParticle(int target, const char[] effectName, float height)
{
    int particle = CreateEntityByName("info_particle_system");
    if (particle == -1 || !IsValidEntity(particle))
    {
        LogError("[RS] 축복: 파티클 생성에 실패했습니다. effect=%s client=%d", effectName, target);
        return 0;
    }

    DispatchKeyValue(particle, "effect_name", effectName);
    DispatchSpawn(particle);
    ActivateEntity(particle);
    SetVariantString("!activator");
    AcceptEntityInput(particle, "SetParent", target, particle, 0);

    float localPosition[3] = {0.0, 0.0, 0.0};
    localPosition[2] = height;
    TeleportEntity(particle, localPosition, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(particle, "Start");
    return EntIndexToEntRef(particle);
}

void RS_Blessing_EndHealing(int target)
{
    if (target < 1 || target > MaxClients)
        return;

    if (g_iBlessingActiveHeals[target] > 0)
        g_iBlessingActiveHeals[target]--;
    if (g_iBlessingActiveHeals[target] > 0)
        return;

    g_iBlessingActiveHeals[target] = 0;
    RS_Blessing_StopParticle(g_iBlessingFeetParticleRef[target]);
    RS_Blessing_StopParticle(g_iBlessingLegParticleRef[target]);
    g_iBlessingFeetParticleRef[target] = 0;
    g_iBlessingLegParticleRef[target] = 0;
    RS_Blessing_RemoveGlow(target);
}

void RS_Blessing_StopParticle(int particleRef)
{
    int particle = EntRefToEntIndex(particleRef);
    if (particle > MaxClients && IsValidEntity(particle))
    {
        AcceptEntityInput(particle, "Stop");
        AcceptEntityInput(particle, "Kill");
    }
}

void RS_Blessing_RemoveGlow(int target)
{
    if (target < 1 || target > MaxClients || !g_bBlessingGlowApplied[target])
        return;

    if (IsClientInGame(target))
    {
        SetEntProp(target, Prop_Send, "m_iGlowType", g_iBlessingPreviousGlowType[target]);
        SetEntProp(target, Prop_Send, "m_glowColorOverride", g_iBlessingPreviousGlowColor[target]);
        SetEntProp(target, Prop_Send, "m_nGlowRange", g_iBlessingPreviousGlowRange[target]);
    }
    g_bBlessingGlowApplied[target] = false;
}

stock float RS_Blessing_DistanceSquared(const float a[3], const float b[3])
{
    float dx = a[0] - b[0];
    float dy = a[1] - b[1];
    float dz = a[2] - b[2];
    return (dx * dx) + (dy * dy) + (dz * dz);
}
