#if defined _RS_SWORDMASTER_PRIDE_INCLUDED
    #endinput
#endif
#define _RS_SWORDMASTER_PRIDE_INCLUDED

// ============================================================
// RS_SwordMaster_Pride.inc
// 소드마스터의 긍지(SM2_PDLv) Lv.30 전용 기력/각성 시스템
//
// 기력 획득:
//   Common / Special Infected / Witch에게 직접 근접 피해를 입히면 1회 성공 판정
//   일반 공격 성공은 1회, 근접무기 공격 성공은 2회, 각성 번개검 피해는 1회로 계산
//   화염/폭발 피해와 미니건 피해는 기력 획득에서 제외
//   사망 모션 중인 Tank 타격은 기력 획득에서 제외
//   허공에 휘두르는 공격(weapon_fire만 발생)은 기력에 포함하지 않음
//   최대 5
//
// 사용:
//   ZOOM 상승 에지
//   현재 기력 N을 전부 소비하고 1~N단계 각성을 모두 발동
//
// 1. 재생의 바람
//    5초 / 1초마다 1회, 총 5회
//    회복량 = m_iMaxHealth * 0.05 + INT/20 + 환생*2
//
// 2. 무기 각성
//    7초
//    근접무기 명중 시 추가 피해
//    1000 + STR = MAX 1500
//    지속 중 근접 피해 상한은 기본 상한 + 무기 각성 추가 피해까지 허용
//
// 3. 각성한 치명적 속도
//    7초
//    공격속도 +15% (melee_speed 간격 -0.15초)
//    치명타 확률 +25%, 최대 55%
//
// 4. 각성 번개검
//    SM2_LSLv == 30 필요
//    40초
//    근접무기 공격 시 조준한 적에게 원거리 전기 발사
//    전기는 근접 판정(DMG_CLUB)으로 적용한다
//    피해 = RS_SPECIAL_MELEE_DAMAGE_CAP / 2.5 + 대상별 각성 피해
//      일반 좀비 100 / 특수 감염자 200 / 탱크 500
//    근접 피해와 번개 피해는 같은 대상에게 누적 적용
//    각성 중 근접 공격에 고정 보너스 피해 400 추가
//    각성 중에도 기력 획득 가능
//
// 5. 감전
//    각성 번개검 중 감염된 Tank를 번개검으로 3회 공격하면 1500 + 힘 + 환생*10 추가 피해
//    재사용 대기시간 6.5초
//    세 번째 발동은 피해량 4배
//    네 번째 발동은 감전사 확률을 적용하고, 이후 발동 순서를 반복
//    감전사 성공 시 2.5초 제드 타임. 채팅 알림 없음
//
// 주의:
//   한 번의 발동에서 여러 단계 각성이 동시에 적용될 수 있다.
//   각성 지속 중에도 기력이 있으면 ZOOM으로 다시 발동할 수 있다.
// ============================================================

#define RS_PRIDE_MAX_LEVEL RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_PRIDE_MAX_LEVEL)              // 30레벨 조건
#define RS_PRIDE_MAX_ENERGY RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_PRIDE_MAX_ENERGY)               // 최대 5단계 각성
#define RS_PRIDE_ATTACKS_PER_ENERGY RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_PRIDE_ATTACKS_PER_ENERGY)              // 10회 성공 시 기력 1 증가

// 재생의 바람 
#define RS_PRIDE_SELF_RECOVERY_DURATION RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_RECOVERY_DURATION)             // 5초 동안 1초마다 1회 회복
#define RS_PRIDE_SELF_RECOVERY_TICKS    5               // 5초 동안 1초마다 1회 회복
#define RS_PRIDE_SELF_RECOVERY_INTERVAL 1.0             // 1초마다 1회 회복

//지속 시간 모음
#define RS_PRIDE_WEAPON_DURATION RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_WEAPON_DURATION)             // 무기 각성 지속시간
#define RS_PRIDE_CRITICAL_DURATION RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_CRITICAL_DURATION)             // 각성한 치명적 속도 지속시간
#define RS_PRIDE_LIGHTNING_DURATION RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_LIGHTNING_DURATION)            // 번개검 각성 지속시간

#define RS_PRIDE_CRITICAL_SPEED_MULT RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_CRITICAL_SPEED)            // 공격속도 +15%
#define RS_PRIDE_CRITICAL_BONUS RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_PRIDE_CRITICAL_BONUS)              // 치명타 확률 +25%

#define RS_PRIDE_LIGHTNING_AURA_PARTICLE "st_elmos_fire_cp0"
#define RS_PRIDE_LIGHTNING_LIGHT_COLOR  "80 170 255 255"
#define RS_PRIDE_LIGHTNING_LIGHT_RANGE  220.0
#define RS_PRIDE_LIGHTNING_COOLDOWN RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_LIGHTNING_COOLDOWN)            // 한 획 당 0.12초마다 번개 발사
#define RS_PRIDE_LIGHTNING_RANGE RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_LIGHTNING_RANGE)          // 번개 발사 최대 사거리
#define RS_PRIDE_LIGHTNING_BONUS_DAMAGE RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_LIGHTNING_BONUS)           // 번개검 각성 중 근접 피해에 추가되는 고정 보너스 공격력
#define RS_PRIDE_ELECTROCUTE_HITS RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_PRIDE_ELECTROCUTE_HITS)               // 감전 발동을 위한 탱크 적중 횟수
#define RS_PRIDE_ELECTROCUTE_BASE_DAMAGE RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_ELECTROCUTE_DAMAGE)         // 감전 발동 시 추가 피해량
#define RS_PRIDE_ELECTROCUTE_COOLDOWN RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_ELECTROCUTE_COOLDOWN)             // 감전 발동 후 재사용 대기시간
#define RS_PRIDE_ELECTROCUTE_DURATION RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_ELECTROCUTE_DURATION)             // 감전 발동 시 감전 상태 지속시간
#define RS_PRIDE_ELECTROCUTE_LIGHT_COLOR "135 206 235 255"
#define RS_PRIDE_ELECTROCUTE_TICK       0.1             // 감전 상태 동안 0.1초마다 피해 적용
#define RS_PRIDE_ELECTROCUTE_IGNITE_DURATION 1.5        // 감전 상태 동안 불타는 효과 지속시간
#define RS_PRIDE_ELECTROCUTION_CHANCE_DEFAULT 5         // 감전사 확률 기본값 5%
#define RS_PRIDE_ELECTROCUTE_PARTICLE   "storm_lightning_01_branch_01"
#define RS_PRIDE_ELECTROCUTION_PARTICLE "gas_explosion_main"
#define RS_PRIDE_ZED_TIME_DURATION RS_Balance_Skill(RS_SK_SWORDMASTER_SM_PRIDE_ZED_TIME)             // 감전사 성공 시 제드 타임 지속시간(실제 초)
#define RS_PRIDE_ZED_TIME_SCALE         "0.2"           // 제드 타임 게임 속도

char g_sRS_PrideElectrocuteSounds[3][] =
{
    "rpgshop/Electrocute_SFX.wav",
    "rpgshop/Electrocute_SFX_2.wav",
    "rpgshop/Electrocute_SFX_3.wav"
};

int g_iRS_PrideEnergy[MAXPLAYERS + 1];
int g_iRS_PrideAttackCount[MAXPLAYERS + 1];
int g_iRS_PrideSuccessfulHitCount[MAXPLAYERS + 1];

bool g_bRS_PrideSelfRecovery[MAXPLAYERS + 1];
bool g_bRS_PrideWeaponAwakening[MAXPLAYERS + 1];
bool g_bRS_PrideCriticalSpeed[MAXPLAYERS + 1];
bool g_bRS_PrideLightningAwakening[MAXPLAYERS + 1];
bool g_bRS_PrideElectrocute[MAXPLAYERS + 1];
bool g_bRS_PrideElectrocuteSoundReady[sizeof(g_sRS_PrideElectrocuteSounds)];
int g_iRS_PrideElectrocutionChance = RS_PRIDE_ELECTROCUTION_CHANCE_DEFAULT;

int g_iRS_PrideSelfRecoveryTicks[MAXPLAYERS + 1];

Handle g_hRS_PrideSelfRecovery[MAXPLAYERS + 1];
Handle g_hRS_PrideWeaponEnd[MAXPLAYERS + 1];
Handle g_hRS_PrideCriticalEnd[MAXPLAYERS + 1];
Handle g_hRS_PrideLightningEnd[MAXPLAYERS + 1];
Handle g_hRS_PrideElectrocuteEffect[MAXPLAYERS + 1];

float g_fRS_PrideLastSuccessfulHitTime[MAXPLAYERS + 1];
int g_iRS_PrideLastSuccessfulTarget[MAXPLAYERS + 1];
bool g_bRS_PrideLastSuccessfulCommon[MAXPLAYERS + 1];
bool g_bRS_PrideLastSuccessfulLightning[MAXPLAYERS + 1];
float g_fRS_PrideLastLightningHitTime[MAXPLAYERS + 1];
int g_iRS_PrideLastLightningTarget[MAXPLAYERS + 1];
bool g_bRS_PrideLastLightningCommon[MAXPLAYERS + 1];
float g_fRS_PrideLightningNextTime[MAXPLAYERS + 1];
float g_fRS_PrideElectrocuteNextTime[MAXPLAYERS + 1];
float g_fRS_PrideElectrocuteEffectEndTime[MAXPLAYERS + 1];
int g_iRS_PrideElectrocuteTargetRef[MAXPLAYERS + 1];
int g_iRS_PrideElectrocuteTankHits[MAXPLAYERS + 1];
int g_iRS_PrideElectrocuteActivationCount[MAXPLAYERS + 1];
int g_iRS_PrideLightningAuraRef[MAXPLAYERS + 1];
int g_iRS_PrideLightningLightRef[MAXPLAYERS + 1];
bool g_bRS_PrideZedTimeActive;
bool g_bRS_PrideZedTimeKillPending;
float g_fRS_PrideZedTimeEnd;
int g_iRS_PrideZedTimeRef = INVALID_ENT_REFERENCE;

// ------------------------------------------------------------
// 공통
// ------------------------------------------------------------

bool RS_Pride_IsEnabled(int client)
{
    if (client < 1 || client > MaxClients)
        return false;

    return (SM2_PDLv[client] >= RS_PRIDE_MAX_LEVEL);
}

bool RS_Pride_IsSwordMaster(int client)
{
    if (client < 1 || client > MaxClients)
        return false;

    return (JD[client] == 5 || JD2[client] == 5);
}

int RS_Pride_GetSpecialMeleeDamageCapBonus(int client)
{
    if (!RS_Pride_IsSwordMaster(client)
        || !g_bRS_PrideWeaponAwakening[client]
        || RS_Pride_HoldsChainsaw(client))
    {
        return 0;
    }

    return RS_Pride_GetWeaponAwakeningDamage(client);
}

int RS_Pride_GetSwordMasterMeleeDamageBonus(int client, float baseDamage)
{
    if (client < 1 || client > MaxClients
        || JD2[client] != 5
        || SM2_PDLv[client] <= 0
        || baseDamage <= 0.0)
    {
        return 0;
    }

    int bonusDamage = RoundToNearest(baseDamage * float(SM2_PDLv[client]) / 100.0);

    if (g_bRS_PrideLightningAwakening[client])
        bonusDamage += RoundToNearest(RS_PRIDE_LIGHTNING_BONUS_DAMAGE);

    return bonusDamage;
}

bool RS_Pride_IsValidSurvivor(int client)
{
    return (
        client >= 1 &&
        client <= MaxClients &&
        IsClientInGame(client) &&
        !IsFakeClient(client) &&
        GetClientTeam(client) == TEAM_SURVIVOR &&
        IsPlayerAlive(client)
    );
}

bool RS_Pride_IsMeleeWeapon(int client)
{
    return RS_SwordMaster_AttackerHoldsMelee(client)
        && !RS_Pride_HoldsChainsaw(client);
}

bool RS_Pride_HoldsChainsaw(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return false;

    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;

    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    return StrEqual(classname, "weapon_chainsaw", false);
}

bool RS_Pride_IsWitch(int entity)
{
    if (entity <= MaxClients || !IsValidEntity(entity))
        return false;

    char classname[32];
    GetEntityClassname(entity, classname, sizeof(classname));
    return StrEqual(classname, "witch", false);
}

bool RS_Pride_CanGainEnergyFromDamage(int attacker, int damageType, const char[] weaponName)
{
    if (!RS_Pride_IsValidSurvivor(attacker) || IsPlayerUsingMinigun(attacker))
        return false;

    if (RS_Pride_HoldsChainsaw(attacker) || StrEqual(weaponName, "weapon_chainsaw", false))
        return false;

    if (IsBlastDamageType(damageType) || IsBurnDamageType(damageType))
        return false;

    return IsMeleeWeaponDamageSource(damageType, weaponName);
}

void RS_Pride_PrintActivationGuide(int client, int energy)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    switch (energy)
    {
        case 1:
        {
            PrintToChat(
                client,
                "\x04[기력 1] \x04재생의 바람: \x05 5초 동안 \x03체력 회복"
            );
        }
        case 2:
        {
            PrintToChat(
                client,
                "\x04[기력 2] \x04무기 각성:\x03 7초 동안 근접무기의 위력을 강화함"
            );
        }
        case 3:
        {
            PrintToChat(
                client,
                "\x04[기력 3] \x04각성된 치명적 속도:\x03 공격속도 +15%%, 치명타 확률 +25%%가 7초간 증가"
            );
        }
        case 4:
        {
            PrintToChat(
                client,
                "\x04[기력 4] \x04각성 번개검:\x03 40초 동안 번개검이 각성"
            );
        }
        case 5:
        {
            if (SM2_LSLv[client] >= 30)
            {
                PrintToChat(client,"\x04[기력 5] \x04감전:\x03 각성 번개검으로 탱크를 3회 적중하면 감전 피해를 입힘(재사용 대기시간 6.5초)");
                PrintToChat(client,"\x04[기력 5] \x04감전:\x03 3번째 감전 발동 시 [각성 감전] 발동 - 4배의 피해를 입힘");
                PrintToChat(client,"\x04[기력 5] \x04감전:\x03 4번째 감전 발동 시 [감전사] 발동 - 확률적으로 감전 피해를 입힘");
            }
            else
            {
                PrintHintText(client, "감전을 사용하려면 번개검이 최대 레벨이어야 합니다.");
            }
        }
    }
}

void RS_Pride_Precache()
{
    PrecacheParticle(RS_PRIDE_ELECTROCUTE_PARTICLE);
    PrecacheParticle(RS_PRIDE_ELECTROCUTION_PARTICLE);
    PrecacheParticle(RS_PRIDE_LIGHTNING_AURA_PARTICLE);

    int readyCount = 0;
    for (int i = 0; i < sizeof(g_sRS_PrideElectrocuteSounds); i++)
    {
        PrecacheSound(g_sRS_PrideElectrocuteSounds[i], true);
        g_bRS_PrideElectrocuteSoundReady[i] =
            IsSoundPrecached(g_sRS_PrideElectrocuteSounds[i]);

        if (g_bRS_PrideElectrocuteSoundReady[i])
        {
            readyCount++;
            LogMessage("[RS] 감전 사운드 precache 성공: %s", g_sRS_PrideElectrocuteSounds[i]);
        }
        else
        {
            LogError(
                "[RS] 감전 사운드 precache 실패: %s. 서버에 VPK가 마운트되어 있고 내부 경로를 확인하세요.",
                g_sRS_PrideElectrocuteSounds[i]
            );
        }
    }

    if (readyCount == 0)
        LogError("[RS] 감전 사운드를 사용할 수 없습니다. VPK 사운드 파일 설치를 확인하세요.");
    else
        LogMessage("[RS] 감전 사운드 %d/%d개 사용 가능", readyCount, sizeof(g_sRS_PrideElectrocuteSounds));
}

public Action RS_Pride_CommandElectrocutionChance(int client, int args)
{
    if (args == 0)
    {
        ReplyToCommand(client, "[RS] 현재 감전사 확률: %d%%", g_iRS_PrideElectrocutionChance);
        return Plugin_Handled;
    }

    if (args != 1)
    {
        ReplyToCommand(client, "[RS] 사용법: sm_rs_electrocution_chance <0-100>");
        return Plugin_Handled;
    }

    char value[16];
    GetCmdArg(1, value, sizeof(value));
    int chance;
    int parsedLength = StringToIntEx(value, chance);
    if (parsedLength != strlen(value) || chance < 0 || chance > 100)
    {
        ReplyToCommand(client, "[RS] 확률은 0부터 100 사이의 정수여야 합니다.");
        return Plugin_Handled;
    }

    g_iRS_PrideElectrocutionChance = chance;
    ReplyToCommand(client, "[RS] 감전사 확률을 %d%%로 설정했습니다.", chance);
    char actor[MAX_NAME_LENGTH];
    if (client >= 1 && client <= MaxClients && IsClientInGame(client))
        GetClientName(client, actor, sizeof(actor));
    else
        strcopy(actor, sizeof(actor), "server console");

    LogMessage("[RS] 감전사 확률을 %d%%로 변경했습니다. 변경자: %s", chance, actor);
    return Plugin_Handled;
}

public Action RS_Pride_CommandGiveEnergy(int client, int args)
{
    if (args == 0)
    {
        if (client < 1 || client > MaxClients || !IsClientInGame(client))
        {
            ReplyToCommand(client, "[RS] 사용법: sm_rs_giveenergy <#userid|name> <0-%d>", RS_PRIDE_MAX_ENERGY);
            return Plugin_Handled;
        }

        ReplyToCommand(
            client,
            "[RS] 현재 기력: %d/%d",
            g_iRS_PrideEnergy[client],
            RS_PRIDE_MAX_ENERGY
        );
        return Plugin_Handled;
    }

    int target = client;
    int amount;
    if (args == 1)
    {
        if (client < 1 || client > MaxClients || !IsClientInGame(client))
        {
            ReplyToCommand(
                client,
                "[RS] 서버 콘솔에서는 대상을 지정하세요. 사용법: sm_rs_giveenergy <#userid|name> <0-%d>",
                RS_PRIDE_MAX_ENERGY
            );
            return Plugin_Handled;
        }

        char value[16];
        GetCmdArg(1, value, sizeof(value));
        if (!RS_Pride_ParseEnergyAmount(value, amount))
        {
            ReplyToCommand(client, "[RS] 기력은 0부터 %d 사이의 정수여야 합니다.", RS_PRIDE_MAX_ENERGY);
            return Plugin_Handled;
        }
    }
    else if (args == 2)
    {
        char targetArg[64];
        char value[16];
        GetCmdArg(1, targetArg, sizeof(targetArg));
        GetCmdArg(2, value, sizeof(value));
        if (!RS_Pride_ParseEnergyAmount(value, amount))
        {
            ReplyToCommand(client, "[RS] 기력은 0부터 %d 사이의 정수여야 합니다.", RS_PRIDE_MAX_ENERGY);
            return Plugin_Handled;
        }

        target = FindTarget(client, targetArg, true, false);
        if (target == -1)
            return Plugin_Handled;
    }
    else
    {
        ReplyToCommand(client, "[RS] 사용법: sm_rs_giveenergy [대상] <0-%d>", RS_PRIDE_MAX_ENERGY);
        return Plugin_Handled;
    }

    g_iRS_PrideEnergy[target] = amount;
    g_iRS_PrideAttackCount[target] = 0;
    g_iRS_PrideSuccessfulHitCount[target] = 0;

    char targetName[MAX_NAME_LENGTH];
    GetClientName(target, targetName, sizeof(targetName));
    ReplyToCommand(
        client,
        "[RS] %s의 기력을 %d/%d로 설정했습니다.",
        targetName,
        amount,
        RS_PRIDE_MAX_ENERGY
    );

    if (IsClientInGame(target))
    {
        PrintToChat(
            target,
            "\x04[RS]\x03 디버그로 기력이 \x04%d/%d\x03로 설정되었습니다.",
            amount,
            RS_PRIDE_MAX_ENERGY
        );
        if (amount > 0)
            RS_Pride_PrintActivationGuide(target, amount);
    }

    if (!RS_Pride_IsSwordMaster(target) || !RS_Pride_IsEnabled(target))
    {
        ReplyToCommand(
            client,
            "[RS] 이 플레이어는 소드마스터 긍지 30이 아니어서 ZOOM 사용 시 기력이 초기화됩니다."
        );
    }

    char actor[MAX_NAME_LENGTH];
    if (client >= 1 && client <= MaxClients && IsClientInGame(client))
        GetClientName(client, actor, sizeof(actor));
    else
        strcopy(actor, sizeof(actor), "server console");

    LogMessage(
        "[RS] 디버그 기력 설정: 대상=%s, 기력=%d, 변경자=%s",
        targetName,
        amount,
        actor
    );
    return Plugin_Handled;
}

bool RS_Pride_ParseEnergyAmount(const char[] value, int &amount)
{
    int parsedLength = StringToIntEx(value, amount);
    return parsedLength == strlen(value)
        && amount >= 0
        && amount <= RS_PRIDE_MAX_ENERGY;
}

void RS_Pride_Init()
{
    for (int i = 1; i <= MaxClients; i++)
        RS_Pride_ResetClient(i);
}

void RS_Pride_ClearEnergy(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    g_iRS_PrideEnergy[client] = 0;
    g_iRS_PrideAttackCount[client] = 0;
    g_iRS_PrideSuccessfulHitCount[client] = 0;
    g_fRS_PrideLastSuccessfulHitTime[client] = 0.0;
    g_iRS_PrideLastSuccessfulTarget[client] = 0;
    g_bRS_PrideLastSuccessfulCommon[client] = false;
    g_bRS_PrideLastSuccessfulLightning[client] = false;
    g_fRS_PrideLastLightningHitTime[client] = 0.0;
    g_iRS_PrideLastLightningTarget[client] = 0;
    g_bRS_PrideLastLightningCommon[client] = false;
}

void RS_Pride_ClearAllEnergy()
{
    for (int i = 1; i <= MaxClients; i++)
        RS_Pride_ClearEnergy(i);
}

void RS_Pride_OnRoundStart()
{
    RS_Pride_ClearAllEnergy();
}

public void RS_Pride_OnRoundEnd(Event event, const char[] name, bool dontBroadcast)
{
    RS_Pride_ClearAllEnergy();
    RS_Pride_StopZedTime();

    for (int client = 1; client <= MaxClients; client++)
        RS_Pride_EndLightningAwakening(client);
}

void RS_Pride_OnMapEnd()
{
    RS_Pride_StopZedTime();

    for (int client = 1; client <= MaxClients; client++)
        RS_Pride_EndLightningAwakening(client);
}

void RS_Pride_OnMapStart()
{
    RS_Pride_StopZedTime();

    for (int i = 1; i <= MaxClients; i++)
        RS_Pride_ResetClient(i);
}

void RS_Pride_OnClientConnected(int client)
{
    RS_Pride_ResetClient(client);
}

void RS_Pride_OnClientDisconnect(int client)
{
    RS_Pride_ResetClient(client);
}

void RS_Pride_ResetClient(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    RS_Pride_StopLightningAura(client);
    RS_Pride_StopLightningLight(client);

    if (g_hRS_PrideSelfRecovery[client] != INVALID_HANDLE)
    {
        KillTimer(g_hRS_PrideSelfRecovery[client]);
        g_hRS_PrideSelfRecovery[client] = INVALID_HANDLE;
    }

    if (g_hRS_PrideWeaponEnd[client] != INVALID_HANDLE)
    {
        KillTimer(g_hRS_PrideWeaponEnd[client]);
        g_hRS_PrideWeaponEnd[client] = INVALID_HANDLE;
    }

    if (g_hRS_PrideCriticalEnd[client] != INVALID_HANDLE)
    {
        KillTimer(g_hRS_PrideCriticalEnd[client]);
        g_hRS_PrideCriticalEnd[client] = INVALID_HANDLE;
    }

    if (g_hRS_PrideLightningEnd[client] != INVALID_HANDLE)
    {
        KillTimer(g_hRS_PrideLightningEnd[client]);
        g_hRS_PrideLightningEnd[client] = INVALID_HANDLE;
    }

    if (g_hRS_PrideElectrocuteEffect[client] != INVALID_HANDLE)
    {
        KillTimer(g_hRS_PrideElectrocuteEffect[client]);
        g_hRS_PrideElectrocuteEffect[client] = INVALID_HANDLE;
    }

    g_iRS_PrideEnergy[client] = 0;
    g_iRS_PrideAttackCount[client] = 0;
    g_iRS_PrideSuccessfulHitCount[client] = 0;

    g_bRS_PrideSelfRecovery[client] = false;
    g_bRS_PrideWeaponAwakening[client] = false;
    g_bRS_PrideCriticalSpeed[client] = false;
    g_bRS_PrideLightningAwakening[client] = false;
    g_bRS_PrideElectrocute[client] = false;

    g_iRS_PrideSelfRecoveryTicks[client] = 0;

    g_fRS_PrideLastSuccessfulHitTime[client] = 0.0;
    g_iRS_PrideLastSuccessfulTarget[client] = 0;
    g_bRS_PrideLastSuccessfulCommon[client] = false;
    g_bRS_PrideLastSuccessfulLightning[client] = false;
    g_fRS_PrideLastLightningHitTime[client] = 0.0;
    g_iRS_PrideLastLightningTarget[client] = 0;
    g_bRS_PrideLastLightningCommon[client] = false;
    g_fRS_PrideLightningNextTime[client] = 0.0;
    g_fRS_PrideElectrocuteNextTime[client] = 0.0;
    g_fRS_PrideElectrocuteEffectEndTime[client] = 0.0;
    g_iRS_PrideElectrocuteTargetRef[client] = INVALID_ENT_REFERENCE;
    g_iRS_PrideElectrocuteTankHits[client] = 0;
    g_iRS_PrideElectrocuteActivationCount[client] = 0;
}

// ------------------------------------------------------------
// 기력 획득
// ------------------------------------------------------------

void RS_Pride_RegisterMeleeSuccess(
    int client,
    int target,
    bool isCommon,
    bool isLightningHit = false
)
{
    if (!RS_Pride_IsValidSurvivor(client))
        return;

    if (!RS_Pride_IsSwordMaster(client) || !RS_Pride_IsEnabled(client))
    {
        RS_Pride_ClearEnergy(client);
        return;
    }

    if (!RS_Pride_IsMeleeWeapon(client))
        return;

    if (target <= 0)
        return;

    // 기력 판정 대상은 Common / Special Infected / Witch만 허용한다.
    // 생존자 팀 피해는 절대로 기력 성공으로 처리하지 않는다.
    // 윗치는 플레이어가 아니므로, 번개(isCommon)와 근접 타격 경로를 같은 대상으로 묶는다.
    if (RS_Pride_IsWitch(target))
        isCommon = true;

    if (isCommon)
    {
        if (target <= MaxClients || !IsValidEntity(target))
            return;

        char commonClassname[32];
        GetEntityClassname(target, commonClassname, sizeof(commonClassname));
        if (!StrEqual(commonClassname, "infected", false)
            && !StrEqual(commonClassname, "witch", false))
            return;
    }
    else
    {
        if (target > MaxClients || !IsClientInGame(target) ||
            GetClientTeam(target) != TEAM_INFECTED)
            return;

        // 막타는 피해 적용 전에 살아 있었으므로 통과한다.
        if (RS_IsTankDeathAnimHit(target))
            return;
    }

    // 같은 근접 타격에서 발생하는 피해 이벤트 + 처치 이벤트를 1회로 묶는다.
    // 일반적으로 피해 이벤트 직후 처치 이벤트가 발생하므로 0.25초 이내의
    // 동일 대상 중복 이벤트는 추가 기력으로 계산하지 않는다.
    float now = GetGameTime();

    if (isLightningHit)
    {
        g_fRS_PrideLastLightningHitTime[client] = now;
        g_iRS_PrideLastLightningTarget[client] = target;
        g_bRS_PrideLastLightningCommon[client] = isCommon;
    }

    bool recentHit = (now - g_fRS_PrideLastSuccessfulHitTime[client]) < 0.25;
    bool sameTarget = (
        g_iRS_PrideLastSuccessfulTarget[client] == target &&
        g_bRS_PrideLastSuccessfulCommon[client] == isCommon
    );
    bool meleeUpgrade = (
        recentHit &&
        g_bRS_PrideLastSuccessfulLightning[client] &&
        !isLightningHit
    );

    if (sameTarget && recentHit && !meleeUpgrade)
    {
        return;
    }

    int progress = isLightningHit ? 1 : 2;
    if (recentHit && g_bRS_PrideLastSuccessfulLightning[client] != isLightningHit)
    {
        // A bolt and its physical melee hit are one attack; melee takes priority.
        progress = isLightningHit ? 0 : 1;
    }

    if (progress == 0)
        return;

    g_iRS_PrideLastSuccessfulTarget[client] = target;
    g_bRS_PrideLastSuccessfulCommon[client] = isCommon;
    g_fRS_PrideLastSuccessfulHitTime[client] = now;
    g_bRS_PrideLastSuccessfulLightning[client] = isLightningHit;

    if (g_iRS_PrideEnergy[client] >= RS_PRIDE_MAX_ENERGY)
    {
        PrintCenterText(client, "기력 최대치");
        return;
    }

    if (g_iRS_PrideEnergy[client] < RS_PRIDE_MAX_ENERGY)
    {
        g_iRS_PrideAttackCount[client] += progress;
        g_iRS_PrideSuccessfulHitCount[client] = g_iRS_PrideAttackCount[client];

        if (g_iRS_PrideAttackCount[client] >= RS_PRIDE_ATTACKS_PER_ENERGY)
        {
            g_iRS_PrideAttackCount[client] -= RS_PRIDE_ATTACKS_PER_ENERGY;
            g_iRS_PrideEnergy[client]++;

            if (g_iRS_PrideEnergy[client] >= RS_PRIDE_MAX_ENERGY)
            {
                g_iRS_PrideAttackCount[client] = 0;
                g_iRS_PrideSuccessfulHitCount[client] = 0;
            }
            else
            {
                g_iRS_PrideSuccessfulHitCount[client] = g_iRS_PrideAttackCount[client];
            }

            RS_Pride_PrintActivationGuide(client, g_iRS_PrideEnergy[client]);
        }
    }

    PrintHintText(
        client,
        "기력 진행: %d/%d회 | 보유 기력: %d/%d",
        g_iRS_PrideSuccessfulHitCount[client],
        RS_PRIDE_ATTACKS_PER_ENERGY,
        g_iRS_PrideEnergy[client],
        RS_PRIDE_MAX_ENERGY
    );
    if (g_iRS_PrideEnergy[client] >= RS_PRIDE_MAX_ENERGY)
    {
        PrintCenterText(client, "기력 최대치");
    }
    else
    {
        PrintCenterText(
            client,
            "기력 진행: %d/%d회 | 보유 기력: %d/%d",
            g_iRS_PrideSuccessfulHitCount[client],
            RS_PRIDE_ATTACKS_PER_ENERGY,
            g_iRS_PrideEnergy[client],
            RS_PRIDE_MAX_ENERGY
        );
    }
}

void RS_Pride_PrintEnergyStatus(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    if (!RS_Pride_IsSwordMaster(client) || !RS_Pride_IsEnabled(client))
    {
        RS_Pride_ClearEnergy(client);
        PrintToChat(client, "\x04[RS]\x03 기력을 사용하려면 소드마스터 긍지 레벨이 30이어야 합니다.");
        EmitSoundToClient(client,"buttons/blip2.wav");
        return;
    }

    if (g_iRS_PrideEnergy[client] >= RS_PRIDE_MAX_ENERGY)
    {
        PrintToChat(client, "\x04[RS]\x03 현재 기력: \x04%d/%d\x03 | 기력 최대치", g_iRS_PrideEnergy[client], RS_PRIDE_MAX_ENERGY);
    }
    else
    {
        PrintToChat(
            client,
            "\x04[RS]\x03 현재 기력: \x04%d/%d\x03 | 다음 기력까지: \x04%d/%d회",
            g_iRS_PrideEnergy[client],
            RS_PRIDE_MAX_ENERGY,
            g_iRS_PrideAttackCount[client],
            RS_PRIDE_ATTACKS_PER_ENERGY
        );
    }
}

// ------------------------------------------------------------
// ZOOM 사용
//
// 현재 보유 기력 수가 곧 사용할 각성 단계다.
// 예:
//   1 기력 -> 재생의 바람 / 1 소모
//   2 기력 -> 무기 각성 / 2 소모
//   3 기력 -> 치명적 속도 / 3 소모
//   4 기력 -> 각성 번개검 / 4 소모
//   5 기력 -> 감전 / 5 소모
// ------------------------------------------------------------

void RS_Pride_OnZoomPressed(int client)
{
    if (!RS_Pride_IsValidSurvivor(client))
        return;

    if (!RS_Pride_IsSwordMaster(client) || !RS_Pride_IsEnabled(client))
    {
        RS_Pride_ClearEnergy(client);
        PrintToChat(client, "\x04[RS]\x03 소드마스터의 긍지는 최대 레벨에서만 사용할 수 있습니다.");
        return;
    }

    if (g_iRS_PrideEnergy[client] <= 0)
    {
        //PrintHintText(client, "기력이 없습니다."); 
        // 자주 뜨기 때문에 비활성화 하는 것이 권장됨
        return;
    }

    int energy = g_iRS_PrideEnergy[client];
    int activateUpTo = energy;

    // 각성 번개검/감전은 번개검 최대 레벨이 필요하다.
    // 미달이면 기력을 잠그지 않고 1~3단계만 발동한다.
    if (energy >= 4 && SM2_LSLv[client] < 30)
    {
        PrintToChat(
            client,
            "\x04[RS]\x03 각성 번개검은 \x05번개검 Lv.30\x03이 필요합니다. 1~3단계만 발동합니다."
        );
        activateUpTo = 3;
    }

    g_iRS_PrideEnergy[client] = 0;

    PrintToChat(
        client,
        "\x04[RS]\x03 기력 %d개를 소모하였습니다.",
        energy
    );

    if (activateUpTo >= 1)
        RS_Pride_StartSelfRecovery(client);

    if (activateUpTo >= 2)
        RS_Pride_StartWeaponAwakening(client);

    if (activateUpTo >= 3)
        RS_Pride_StartCriticalSpeed(client);

    if (activateUpTo >= 4)
        RS_Pride_StartLightningAwakening(client);

    if (activateUpTo >= 5)
        RS_Pride_StartElectrocute(client);
}

// ------------------------------------------------------------
// 1. 재생의 바람
// ------------------------------------------------------------

void RS_Pride_StartSelfRecovery(int client)
{
    g_bRS_PrideSelfRecovery[client] = true;
    g_iRS_PrideSelfRecoveryTicks[client] = 0;

    if (g_hRS_PrideSelfRecovery[client] != INVALID_HANDLE)
        KillTimer(g_hRS_PrideSelfRecovery[client]);

    g_hRS_PrideSelfRecovery[client] = CreateTimer(
        RS_PRIDE_SELF_RECOVERY_INTERVAL,
        RS_Pride_SelfRecoveryTimer,
        GetClientUserId(client),
        TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
    );

    PrintToChat(
        client,
        "\x04[RS] \x05재생의 바람\x03이 발동되었습니다. (5초)"
    );
}

public Action RS_Pride_SelfRecoveryTimer(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);

    if (!RS_Pride_IsValidSurvivor(client) || !g_bRS_PrideSelfRecovery[client])
    {
        if (client >= 1 && client <= MaxClients)
            g_hRS_PrideSelfRecovery[client] = INVALID_HANDLE;

        return Plugin_Stop;
    }

    int maxHealth = GetEntProp(client, Prop_Data, "m_iMaxHealth");

    if (maxHealth < 1)
        maxHealth = 1;

    int healAmount =
        RoundToNearest(float(maxHealth) * 0.05) +
        RoundToNearest(float(Intelligence[client]) / 20.0) +
        (reincarnation[client] * 2);

    if (healAmount < 1)
        healAmount = 1;

    int currentHealth = GetEntProp(client, Prop_Data, "m_iHealth");

    if (currentHealth < maxHealth)
    {
        int newHealth = currentHealth + healAmount;

        if (newHealth > maxHealth)
            newHealth = maxHealth;

        SetEntProp(client, Prop_Data, "m_iHealth", newHealth);
        EmitSoundToClient(client, SOUND_BEEP01);
    }

    g_iRS_PrideSelfRecoveryTicks[client]++;

    if (g_iRS_PrideSelfRecoveryTicks[client] >= RS_PRIDE_SELF_RECOVERY_TICKS)
    {
        g_bRS_PrideSelfRecovery[client] = false;
        g_iRS_PrideSelfRecoveryTicks[client] = 0;
        g_hRS_PrideSelfRecovery[client] = INVALID_HANDLE;

        PrintToChat(client, "\x04[RS] \x05재생의 바람\x03이 종료되었습니다.");
        return Plugin_Stop;
    }

    return Plugin_Continue;
}

// ------------------------------------------------------------
// 2. 무기 각성
// ------------------------------------------------------------

void RS_Pride_StartWeaponAwakening(int client)
{
    g_bRS_PrideWeaponAwakening[client] = true;

    if (g_hRS_PrideWeaponEnd[client] != INVALID_HANDLE)
        KillTimer(g_hRS_PrideWeaponEnd[client]);

    g_hRS_PrideWeaponEnd[client] = CreateTimer(
        RS_PRIDE_WEAPON_DURATION,
        RS_Pride_WeaponAwakeningEnd,
        GetClientUserId(client),
        TIMER_FLAG_NO_MAPCHANGE
    );

    PrintToChat(
        client,
        "\x04[RS] \x05무기 각성\x03이 발동되었습니다. (7초)"
    );
}

public Action RS_Pride_WeaponAwakeningEnd(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);

    if (client >= 1 && client <= MaxClients)
    {
        g_hRS_PrideWeaponEnd[client] = INVALID_HANDLE;

        if (g_bRS_PrideWeaponAwakening[client])
        {
            g_bRS_PrideWeaponAwakening[client] = false;

            if (IsClientInGame(client))
                PrintToChat(client, "\x04[RS] \x05무기 각성\x03이 종료되었습니다.");
        }
    }

    return Plugin_Stop;
}

int RS_Pride_GetWeaponAwakeningDamage(int client)
{
    // 1000 + 힘, 상한 1500
    int damage = 1000 + Str[client];
    if (damage > 1500)
        damage = 1500;

    return damage;
}

void RS_Pride_ApplyWeaponAwakeningCommon(int attacker, int entity)
{
    if (!RS_Pride_IsValidSurvivor(attacker))
        return;

    if (!g_bRS_PrideWeaponAwakening[attacker])
        return;

    if (entity < 1 || !IsValidEntity(entity))
        return;

    int damage = RS_Pride_GetWeaponAwakeningDamage(attacker);
    int health = GetEntProp(entity, Prop_Data, "m_iHealth");

    if (health <= 0)
        return;

    if (health <= damage)
        SetEntProp(entity, Prop_Data, "m_iHealth", 0);
    else
        SetEntProp(entity, Prop_Data, "m_iHealth", health - damage);
}

void RS_Pride_ApplyWeaponAwakeningPlayer(int attacker, int victim, int damageLimit = -1)
{
    if (!RS_Pride_IsValidSurvivor(attacker))
        return;

    if (!g_bRS_PrideWeaponAwakening[attacker])
        return;

    if (victim < 1 || victim > MaxClients || !IsClientInGame(victim))
        return;

    if (GetClientTeam(victim) != TEAM_INFECTED || !IsPlayerAlive(victim))
        return;

    int damage = RS_Pride_GetWeaponAwakeningDamage(attacker);
    if (damageLimit >= 0 && damage > damageLimit)
        damage = damageLimit;

    if (damage <= 0)
        return;

    int health = GetEntProp(victim, Prop_Data, "m_iHealth");

    if (health <= 0)
        return;

    if (health <= damage)
        SetEntProp(victim, Prop_Data, "m_iHealth", 0);
    else
        SetEntProp(victim, Prop_Data, "m_iHealth", health - damage);
}

// ------------------------------------------------------------
// 3. 각성한 치명적 속도
// ------------------------------------------------------------

void RS_Pride_StartCriticalSpeed(int client)
{
    g_bRS_PrideCriticalSpeed[client] = true;

    if (g_hRS_PrideCriticalEnd[client] != INVALID_HANDLE)
        KillTimer(g_hRS_PrideCriticalEnd[client]);

    g_hRS_PrideCriticalEnd[client] = CreateTimer(
        RS_PRIDE_CRITICAL_DURATION,
        RS_Pride_CriticalSpeedEnd,
        GetClientUserId(client),
        TIMER_FLAG_NO_MAPCHANGE
    );

    PrintToChat(
        client,
        "\x04[RS] \x05각성한 치명적 속도\x03가 발동되었습니다. (7초)"
    );
    PrintToChat(
        client,
        "\x04[RS]\x03 공격속도 +15%% / 치명타 확률 +25%% 추가로 증가"
    );
}

public Action RS_Pride_CriticalSpeedEnd(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);

    if (client >= 1 && client <= MaxClients)
    {
        g_hRS_PrideCriticalEnd[client] = INVALID_HANDLE;

        if (g_bRS_PrideCriticalSpeed[client])
        {
            g_bRS_PrideCriticalSpeed[client] = false;

            if (IsClientInGame(client))
                PrintToChat(client, "\x04[RS] \x05각성한 치명적 속도\x03가 종료되었습니다.");
        }
    }

    return Plugin_Stop;
}

void RS_Pride_OnGameFrame(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    if (!g_bRS_PrideCriticalSpeed[client])
        return;

    if (!RS_Pride_IsValidSurvivor(client))
        return;

    // melee_speed 계산 방법 : melee_speed[client] - 각성한 치명적 속도 기력 3(RS_PRIDE_CRITICAL_SPEED_MULT = 0.15)
    // 수치가 낮아야 매우 빨라질 수 있지만 너무 낮으면 
    //공격 속도가 기본값인 0.85로 돌아갈 수 있거나 오버플로우로 인해 원래 속도로 돌아갈 수 있음
    melee_speed[client] -= RS_PRIDE_CRITICAL_SPEED_MULT;
}

int RS_Pride_GetCriticalChance(int client)
{
    if (client < 1 || client > MaxClients)
        return 0;

    int chance = SM_GSLv[client];

    if (g_bRS_PrideCriticalSpeed[client])
        chance += RS_PRIDE_CRITICAL_BONUS;

    if (chance > RS_PRIDE_MAX_LEVEL + RS_PRIDE_CRITICAL_BONUS)
        chance = RS_PRIDE_MAX_LEVEL + RS_PRIDE_CRITICAL_BONUS;

    if (chance < 0)
        chance = 0;

    return chance;
}

// ------------------------------------------------------------
// 4. 각성 번개검
// ------------------------------------------------------------

void RS_Pride_StartLightningAwakening(int client)
{
    g_bRS_PrideLightningAwakening[client] = true;
    g_fRS_PrideLightningNextTime[client] = 0.0;
    // 각성 중에는 번개검 토글이 꺼져 있어도 원거리 전기가 나가도록 강제 활성화한다.
    g_RS_SM2_LSActive[client] = true;

    if (g_hRS_PrideLightningEnd[client] != INVALID_HANDLE)
        KillTimer(g_hRS_PrideLightningEnd[client]);

    g_hRS_PrideLightningEnd[client] = CreateTimer(
        RS_PRIDE_LIGHTNING_DURATION,
        RS_Pride_LightningAwakeningEnd,
        GetClientUserId(client),
        TIMER_FLAG_NO_MAPCHANGE
    );

    PrintToChat(
        client,
        "\x04[RS]\x03 %.0f초 동안 번개검이 각성합니다.",
        RS_PRIDE_LIGHTNING_DURATION
    );
    RS_Pride_StartLightningAura(client);
    RS_Pride_StartLightningLight(client);
}

void RS_Pride_EndLightningAwakening(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    g_bRS_PrideLightningAwakening[client] = false;
    g_fRS_PrideLightningNextTime[client] = 0.0;

    if (g_hRS_PrideLightningEnd[client] != INVALID_HANDLE)
    {
        KillTimer(g_hRS_PrideLightningEnd[client]);
        g_hRS_PrideLightningEnd[client] = INVALID_HANDLE;
    }

    RS_Pride_StopElectrocute(client);
    RS_Pride_StopLightningAura(client);
    RS_Pride_StopLightningLight(client);
}

void RS_Pride_StartLightningLight(int client)
{
    RS_Pride_StopLightningLight(client);

    if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    int light = CreateEntityByName("light_dynamic");
    if (light == -1 || !IsValidEntity(light))
    {
        LogError("[RS] 각성 번개검 파란 조명을 생성하지 못했습니다. client=%d", client);
        return;
    }

    DispatchKeyValue(light, "_light", RS_PRIDE_LIGHTNING_LIGHT_COLOR);
    DispatchKeyValue(light, "brightness", "3");
    DispatchKeyValue(light, "style", "0");
    DispatchKeyValueFloat(light, "spotlight_radius", 32.0);
    DispatchKeyValueFloat(light, "distance", RS_PRIDE_LIGHTNING_LIGHT_RANGE);
    DispatchSpawn(light);
    ActivateEntity(light);

    SetVariantString("!activator");
    AcceptEntityInput(light, "SetParent", client, light, 0);

    float localOffset[3] = {0.0, 0.0, 40.0};
    TeleportEntity(light, localOffset, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(light, "TurnOn");
    g_iRS_PrideLightningLightRef[client] = EntIndexToEntRef(light);
}

void RS_Pride_StopLightningLight(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    int light = EntRefToEntIndex(g_iRS_PrideLightningLightRef[client]);
    g_iRS_PrideLightningLightRef[client] = INVALID_ENT_REFERENCE;

    if (light != INVALID_ENT_REFERENCE && light > MaxClients && IsValidEntity(light))
        AcceptEntityInput(light, "Kill");
}

void RS_Pride_StartLightningAura(int client)
{
    RS_Pride_StopLightningAura(client);

    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    int particle = CreateEntityByName("info_particle_system");
    if (particle <= MaxClients)
        return;

    DispatchKeyValue(particle, "effect_name", RS_PRIDE_LIGHTNING_AURA_PARTICLE);
    DispatchSpawn(particle);
    ActivateEntity(particle);

    SetVariantString("!activator");
    AcceptEntityInput(particle, "SetParent", client, particle, 0);

    float origin[3];
    origin[0] = 0.0;
    origin[1] = 0.0;
    origin[2] = 0.0;
    TeleportEntity(particle, origin, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(particle, "Start");

    g_iRS_PrideLightningAuraRef[client] = EntIndexToEntRef(particle);
}

void RS_Pride_StopLightningAura(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    int particle = EntRefToEntIndex(g_iRS_PrideLightningAuraRef[client]);
    g_iRS_PrideLightningAuraRef[client] = INVALID_ENT_REFERENCE;

    if (particle != INVALID_ENT_REFERENCE && particle > MaxClients && IsValidEntity(particle))
    {
        AcceptEntityInput(particle, "Stop");
        AcceptEntityInput(particle, "Kill");
    }
}

public Action RS_Pride_LightningAwakeningEnd(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);

    if (client >= 1 && client <= MaxClients)
    {
        g_hRS_PrideLightningEnd[client] = INVALID_HANDLE;

        if (g_bRS_PrideLightningAwakening[client])
        {
            RS_Pride_EndLightningAwakening(client);

            if (IsClientInGame(client))
                PrintToChat(client, "\x04[RS]\x03 \x05번개검 각성\x03이 종료되었습니다.");
        }
    }

    return Plugin_Stop;
}

bool RS_Pride_IsLightningAwakened(int client)
{
    if (client < 1 || client > MaxClients)
        return false;

    return g_bRS_PrideLightningAwakening[client];
}

bool RS_Pride_IsAwakenedLightningBolt(int attacker, int damagetype)
{
    return RS_Pride_IsLightningAwakened(attacker)
        && (damagetype & DMG_CLUB) != 0
        && (damagetype & DMG_ENERGYBEAM) != 0;
}

int RS_Pride_GetAwakenedLightningDamage(int target)
{
    int lightningDamage = RS_PRIDE_LIGHTNING_DAMAGE_COMMON;

    if (target >= 1 && target <= MaxClients && IsClientInGame(target)
        && GetClientTeam(target) == TEAM_INFECTED)
    {
        int zombieClass = GetEntProp(target, Prop_Send, "m_zombieClass");
        lightningDamage = (zombieClass == ZC_TANK)
            ? RS_PRIDE_LIGHTNING_DAMAGE_TANK
            : RS_PRIDE_LIGHTNING_DAMAGE_SPECIAL;
    }

    // 근접 상한 2376의 2.5분의 1(950)에 대상별 각성 피해를 더한다.
    int meleeDamage = RoundToNearest(
        float(RS_SPECIAL_MELEE_DAMAGE_CAP) / RS_PRIDE_LIGHTNING_CAP_DIVISOR
    );
    return meleeDamage + lightningDamage;
}

void RS_Pride_StartElectrocute(int client)
{
    g_bRS_PrideElectrocute[client] = true;
    g_iRS_PrideElectrocuteTankHits[client] = 0;
    g_iRS_PrideElectrocuteActivationCount[client] = 0;
    g_fRS_PrideElectrocuteNextTime[client] = 0.0;

    int electrocutePreview = RoundToNearest(
        RS_PRIDE_ELECTROCUTE_BASE_DAMAGE
        + float(Str[client])
        + (float(reincarnation[client]) * 10.0)
    );
    PrintToChat(
        client,
        "\x04[RS]\x03 감전 : 각성 번개검으로 탱크를 3회 적중하면 %d의 피해를 입힙니다.(재사용 대기시간 6.5초)",
        electrocutePreview
    );
}

void RS_Pride_StopElectrocute(int client)
{
    g_bRS_PrideElectrocute[client] = false;
    g_iRS_PrideElectrocuteTankHits[client] = 0;
    g_iRS_PrideElectrocuteActivationCount[client] = 0;
    g_fRS_PrideElectrocuteNextTime[client] = 0.0;

    if (g_hRS_PrideElectrocuteEffect[client] != INVALID_HANDLE)
    {
        KillTimer(g_hRS_PrideElectrocuteEffect[client]);
        g_hRS_PrideElectrocuteEffect[client] = INVALID_HANDLE;
    }

    g_fRS_PrideElectrocuteEffectEndTime[client] = 0.0;
    g_iRS_PrideElectrocuteTargetRef[client] = INVALID_ENT_REFERENCE;
}

bool RS_Pride_TryElectrocute(int client, int target)
{
    if (!g_bRS_PrideElectrocute[client]
        || !g_bRS_PrideLightningAwakening[client]
        || !g_RS_SM2_LSActive[client]
        || target < 1 || target > MaxClients
        || !IsClientInGame(target) || !IsPlayerAlive(target)
        || GetClientTeam(target) != TEAM_INFECTED
        || GetEntProp(target, Prop_Send, "m_zombieClass") != ZC_TANK)
    {
        return false;
    }

    g_iRS_PrideElectrocuteTankHits[client]++;
    if (g_iRS_PrideElectrocuteTankHits[client] < RS_PRIDE_ELECTROCUTE_HITS)
        return false;

    g_iRS_PrideElectrocuteTankHits[client] = 0;
    float now = GetGameTime();
    if (now < g_fRS_PrideElectrocuteNextTime[client])
        return false;

    float cooldown = RS_Debug_NoCooldown(client) ? 0.0 : RS_PRIDE_ELECTROCUTE_COOLDOWN;
    g_fRS_PrideElectrocuteNextTime[client] = now + cooldown;
    int activationNumber = g_iRS_PrideElectrocuteActivationCount[client] + 1;
    if (activationNumber > 4)
        activationNumber = 1;
    g_iRS_PrideElectrocuteActivationCount[client] = activationNumber;

    if (activationNumber == 2)
    {
        PrintToChat(
            client,
            "\x04[RS] \x03다음 감전을 일으키면 4배의 피해를 입히는 각성 감전 발동"
        );
    }
    else if (activationNumber == 3)
    {
        PrintToChat(
            client,
            "\x04[RS] \x03다음 감전을 일으키면 5%% 확률로 탱크 즉사"
        );
    }

    float electrocuteBaseDamage = RS_PRIDE_ELECTROCUTE_BASE_DAMAGE
        + float(Str[client])
        + (float(reincarnation[client]) * 10.0);
    bool awakenedElectrocute = (activationNumber == 3);
    float electrocuteDamage = electrocuteBaseDamage;
    if (awakenedElectrocute)
        electrocuteDamage = electrocuteBaseDamage * 4.0;
    bool electrocutionKill = (
        activationNumber == 4
        && GetRandomInt(1, 100) <= g_iRS_PrideElectrocutionChance
    );
    if (activationNumber == 4)
        g_iRS_PrideElectrocuteActivationCount[client] = 0;

    // 탱크 사망과 무관하게 월드 좌표로 재생
    if (awakenedElectrocute)
    {
        PrintToChat(
            client,
            "\x04[RS] \x03기력 5: \x04각성 감전\x03이(가) 시전되었습니다. \x04(%d 피해)",
            RoundToNearest(electrocuteDamage)
        );
    }
    else
    {
        PrintToChat(client, "\x04[RS] \x03기력 5: \x04감전\x03이(가) 시전되었습니다.");
    }

    float origin[3];
    GetClientAbsOrigin(target, origin);
    RS_Pride_PlayElectrocuteCastSound(target);

    if (!awakenedElectrocute)
        PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04%.0f\x03초", cooldown);

    IgniteEntity(target, RS_PRIDE_ELECTROCUTE_IGNITE_DURATION);
    RS_SwordMaster_MarkSuppression(target, client);
    int damageType = electrocutionKill
        ? DMG_GENERIC
        : (DMG_SHOCK | DMG_ENERGYBEAM);
    float damage = electrocutionKill
        ? float(GetClientHealth(target)) + 1.0
        : electrocuteDamage;
    if (electrocutionKill)
        RS_Pride_StartZedTime();
    SDKHooks_TakeDamage(
        target,
        client,
        client,
        damage,
        damageType,
        -1,
        NULL_VECTOR,
        NULL_VECTOR
    );
    if (electrocutionKill && IsPlayerAlive(target))
        ForcePlayerSuicide(target);

    RS_Pride_StartElectrocuteEffect(client, target);

    if (electrocutionKill)
    {
        if (IsPlayerAlive(target))
        {
            LogError(
                "[RS] 감전사 즉사 처리 실패: attacker_userid=%d, tank_userid=%d, 남은 체력=%d, 적용 피해=%.1f",
                GetClientUserId(client),
                GetClientUserId(target),
                GetClientHealth(target),
                damage
            );
            RS_Pride_StopZedTime();
            PrintToChat(
                client,
                "\x04[RS] \x03기력 5: \x04아쉽게도 감전사\x03를 일으키지 못했습니다."
            );
            return false;
        }

        RS_Pride_CreateParticle(
            RS_PRIDE_ELECTROCUTION_PARTICLE,
            origin,
            2.0
        );

        char clientName[MAX_NAME_LENGTH];
        GetClientName(client, clientName, sizeof(clientName));
        PrintToChatAll("\x03>> %s님이 감전사를 성공하였습니다. <<", clientName);

        if (g_bRPGDataReady && !g_bRPGDataLoaded[client])
            g_iTankPendingCoins[client] += 50;
        else
            coins[client] += 50;

        PrintToChat(
            client,
            "\x04[RS] \x03감전사로 탱크를 처치한 보상으로 50코인을 획득했습니다."
        );
        return true;
    }

    if (activationNumber == 4)
    {
        PrintToChat(
            client,
            "\x04[RS] \x03기력 5: \x04아쉽게도 감전사\x03를 일으키지 못했습니다."
        );
    }

    return false;
}

void RS_Pride_OnZedTimeFrame()
{
    if (g_bRS_PrideZedTimeKillPending)
    {
        if (GetEngineTime() < g_fRS_PrideZedTimeEnd)
            return;

        int ent = EntRefToEntIndex(g_iRS_PrideZedTimeRef);
        g_iRS_PrideZedTimeRef = INVALID_ENT_REFERENCE;
        g_bRS_PrideZedTimeKillPending = false;
        if (ent != INVALID_ENT_REFERENCE)
            AcceptEntityInput(ent, "Kill");
        return;
    }

    if (!g_bRS_PrideZedTimeActive)
        return;

    if (GetEngineTime() < g_fRS_PrideZedTimeEnd)
        return;

    RS_Pride_StopZedTime();
}

void RS_Pride_StartZedTime()
{
    g_fRS_PrideZedTimeEnd = GetEngineTime() + RS_PRIDE_ZED_TIME_DURATION;
    g_bRS_PrideZedTimeKillPending = false;

    if (g_bRS_PrideZedTimeActive
        && EntRefToEntIndex(g_iRS_PrideZedTimeRef) != INVALID_ENT_REFERENCE)
    {
        return;
    }

    int stale = EntRefToEntIndex(g_iRS_PrideZedTimeRef);
    if (stale != INVALID_ENT_REFERENCE)
        AcceptEntityInput(stale, "Kill");
    g_iRS_PrideZedTimeRef = INVALID_ENT_REFERENCE;

    int ent = CreateEntityByName("func_timescale");
    if (ent == -1)
        return;

    DispatchKeyValue(ent, "desiredTimescale", RS_PRIDE_ZED_TIME_SCALE);
    DispatchKeyValue(ent, "acceleration", "2.0");
    DispatchKeyValue(ent, "minBlendRate", "1.0");
    DispatchKeyValue(ent, "blendDeltaMultiplier", "2.0");
    DispatchSpawn(ent);
    AcceptEntityInput(ent, "Start");

    g_iRS_PrideZedTimeRef = EntIndexToEntRef(ent);
    g_bRS_PrideZedTimeActive = true;
}

void RS_Pride_StopZedTime()
{
    g_bRS_PrideZedTimeActive = false;

    int ent = EntRefToEntIndex(g_iRS_PrideZedTimeRef);
    if (ent == INVALID_ENT_REFERENCE)
    {
        g_iRS_PrideZedTimeRef = INVALID_ENT_REFERENCE;
        g_bRS_PrideZedTimeKillPending = false;
        g_fRS_PrideZedTimeEnd = 0.0;
        return;
    }

    // Reset으로 즉시 1.0에 되돌리고, 같은 프레임에 지우면 느린 속도가 고정될 수 있다.
    AcceptEntityInput(ent, "Reset");
    g_bRS_PrideZedTimeKillPending = true;
    g_fRS_PrideZedTimeEnd = GetEngineTime() + 0.1;
}

void RS_Pride_PlayElectrocuteVisual(int client, int target)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || target < 1 || target > MaxClients || !IsClientInGame(target))
    {
        return;
    }

    float effectPos[3];
    GetClientAbsOrigin(target, effectPos);
    effectPos[2] += 40.0;
    RS_Pride_CreateParticle(
        RS_PRIDE_ELECTROCUTE_PARTICLE,
        effectPos,
        RS_PRIDE_ELECTROCUTE_DURATION
    );
    RS_Pride_CreateElectrocuteLight(target);

    for (int axis = 0; axis < 3; axis++)
        trsPos[client][axis] = effectPos[axis];
    CreateLaserEffect(client, 135, 206, 235, 255, 2.0, 0.15, 2);
    CreateLaserEffect(client, 135, 206, 235, 255, 0.5, 0.15, 2);
}

void RS_Pride_PlayElectrocuteCastSound(int target)
{
    if (target < 1 || target > MaxClients || !IsClientInGame(target))
        return;

    int readySounds[sizeof(g_sRS_PrideElectrocuteSounds)];
    int readySoundCount = 0;
    for (int i = 0; i < sizeof(g_sRS_PrideElectrocuteSounds); i++)
    {
        if (g_bRS_PrideElectrocuteSoundReady[i])
            readySounds[readySoundCount++] = i;
    }

    if (readySoundCount == 0)
    {
        LogError("[RS] 감전 사운드 재생을 건너뜀: 맵 시작 시 precache에 실패했습니다.");
        return;
    }

    float origin[3];
    GetClientAbsOrigin(target, origin);
    origin[2] += 40.0;

    int soundIndex = readySounds[GetRandomInt(0, readySoundCount - 1)];
    EmitSoundToAll(
        g_sRS_PrideElectrocuteSounds[soundIndex],
        SOUND_FROM_WORLD,
        SNDCHAN_AUTO,
        SNDLEVEL_NONE,
        SND_NOFLAGS,
        SNDVOL_NORMAL,
        SNDPITCH_NORMAL,
        -1,
        origin
    );
}

void RS_Pride_StartElectrocuteEffect(int client, int target)
{
    if (g_hRS_PrideElectrocuteEffect[client] != INVALID_HANDLE)
        KillTimer(g_hRS_PrideElectrocuteEffect[client]);

    g_iRS_PrideElectrocuteTargetRef[client] = EntIndexToEntRef(target);
    g_fRS_PrideElectrocuteEffectEndTime[client] =
        GetGameTime() + RS_PRIDE_ELECTROCUTE_DURATION;

    RS_Pride_PlayElectrocuteVisual(client, target);
    g_hRS_PrideElectrocuteEffect[client] = CreateTimer(
        RS_PRIDE_ELECTROCUTE_TICK,
        RS_Pride_ElectrocuteEffectTimer,
        GetClientUserId(client),
        TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
    );
}

void RS_Pride_CreateElectrocuteLight(int target)
{
    if (target < 1 || target > MaxClients || !IsClientInGame(target))
        return;

    int light = CreateEntityByName("light_dynamic");
    if (light == -1)
    {
        LogError("[RS] 감전 효과 조명을 생성하지 못했습니다. target=%d", target);
        return;
    }

    DispatchKeyValue(light, "_light", RS_PRIDE_ELECTROCUTE_LIGHT_COLOR);
    DispatchKeyValue(light, "brightness", "3");
    DispatchKeyValue(light, "style", "6");
    DispatchKeyValueFloat(light, "spotlight_radius", 32.0);
    DispatchKeyValueFloat(light, "distance", RS_PRIDE_LIGHTNING_LIGHT_RANGE);
    DispatchSpawn(light);
    ActivateEntity(light);

    SetVariantString("!activator");
    AcceptEntityInput(light, "SetParent", target, light, 0);

    float localOffset[3] = {0.0, 0.0, 40.0};
    TeleportEntity(light, localOffset, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(light, "TurnOn");

    CreateTimer(
        RS_PRIDE_ELECTROCUTE_DURATION,
        RS_Pride_RemoveEntityTimer,
        EntIndexToEntRef(light),
        TIMER_FLAG_NO_MAPCHANGE
    );
}

void RS_Pride_DrawElectrocuteEffect(int client)
{
    int target = EntRefToEntIndex(g_iRS_PrideElectrocuteTargetRef[client]);
    if (target == INVALID_ENT_REFERENCE || target < 1 || target > MaxClients
        || !IsClientInGame(target))
    {
        return;
    }

    GetClientAbsOrigin(target, trsPos[client]);
    trsPos[client][2] += 40.0;
    CreateLaserEffect(client, 255, 0, 0, 255, 2.0, 0.15, 2);
    CreateLaserEffect(client, 255, 0, 0, 255, 0.5, 0.15, 2);
}

public Action RS_Pride_ElectrocuteEffectTimer(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients)
        return Plugin_Stop;

    if (g_hRS_PrideElectrocuteEffect[client] != timer)
        return Plugin_Stop;

    int target = EntRefToEntIndex(g_iRS_PrideElectrocuteTargetRef[client]);
    if (target == INVALID_ENT_REFERENCE || target < 1 || target > MaxClients
        || !IsClientInGame(target)
        || GetGameTime() >= g_fRS_PrideElectrocuteEffectEndTime[client])
    {
        g_hRS_PrideElectrocuteEffect[client] = INVALID_HANDLE;
        g_iRS_PrideElectrocuteTargetRef[client] = INVALID_ENT_REFERENCE;
        return Plugin_Stop;
    }

    RS_Pride_DrawElectrocuteEffect(client);
    return Plugin_Continue;
}

// ------------------------------------------------------------
// 번개검 각성의 원거리 전기
//
// 조준선에 걸린 감염자 1명에게만 피해를 적용하고,
// 발사 방향을 따라 전기 줄기와 착탄 아크를 표시한다.
// ------------------------------------------------------------

void RS_Pride_OnLightningSwordFire(int client)
{
    if (!RS_Pride_IsValidSurvivor(client))
        return;

    if (!g_bRS_PrideLightningAwakening[client])
        return;

    if (SM2_LSLv[client] < 30)
        return;

    float now = GetGameTime();

    if (now < g_fRS_PrideLightningNextTime[client])
        return;

    if (!RS_SwordMaster_AttackerHoldsMelee(client))
        return;

    float startPos[3];
    float eyeAngles[3];
    float endPos[3];
    GetClientEyePosition(client, startPos);
    GetClientEyeAngles(client, eyeAngles);
    float direction[3];
    GetAngleVectors(eyeAngles, direction, NULL_VECTOR, NULL_VECTOR);
    endPos[0] = startPos[0] + direction[0] * RS_PRIDE_LIGHTNING_RANGE;
    endPos[1] = startPos[1] + direction[1] * RS_PRIDE_LIGHTNING_RANGE;
    endPos[2] = startPos[2] + direction[2] * RS_PRIDE_LIGHTNING_RANGE;

    Handle trace = TR_TraceRayFilterEx(
        startPos,
        eyeAngles,
        MASK_SHOT,
        RayType_Infinite,
        TraceRayFilter_PowerEnhance,
        client
    );

    if (trace == INVALID_HANDLE)
        return;

    int target = -1;
    if (TR_DidHit(trace))
    {
        TR_GetEndPosition(endPos, trace);
        target = TR_GetEntityIndex(trace);
    }

    CloseHandle(trace);

    float distance = GetVectorDistance(startPos, endPos);
    if (distance > RS_PRIDE_LIGHTNING_RANGE || distance <= 0.0)
    {
        endPos[0] = startPos[0] + direction[0] * RS_PRIDE_LIGHTNING_RANGE;
        endPos[1] = startPos[1] + direction[1] * RS_PRIDE_LIGHTNING_RANGE;
        endPos[2] = startPos[2] + direction[2] * RS_PRIDE_LIGHTNING_RANGE;
        target = -1;
    }

    float cooldown = RS_Rebirth_ModifyCooldown(client, RS_PRIDE_LIGHTNING_COOLDOWN);
    g_fRS_PrideLightningNextTime[client] = now + cooldown;

    if (!RS_Pride_BreakGlass(target, client))
    {
        if (RS_Pride_IsExplosiveProp(target))
        {
            IgniteEntity(target, 0.1);
            SDKHooks_TakeDamage(
                target,
                client,
                client,
                1000.0,
                DMG_ENERGYBEAM,
                -1,
                NULL_VECTOR,
                NULL_VECTOR
            );
        }
        else if (RS_SwordMaster_IsValidTarget(target))
        {
            bool killedByElectrocution = RS_Pride_TryElectrocute(client, target);

            if (!killedByElectrocution)
            {
                // 근접 타격과 따로 들어가는 전기. 피해는 근접 상한/2.5 + 대상별 각성 피해.
                int finalDamage = RS_Pride_GetAwakenedLightningDamage(target);
                if (finalDamage < 1)
                    finalDamage = 1;

                RS_SwordMaster_MarkSuppression(target, client);

                int weapon = GetEntDataEnt2(client, g_ActiveWeaponOffset);
                SDKHooks_TakeDamage(
                    target,
                    client,
                    client,
                    float(finalDamage),
                    DMG_CLUB | DMG_ENERGYBEAM,
                    weapon,
                    NULL_VECTOR,
                    NULL_VECTOR
                );
            }
        }
    }

    RS_Pride_CreateLightningEffect(client, endPos);
    EmitSoundToClient(client, SOUND_LIGHTNIG);
}

bool RS_Pride_BreakGlass(int entity, int attacker)
{
    if (entity <= MaxClients || !IsValidEntity(entity))
        return false;

    char classname[32];
    GetEntityClassname(entity, classname, sizeof(classname));

    if (StrEqual(classname, "func_breakable_surf", false))
    {
        AcceptEntityInput(entity, "Shatter", attacker, attacker);
        return true;
    }

    if (StrEqual(classname, "func_breakable", false)
        && HasEntProp(entity, Prop_Data, "m_Material")
        && GetEntProp(entity, Prop_Data, "m_Material") == 0)
    {
        AcceptEntityInput(entity, "Break", attacker, attacker);
        return true;
    }

    if (!StrEqual(classname, "prop_physics", false)
        && !StrEqual(classname, "prop_physics_multiplayer", false)
        && !StrEqual(classname, "prop_physics_override", false))
    {
        return false;
    }

    char modelName[PLATFORM_MAX_PATH];
    GetEntPropString(entity, Prop_Data, "m_ModelName", modelName, sizeof(modelName));
    if (StrContains(modelName, "glass", false) == -1
        && StrContains(modelName, "window", false) == -1)
    {
        return false;
    }

    SDKHooks_TakeDamage(
        entity,
        attacker,
        attacker,
        10000.0,
        DMG_ENERGYBEAM,
        -1,
        NULL_VECTOR,
        NULL_VECTOR
    );
    return true;
}

bool RS_Pride_IsExplosiveProp(int entity)
{
    if (entity <= MaxClients || !IsValidEntity(entity))
        return false;

    char classname[32];
    GetEntityClassname(entity, classname, sizeof(classname));

    if (!StrEqual(classname, "prop_physics", false) &&
        !StrEqual(classname, "prop_physics_multiplayer", false) &&
        !StrEqual(classname, "prop_physics_override", false))
    {
        return false;
    }

    char modelName[PLATFORM_MAX_PATH];
    GetEntPropString(entity, Prop_Data, "m_ModelName", modelName, sizeof(modelName));

    return (
        StrContains(modelName, "propanecanister001a.mdl", false) != -1 ||
        StrContains(modelName, "gascan001a.mdl", false) != -1 ||
        StrContains(modelName, "explosive_box001.mdl", false) != -1 ||
        StrContains(modelName, "firework", false) != -1 ||
        StrContains(modelName, "barrel_fuel.mdl", false) != -1
    );
}

void RS_Pride_CreateLightningEffect(int client, const float end[3])
{
    if (!IsClientInGame(client))
        return;

    float start[3];
    RS_Pride_GetAimBoltStart(client, start);
    RS_Pride_CreateParticle("electrical_arc_01_system", end, 0.6);
    RS_Pride_CreateLightningBeam(start, end);
    RS_Pride_CreateLightningImpactLight(end);
}

void RS_Pride_CreateLightningImpactLight(const float pos[3])
{
    int light = CreateEntityByName("light_dynamic");
    if (light == -1)
    {
        LogError("[RS] 각성 번개검 착탄 조명을 생성하지 못했습니다.");
        return;
    }

    DispatchKeyValue(light, "_light", RS_PRIDE_LIGHTNING_LIGHT_COLOR);
    DispatchKeyValue(light, "brightness", "3");
    DispatchKeyValue(light, "style", "6");
    DispatchKeyValueFloat(light, "spotlight_radius", 32.0);
    DispatchKeyValueFloat(light, "distance", RS_PRIDE_LIGHTNING_LIGHT_RANGE);
    DispatchSpawn(light);
    ActivateEntity(light);
    TeleportEntity(light, pos, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(light, "TurnOn");

    CreateTimer(
        0.6,
        RS_Pride_RemoveEntityTimer,
        EntIndexToEntRef(light),
        TIMER_FLAG_NO_MAPCHANGE
    );
}

// 시작점은 1인칭 오른손 손잡이다. 뼈 방향은 쓰지 않고, 조준 착탄점을 바라보게 둔다.
void RS_Pride_GetAimBoltStart(int client, float start[3])
{
    float eye[3];
    float angles[3];
    GetClientEyePosition(client, eye);
    GetClientEyeAngles(client, angles);

    int viewmodel = GetEntPropEnt(client, Prop_Send, "m_hViewModel");
    if (viewmodel > MaxClients && IsValidEntity(viewmodel))
    {
        int index = LookupAttachment(viewmodel, "ValveBiped.Bip01_R_Hand");
        if (index > 0)
        {
            float handAngles[3];
            GetAttachment(viewmodel, index, start, handAngles);
            if (GetVectorDistance(eye, start) <= 72.0)
                return;
        }
    }

    float aimDirection[3];
    float right[3];
    float up[3];
    GetAngleVectors(angles, aimDirection, right, up);
    start[0] = eye[0] + aimDirection[0] * 18.0 + right[0] * 8.0 - up[0] * 10.0;
    start[1] = eye[1] + aimDirection[1] * 18.0 + right[1] * 8.0 - up[1] * 10.0;
    start[2] = eye[2] + aimDirection[2] * 18.0 + right[2] * 8.0 - up[2] * 10.0;
}

void RS_Pride_CreateLightningBeam(const float start[3], const float end[3])
{
    int target = CreateEntityByName("info_particle_target");
    if (target == -1)
        return;

    char targetName[64];
    Format(
        targetName,
        sizeof(targetName),
        "rs_pride_lightning_end_%d",
        EntIndexToEntRef(target)
    );
    DispatchKeyValue(target, "targetname", targetName);
    DispatchSpawn(target);
    ActivateEntity(target);
    TeleportEntity(target, end, NULL_VECTOR, NULL_VECTOR);

    int particle = CreateEntityByName("info_particle_system");
    if (particle == -1)
    {
        AcceptEntityInput(target, "Kill");
        return;
    }

    float direction[3];
    float angles[3];
    SubtractVectors(end, start, direction);
    GetVectorAngles(direction, angles);

    DispatchKeyValue(particle, "effect_name", "st_elmos_fire");
    DispatchKeyValue(particle, "cpoint1", targetName);
    DispatchSpawn(particle);
    ActivateEntity(particle);
    TeleportEntity(particle, start, angles, NULL_VECTOR);
    AcceptEntityInput(particle, "Start");

    CreateTimer(
        0.6,
        RS_Pride_RemoveEntityTimer,
        EntIndexToEntRef(particle),
        TIMER_FLAG_NO_MAPCHANGE
    );
    CreateTimer(
        0.6,
        RS_Pride_RemoveEntityTimer,
        EntIndexToEntRef(target),
        TIMER_FLAG_NO_MAPCHANGE
    );
}

void RS_Pride_CreateParticle(const char[] particleName, const float pos[3], float duration)
{
    int ent = CreateEntityByName("info_particle_system");

    if (ent == -1)
        return;

    DispatchKeyValue(ent, "effect_name", particleName);
    DispatchSpawn(ent);
    ActivateEntity(ent);
    TeleportEntity(ent, pos, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(ent, "Start");

    CreateTimer(
        duration,
        RS_Pride_RemoveEntityTimer,
        EntIndexToEntRef(ent),
        TIMER_FLAG_NO_MAPCHANGE
    );
}

public Action RS_Pride_RemoveEntityTimer(Handle timer, any ref)
{
    int ent = EntRefToEntIndex(ref);

    if (ent != INVALID_ENT_REFERENCE && ent > MaxClients && IsValidEntity(ent))
        AcceptEntityInput(ent, "Kill");

    return Plugin_Stop;
}

// ------------------------------------------------------------
// 외부 이벤트 연결
// ------------------------------------------------------------

void RS_Pride_OnPlayerHurt(int attacker, int victim, int damageLimit = -1)
{
    if (attacker < 1 || attacker > MaxClients)
        return;

    if (!RS_Pride_IsValidSurvivor(attacker))
        return;

    if (!g_bRS_PrideWeaponAwakening[attacker])
        return;

    if (!RS_Pride_IsMeleeWeapon(attacker))
        return;

    // 죽은 Tank를 대상으로 추가 처리를 하지 않도록 한다.
    if (!IsClientInGame(victim) || !IsPlayerAlive(victim))
        return;

    if (g_bRS_PrideWeaponAwakening[attacker])
        RS_Pride_ApplyWeaponAwakeningPlayer(attacker, victim, damageLimit);
}

void RS_Pride_OnCommonHurt(int attacker, int infected)
{
    if (attacker < 1 || attacker > MaxClients)
        return;

    if (!RS_Pride_IsValidSurvivor(attacker))
        return;

    if (!RS_Pride_IsMeleeWeapon(attacker))
        return;

    if (g_bRS_PrideWeaponAwakening[attacker])
        RS_Pride_ApplyWeaponAwakeningCommon(attacker, infected);
}

void RS_Pride_OnPlayerDeath(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    RS_Pride_ClearEnergy(client);

    if (g_bRS_PrideSelfRecovery[client])
    {
        g_bRS_PrideSelfRecovery[client] = false;
        g_iRS_PrideSelfRecoveryTicks[client] = 0;

        if (g_hRS_PrideSelfRecovery[client] != INVALID_HANDLE)
        {
            KillTimer(g_hRS_PrideSelfRecovery[client]);
            g_hRS_PrideSelfRecovery[client] = INVALID_HANDLE;
        }
    }

    if (g_bRS_PrideWeaponAwakening[client])
    {
        g_bRS_PrideWeaponAwakening[client] = false;

        if (g_hRS_PrideWeaponEnd[client] != INVALID_HANDLE)
        {
            KillTimer(g_hRS_PrideWeaponEnd[client]);
            g_hRS_PrideWeaponEnd[client] = INVALID_HANDLE;
        }
    }

    if (g_bRS_PrideCriticalSpeed[client])
    {
        g_bRS_PrideCriticalSpeed[client] = false;

        if (g_hRS_PrideCriticalEnd[client] != INVALID_HANDLE)
        {
            KillTimer(g_hRS_PrideCriticalEnd[client]);
            g_hRS_PrideCriticalEnd[client] = INVALID_HANDLE;
        }
    }

    RS_Pride_EndLightningAwakening(client);
}
