#if defined _RS_DIFFICULTY_INCLUDED
    #endinput
#endif
#define _RS_DIFFICULTY_INCLUDED

#define RS_DIFFICULTY_RETRY_INTERVAL 1.0
#define RS_DIFFICULTY_MAX_PREPARE_ATTEMPTS 30
#define RS_TANK_BASE_HEALTH 56789
#define RS_TANK_HEALTH_BASE_PLAYERS 6
#define RS_TANK_HEALTH_PER_EXTRA_PLAYER 12345
// ============================================================
// 근접 무기 피해량 제한 변수
//소드마스터 직업군이면 전용 피해를 적용함
#define RS_SPECIAL_MELEE_DAMAGE_CAP 1577
#define RS_SPECIAL_MELEE_DAMAGE_CAP_NON_TANK 788
#define RS_PRIDE_LIGHTNING_CAP_DIVISOR 2.5
// 각성 번개검: 근접 상한 1577 / 2.5 에 더하는 대상별 피해
#define RS_PRIDE_LIGHTNING_DAMAGE_COMMON  100
#define RS_PRIDE_LIGHTNING_DAMAGE_SPECIAL 200
#define RS_PRIDE_LIGHTNING_DAMAGE_TANK    500
//아닌 경우 해당 피해량을 사용함
#define RS_OTHER_MELEE_DAMAGE_CAP 788
#define RS_OTHER_MELEE_DAMAGE_CAP_NON_TANK 394

int RS_Difficulty_GetSpecialMeleeDamageCap(int attacker, int victim)
{
    bool isTank = victim >= 1 && victim <= MaxClients
        && IsClientInGame(victim)
        && GetEntProp(victim, Prop_Send, "m_zombieClass") == ZC_TANK;

    int cap;
    if (RS_Pride_IsSwordMaster(attacker))
    {
        cap = isTank
            ? RS_SPECIAL_MELEE_DAMAGE_CAP
            : RS_SPECIAL_MELEE_DAMAGE_CAP_NON_TANK;
    }
    else
    {
        cap = isTank
            ? RS_OTHER_MELEE_DAMAGE_CAP
            : RS_OTHER_MELEE_DAMAGE_CAP_NON_TANK;
    }

    return cap;
}

int RS_Difficulty_GetSpecialMeleeDamageCapWithBonuses(
    int attacker,
    int victim,
    float baseDamage
)
{
    return RS_Difficulty_GetSpecialMeleeDamageCap(attacker, victim)
        + RS_Pride_GetSpecialMeleeDamageCapBonus(attacker)
        + RS_Pride_GetSwordMasterMeleeDamageBonus(attacker, baseDamage);
}


// ============================================================
// RS_Difficulty.inc
// RPG 서버 난이도 시스템
//
// 기준:
// EASY     : 평균 환생 0 ~ 9       x1.00
// NORMAL   : 평균 환생 10 ~ 24     x1.10
// ADVANCED : 평균 환생 25 ~ 49     x1.20
// EXPERT   : 평균 환생 50 ~ 74     x1.30
// MASTER   : 평균 환생 75 ~ 100    x1.40
// ULTIMA   : 환생 100인 플레이어 5명 이상 x1.75
//
// 난이도는 맵당 1회 확정.
// 확정 이후에는 다음 맵까지 변경하지 않음.
//
// 중요:
// reincarnation[client]는 메인 RPG_SHOP_Su_In.sp에
// 이미 선언되어 있다고 가정한다.
// ============================================================


// ------------------------------------------------------------
// 난이도 ID
// ------------------------------------------------------------
enum
{
    RS_DIFF_EASY = 0,
    RS_DIFF_NORMAL,
    RS_DIFF_ADVANCED,
    RS_DIFF_EXPERT,
    RS_DIFF_MASTER,
    RS_DIFF_ULTIMA
};


// ------------------------------------------------------------
// 서버 난이도 상태
// ------------------------------------------------------------
bool g_RS_DifficultyReady = false;

int g_RS_Difficulty = RS_DIFF_EASY;

float g_RS_DifficultyMultiplier = 1.0;

int g_RS_TotalReincarnation = 0;
int g_RS_ReincarnationPlayerCount = 0;
int g_RS_AverageReincarnation = 0;

int g_RS_UltimaPlayerCount = 0;
int g_RS_DifficultyPrepareAttempts = 0;

bool g_RS_DifficultyDamageHooked[MAXPLAYERS + 1];
float g_RS_DifficultyAppliedHealthMultiplier[MAXPLAYERS + 1];
float g_RS_MeleeDamageBeforeHurt[MAXPLAYERS + 1];
float g_RS_MeleeDamageCaptureTime[MAXPLAYERS + 1];
int g_RS_MeleeDamageAttacker[MAXPLAYERS + 1];
// 피해 적용 전에 찍는다. 막타 이후에는 체력이 이미 0이라 사후 판정으로 구분할 수 없다.
bool g_bRS_TankDeathAnimHit[MAXPLAYERS + 1];
bool g_RS_ClientFrozen[MAXPLAYERS + 1];
MoveType g_RS_PreviousMoveType[MAXPLAYERS + 1];


// ------------------------------------------------------------
// SAFE ROOM Door
// ------------------------------------------------------------
int g_RS_SafeRoomDoor = -1;

bool g_RS_DoorLocked = false;
bool g_RS_RecalculateOnRestart = false;

Handle g_RS_DifficultyTimer = null;
Handle g_RS_DifficultyHintTimer = null;


// ------------------------------------------------------------
// 초기화
// ------------------------------------------------------------
void RS_Difficulty_OnPluginStart()
{
    RS_Difficulty_Reset();
    g_RS_DifficultyTimer = null;
    g_RS_DifficultyHintTimer = null;

    for (int client = 1; client <= MaxClients; client++)
    {
        g_RS_DifficultyDamageHooked[client] = false;
        g_RS_DifficultyAppliedHealthMultiplier[client] = 1.0;
        g_RS_MeleeDamageBeforeHurt[client] = 0.0;
        g_RS_MeleeDamageCaptureTime[client] = 0.0;
        g_RS_MeleeDamageAttacker[client] = 0;
        g_bRS_TankDeathAnimHit[client] = false;
        g_RS_ClientFrozen[client] = false;

        if (IsClientInGame(client))
        {
            SDKHook(client, SDKHook_OnTakeDamage, RS_Difficulty_OnTakeDamage);
            SDKHook(client, SDKHook_OnTakeDamagePost, RS_SwordMaster_OnPlayerTakeDamagePost);
            g_RS_DifficultyDamageHooked[client] = true;
            RS_Difficulty_FreezeClient(client);
        }
    }

    HookEvent("round_start", RS_Difficulty_Event_RoundStart, EventHookMode_PostNoCopy);
    HookEvent("mission_lost", RS_Difficulty_Event_MissionLost, EventHookMode_PostNoCopy);
    HookEvent("player_spawn", RS_Difficulty_Event_PlayerSpawn, EventHookMode_Post);
}


// ------------------------------------------------------------
// 맵 시작
// ------------------------------------------------------------
void RS_Difficulty_OnMapStart()
{
    RS_Difficulty_Reset();
    RS_Difficulty_FreezeAll();

    RS_Difficulty_SchedulePrepare(1.5);
}


// ------------------------------------------------------------
// 맵 종료
// ------------------------------------------------------------
void RS_Difficulty_OnMapEnd()
{
    RS_Difficulty_UnfreezeAll();

    if (g_RS_DifficultyHintTimer != null)
    {
        delete g_RS_DifficultyHintTimer;
        g_RS_DifficultyHintTimer = null;
    }

    if (g_RS_DifficultyTimer != null)
    {
        delete g_RS_DifficultyTimer;
        g_RS_DifficultyTimer = null;
    }

    g_RS_SafeRoomDoor = -1;
    g_RS_DoorLocked = false;

    g_RS_DifficultyReady = false;
    g_RS_DifficultyPrepareAttempts = 0;
    g_RS_RecalculateOnRestart = false;
}


void RS_Difficulty_SchedulePrepare(float delay)
{
    if (g_RS_DifficultyReady || g_RS_DifficultyTimer != null)
        return;

    g_RS_DifficultyTimer = CreateTimer(
        delay,
        RS_Difficulty_Timer_Prepare,
        _,
        TIMER_FLAG_NO_MAPCHANGE
    );
}


bool RS_Difficulty_AreSurvivorDataReady()
{
    bool foundSurvivor = false;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || GetClientTeam(client) != 2)
            continue;

        foundSurvivor = true;

        if (!IsFakeClient(client) && !g_bRPGDataLoaded[client])
            return false;
    }

    return foundSurvivor;
}


bool RS_Difficulty_RetryUntilSurvivorDataReady()
{
    if (RS_Difficulty_AreSurvivorDataReady()
        || g_RS_DifficultyPrepareAttempts >= RS_DIFFICULTY_MAX_PREPARE_ATTEMPTS)
    {
        return false;
    }

    g_RS_DifficultyPrepareAttempts++;
    RS_Difficulty_SchedulePrepare(RS_DIFFICULTY_RETRY_INTERVAL);
    return true;
}


// ------------------------------------------------------------
// 전체 상태 초기화
// ------------------------------------------------------------
void RS_Difficulty_Reset()
{
    g_RS_DifficultyReady = false;
    g_RS_DifficultyPrepareAttempts = 0;

    g_RS_Difficulty = RS_DIFF_EASY;

    g_RS_DifficultyMultiplier = 1.0;

    g_RS_TotalReincarnation = 0;
    g_RS_ReincarnationPlayerCount = 0;
    g_RS_AverageReincarnation = 0;

    g_RS_UltimaPlayerCount = 0;

    g_RS_SafeRoomDoor = -1;
    g_RS_DoorLocked = false;
    g_RS_RecalculateOnRestart = false;
}


// ============================================================
// SAFE ROOM 준비
// ============================================================

Action RS_Difficulty_Timer_Prepare(Handle timer)
{
    g_RS_DifficultyTimer = null;

    if (g_RS_DifficultyReady)
        return Plugin_Stop;

    if (g_RS_SafeRoomDoor == -1 || !IsValidEntity(g_RS_SafeRoomDoor))
        RS_Difficulty_FindSafeRoomDoor();

    // Door를 찾았다면 잠금
    if (g_RS_SafeRoomDoor != -1 && !g_RS_DoorLocked)
    {
        RS_Difficulty_LockDoor(g_RS_SafeRoomDoor);
    }

    if (RS_Difficulty_RetryUntilSurvivorDataReady())
        return Plugin_Stop;

    // 약간의 여유를 두고 최종 계산
    g_RS_DifficultyTimer = CreateTimer(
        1.0,
        RS_Difficulty_Timer_Calculate,
        _,
        TIMER_FLAG_NO_MAPCHANGE
    );

    return Plugin_Stop;
}


// ============================================================
// 난이도 계산
// ============================================================

Action RS_Difficulty_Timer_Calculate(Handle timer)
{
    g_RS_DifficultyTimer = null;

    if (g_RS_DifficultyReady)
        return Plugin_Stop;

    if (RS_Difficulty_RetryUntilSurvivorDataReady())
        return Plugin_Stop;

    RS_Difficulty_Calculate();

    return Plugin_Stop;
}


// ------------------------------------------------------------
// 난이도 계산
// ------------------------------------------------------------
void RS_Difficulty_Calculate()
{
    g_RS_TotalReincarnation = 0;
    g_RS_ReincarnationPlayerCount = 0;
    g_RS_AverageReincarnation = 0;
    g_RS_UltimaPlayerCount = 0;


    // --------------------------------------------------------
    // 모든 생존자 조사
    // --------------------------------------------------------
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client))
            continue;

        if (IsFakeClient(client))
            continue;

        // 관전자 제외
        if (GetClientTeam(client) != 2)
            continue;

        int reinc = reincarnation[client];

        if (reinc < 0)
            reinc = 0;

        if (reinc > 100)
            reinc = 100;

        g_RS_TotalReincarnation += reinc;
        g_RS_ReincarnationPlayerCount++;


        // ----------------------------------------------------
        // ULTIMA 조건
        //
        // 환생 100인 플레이어가 5명 이상
        // ----------------------------------------------------
        if (reinc >= 100)
        {
            g_RS_UltimaPlayerCount++;
        }
    }


    // --------------------------------------------------------
    // 플레이어가 없을 경우
    // --------------------------------------------------------
    if (g_RS_ReincarnationPlayerCount <= 0)
    {
        g_RS_AverageReincarnation = 0;
        g_RS_Difficulty = RS_DIFF_EASY;
        g_RS_DifficultyMultiplier = 1.0;

        RS_Difficulty_Finalize();
        return;
    }


    // --------------------------------------------------------
    // 평균 환생
    // --------------------------------------------------------
    g_RS_AverageReincarnation =
        RoundToNearest(
            float(g_RS_TotalReincarnation)
            / float(g_RS_ReincarnationPlayerCount)
        );


    // --------------------------------------------------------
    // 난이도 결정
    // --------------------------------------------------------

    // ULTIMA가 가장 먼저 검사되어야 한다.
    if (g_RS_UltimaPlayerCount >= 5)
    {
        g_RS_Difficulty = RS_DIFF_ULTIMA;
        g_RS_DifficultyMultiplier = 1.75;
    }
    else if (g_RS_AverageReincarnation >= 75)
    {
        g_RS_Difficulty = RS_DIFF_MASTER;
        g_RS_DifficultyMultiplier = 1.40;
    }
    else if (g_RS_AverageReincarnation >= 50)
    {
        g_RS_Difficulty = RS_DIFF_EXPERT;
        g_RS_DifficultyMultiplier = 1.30;
    }
    else if (g_RS_AverageReincarnation >= 25)
    {
        g_RS_Difficulty = RS_DIFF_ADVANCED;
        g_RS_DifficultyMultiplier = 1.20;
    }
    else if (g_RS_AverageReincarnation >= 10)
    {
        g_RS_Difficulty = RS_DIFF_NORMAL;
        g_RS_DifficultyMultiplier = 1.10;
    }
    else
    {
        g_RS_Difficulty = RS_DIFF_EASY;
        g_RS_DifficultyMultiplier = 1.00;
    }


    // --------------------------------------------------------
    // 최종 확정
    // --------------------------------------------------------
    RS_Difficulty_Finalize();
}


// ============================================================
// 난이도 확정
// ============================================================

void RS_Difficulty_Finalize()
{
    // 한번 확정되면 이 맵에서는 절대로 다시 계산하지 않는다.
    g_RS_DifficultyReady = true;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client) && GetClientTeam(client) == 3 && IsPlayerAlive(client))
        {
            RS_Difficulty_ApplySpecialHealth(client);
        }
    }

    RS_Difficulty_UnfreezeAll();


    // --------------------------------------------------------
    // 난이도 정보 출력
    // --------------------------------------------------------
    char difficultyName[32];
    RS_Difficulty_GetName(
        g_RS_Difficulty,
        difficultyName,
        sizeof(difficultyName)
    );


    PrintToChatAll(
        "\x04[RS] \x01이번 맵의 난이도가 \x03%s\x01로 결정되었습니다.",
        difficultyName
    );

    PrintToChatAll(
        "\x04[RS] \x01평균 환생: \x05%d\x01 / 환생 100 플레이어: \x05%d명",
        g_RS_AverageReincarnation,
        g_RS_UltimaPlayerCount
    );

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client) && !IsFakeClient(client)
            && GetClientTeam(client) == 2 && reincarnation[client] >= 10)
        {
            float specialDamageMultiplier =
                RS_Difficulty_GetReincarnationDamageMultiplier(reincarnation[client], true);
            float commonDamageMultiplier =
                RS_Difficulty_GetReincarnationDamageMultiplier(reincarnation[client], false);

            PrintToChat(client, "\x04[RS] \x03환생 %d 패널티: 특수 좀비 피해 x%.2f, 일반 좀비 피해 x%.2f.",
                reincarnation[client], specialDamageMultiplier, commonDamageMultiplier);
        }
    }


    // --------------------------------------------------------
    // 효과 설명
    // --------------------------------------------------------
    PrintToChatAll(
        "\x04[RS] \x01특수 좀비 체력 / 공격 피해 / 보상 배율: \x03x%.2f",
        g_RS_DifficultyMultiplier
    );


    // --------------------------------------------------------
    // 난이도별 추가 설명
    // --------------------------------------------------------
    switch (g_RS_Difficulty)
    {
        case RS_DIFF_EASY:
        {
            PrintToChatAll(
                "\x04[RS] \x01기본 난이도입니다."
            );
        }

        case RS_DIFF_NORMAL:
        {
            PrintToChatAll(
                "\x04[RS] \x01난이도와 보상이 10%% 증가합니다."
            );
        }

        case RS_DIFF_ADVANCED:
        {
            PrintToChatAll(
                "\x04[RS] \x01난이도와 보상이 20%% 증가합니다."
            );
        }

        case RS_DIFF_EXPERT:
        {
            PrintToChatAll(
                "\x04[RS] \x01난이도와 보상이 30%% 증가합니다."
            );
        }

        case RS_DIFF_MASTER:
        {
            PrintToChatAll(
                "\x04[RS] \x01난이도와 보상이 40%% 증가합니다."
            );
        }

        case RS_DIFF_ULTIMA:
        {
            PrintToChatAll(
                "\x04[RS] \x01난이도와 보상이 75%% 증가합니다."
            );
        }
    }


    // --------------------------------------------------------
    // 난이도 확정 후 SAFE ROOM Door 개방
    // --------------------------------------------------------
    RS_Difficulty_OpenSafeRoomDoor();
}


// ============================================================
// 난이도 이름
// ============================================================

void RS_Difficulty_GetName(
    int difficulty,
    char[] buffer,
    int maxlen
)
{
    switch (difficulty)
    {
        case RS_DIFF_EASY:
        {
            strcopy(buffer, maxlen, "EASY");
        }

        case RS_DIFF_NORMAL:
        {
            strcopy(buffer, maxlen, "NORMAL");
        }

        case RS_DIFF_ADVANCED:
        {
            strcopy(buffer, maxlen, "ADVANCED");
        }

        case RS_DIFF_EXPERT:
        {
            strcopy(buffer, maxlen, "EXPERT");
        }

        case RS_DIFF_MASTER:
        {
            strcopy(buffer, maxlen, "MASTER");
        }

        case RS_DIFF_ULTIMA:
        {
            strcopy(buffer, maxlen, "ULTIMA");
        }

        default:
        {
            strcopy(buffer, maxlen, "EASY");
        }
    }
}


// ============================================================
// 외부에서 사용하는 난이도 정보
// ============================================================

stock bool RS_Difficulty_IsReady()
{
    return g_RS_DifficultyReady;
}


stock int RS_Difficulty_Get()
{
    return g_RS_Difficulty;
}


stock float RS_Difficulty_GetMultiplier()
{
    return g_RS_DifficultyMultiplier;
}


stock int RS_Difficulty_GetAverageReincarnation()
{
    return g_RS_AverageReincarnation;
}


stock int RS_Difficulty_GetTotalReincarnation()
{
    return g_RS_TotalReincarnation;
}


stock int RS_Difficulty_GetUltimaPlayerCount()
{
    return g_RS_UltimaPlayerCount;
}


// ============================================================
// 특수 좀비 체력
// ============================================================

stock float RS_Difficulty_GetSpecialHealth(float baseHealth)
{
    if (!g_RS_DifficultyReady)
        return baseHealth;

    return baseHealth * g_RS_DifficultyMultiplier;
}


// ============================================================
// 특수 좀비 보상
// ============================================================

int RS_Difficulty_GetSpecialReward(int baseReward)
{
    if (!g_RS_DifficultyReady)
        return baseReward;

    return RoundToNearest(
        float(baseReward) * g_RS_DifficultyMultiplier
    );
}


int RS_Difficulty_GetPersonalReward(int client, int baseReward)
{
    return baseReward;
}


int RS_Difficulty_GetSpecialRewardForPlayer(int client, int baseReward)
{
    return RS_Difficulty_GetPersonalReward(
        client,
        RS_Difficulty_GetSpecialReward(baseReward)
    );
}


int RS_Difficulty_GetPersonalCoinReward(int client, int baseCoin)
{
    int reward = RS_Difficulty_GetPersonalReward(client, baseCoin);

    if (baseCoin > 0 && reward < 1)
        return 1;

    return reward;
}


int RS_Difficulty_GetSpecialCoinRewardForPlayer(int client, int baseCoin)
{
    int scaledCoin = RS_Difficulty_GetSpecialReward(baseCoin);
    return RS_Difficulty_GetPersonalCoinReward(client, scaledCoin);
}


// ============================================================
// 특수 좀비가 생존자에게 주는 피해량
//
// 예:
// EASY    x1.00
// NORMAL  x1.10
// ...
// ULTIMA  x1.75
// ============================================================

float RS_Difficulty_GetSpecialDamage(float baseDamage)
{
    if (!g_RS_DifficultyReady)
        return baseDamage;

    return baseDamage * g_RS_DifficultyMultiplier;
}


// ============================================================
// SAFE ROOM DOOR 탐색
// ============================================================

void RS_Difficulty_FindSafeRoomDoor()
{
    g_RS_SafeRoomDoor = -1;


    float center[3];
    int count = 0;

    center[0] = 0.0;
    center[1] = 0.0;
    center[2] = 0.0;


    // --------------------------------------------------------
    // 생존자들의 현재 위치 평균을 계산
    // --------------------------------------------------------
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client))
            continue;

        if (IsFakeClient(client))
            continue;

        if (GetClientTeam(client) != 2)
            continue;

        if (!IsPlayerAlive(client))
            continue;

        float pos[3];

        GetClientAbsOrigin(client, pos);

        center[0] += pos[0];
        center[1] += pos[1];
        center[2] += pos[2];

        count++;
    }


    if (count <= 0)
        return;


    center[0] /= float(count);
    center[1] /= float(count);
    center[2] /= float(count);


    // --------------------------------------------------------
    // 평균 위치에서 가장 가까운 prop_door_rotating 탐색
    //
    // SAFE ROOM 시작 위치에서 가장 가까운 문을
    // 우선적으로 선택한다.
    // --------------------------------------------------------
    float bestDistance = 9999999.0;

    int entity = -1;

    while ((entity = FindEntityByClassname(
        entity,
        "prop_door_rotating"
    )) != -1)
    {
        float doorPos[3];

        GetEntPropVector(
            entity,
            Prop_Send,
            "m_vecOrigin",
            doorPos
        );


        float distance = GetVectorDistance(
            center,
            doorPos
        );


        // 너무 먼 문은 제외
        if (distance > 500.0)
            continue;


        if (distance < bestDistance)
        {
            bestDistance = distance;
            g_RS_SafeRoomDoor = entity;
        }
    }
}


// ============================================================
// SAFE ROOM Door 잠금
// ============================================================

void RS_Difficulty_LockDoor(int door)
{
    if (door <= MaxClients || !IsValidEntity(door))
        return;

    g_RS_DoorLocked = true;
    AcceptEntityInput(door, "Close");
    RS_Difficulty_SetDoorLocked(door, true);
}


void RS_Difficulty_SetDoorLocked(int door, bool locked)
{
    if (HasEntProp(door, Prop_Send, "m_bLocked"))
    {
        SetEntProp(door, Prop_Send, "m_bLocked", locked ? 1 : 0);
    }
    else if (HasEntProp(door, Prop_Data, "m_bLocked"))
    {
        SetEntProp(door, Prop_Data, "m_bLocked", locked ? 1 : 0);
    }
}


// ============================================================
// SAFE ROOM Door 개방
// ============================================================

void RS_Difficulty_OpenSafeRoomDoor()
{
    if (g_RS_SafeRoomDoor == -1)
        return;

    if (!IsValidEntity(g_RS_SafeRoomDoor))
    {
        g_RS_SafeRoomDoor = -1;
        g_RS_DoorLocked = false;
        return;
    }


    int door = g_RS_SafeRoomDoor;


    RS_Difficulty_SetDoorLocked(door, false);
    g_RS_DoorLocked = false;

    AcceptEntityInput(door, "Unlock");
    AcceptEntityInput(door, "Open");
}


// ============================================================
// Round Start / Mission Lost
// ============================================================

void RS_Difficulty_Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    if (g_RS_RecalculateOnRestart)
    {
        if (g_RS_DifficultyTimer != null)
        {
            delete g_RS_DifficultyTimer;
            g_RS_DifficultyTimer = null;
        }

        if (g_RS_DifficultyHintTimer != null)
        {
            delete g_RS_DifficultyHintTimer;
            g_RS_DifficultyHintTimer = null;
        }

        RS_Difficulty_Reset();
        g_RS_RecalculateOnRestart = false;
        RS_Difficulty_FreezeAll();
    }

    // 맵 단위 난이도이므로
    // 이미 결정되어 있으면 다시 계산하지 않는다.

    if (g_RS_DifficultyReady)
        return;


    RS_Difficulty_SchedulePrepare(1.5);
}


void RS_Difficulty_Event_MissionLost(Event event, const char[] name, bool dontBroadcast)
{
    g_RS_RecalculateOnRestart = true;
}


// ============================================================
// 디버그 / 관리자 확인용
// ============================================================

stock void RS_Difficulty_PrintStatus(int client)
{
    if (!IsClientInGame(client))
        return;


    char difficultyName[32];

    RS_Difficulty_GetName(
        g_RS_Difficulty,
        difficultyName,
        sizeof(difficultyName)
    );


    PrintToChat(
        client,
        "\x04[RS] \x01%s / 평균 환생 %d / 배율 x%.2f",
        difficultyName,
        g_RS_AverageReincarnation,
        g_RS_DifficultyMultiplier
    );


    PrintToChat(
        client,
        "\x04[RS] \x01전체 환생 %d / 환생 100 플레이어 %d명",
        g_RS_TotalReincarnation,
        g_RS_UltimaPlayerCount
    );
}


// ============================================================
// 실제 게임 적용: 특수 좀비 체력 / 공격 피해
// ============================================================

void RS_Difficulty_Event_PlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));

    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    if (!g_RS_DifficultyDamageHooked[client])
    {
        SDKHook(client, SDKHook_OnTakeDamage, RS_Difficulty_OnTakeDamage);
        SDKHook(client, SDKHook_OnTakeDamagePost, RS_SwordMaster_OnPlayerTakeDamagePost);
        g_RS_DifficultyDamageHooked[client] = true;
    }

    if (g_RS_DifficultyReady)
        RS_Difficulty_UnfreezeClient(client);
    else
        RS_Difficulty_FreezeClient(client);

    if (GetClientTeam(client) != 3)
        return;

    g_RS_MeleeDamageBeforeHurt[client] = 0.0;
    g_RS_MeleeDamageCaptureTime[client] = 0.0;
    g_RS_MeleeDamageAttacker[client] = 0;
    g_RS_DifficultyAppliedHealthMultiplier[client] = 1.0;

    if (g_RS_DifficultyReady)
    {
        RS_Difficulty_ApplySpecialHealth(client);
    }
}

// 난이도 결정 후 특수 좀비 체력 실시간 반영
void RS_Difficulty_ApplySpecialHealth(int client)
{
    if (!g_RS_DifficultyReady || client < 1 || client > MaxClients
        || !IsClientInGame(client) || !IsPlayerAlive(client)
        || GetClientTeam(client) != 3
        || !HasEntProp(client, Prop_Data, "m_iMaxHealth"))
    {
        return;
    }

    if (GetEntProp(client, Prop_Send, "m_zombieClass") == ZC_TANK)
    {
        int survivorCount;
        for (int survivor = 1; survivor <= MaxClients; survivor++)
        {
            if (IsClientInGame(survivor)
                && GetClientTeam(survivor) == TEAM_SURVIVOR)
            {
                survivorCount++;
            }
        }

        int extraPlayers = survivorCount - RS_TANK_HEALTH_BASE_PLAYERS;
        if (extraPlayers < 0)
            extraPlayers = 0;

        int tankHealth = RS_TANK_BASE_HEALTH
            + extraPlayers * RS_TANK_HEALTH_PER_EXTRA_PLAYER;
        SetEntProp(client, Prop_Data, "m_iMaxHealth", tankHealth);
        SetEntProp(client, Prop_Data, "m_iHealth", tankHealth);
        g_RS_DifficultyAppliedHealthMultiplier[client] = 1.0;
        return;
    }

    float previousMultiplier = g_RS_DifficultyAppliedHealthMultiplier[client];
    if (previousMultiplier <= 0.0)
        previousMultiplier = 1.0;

    int currentMaxHealth = GetEntProp(client, Prop_Data, "m_iMaxHealth");
    int currentHealth = GetClientHealth(client);
    if (currentMaxHealth <= 0 || currentHealth <= 0)
        return;

    int baseMaxHealth = RoundToNearest(float(currentMaxHealth) / previousMultiplier);
    int baseHealth = RoundToNearest(float(currentHealth) / previousMultiplier);
    int scaledMaxHealth = RoundToNearest(float(baseMaxHealth) * g_RS_DifficultyMultiplier);
    int scaledHealth = RoundToNearest(float(baseHealth) * g_RS_DifficultyMultiplier);

    if (scaledHealth > scaledMaxHealth)
        scaledHealth = scaledMaxHealth;

    SetEntProp(client, Prop_Data, "m_iMaxHealth", scaledMaxHealth);
    SetEntProp(client, Prop_Data, "m_iHealth", scaledHealth);
    g_RS_DifficultyAppliedHealthMultiplier[client] = g_RS_DifficultyMultiplier;
}

// 환생 수에 따른 받는 피해량 변수
float RS_Difficulty_GetReincarnationDamageMultiplier(int reincarnationCount, bool fromSpecialInfected)
{
    if (reincarnationCount < 10)
        return 1.0;

    //특수 좀비에게 피해를 입으면 최종적으로 얼마를 받는지 계산
    if (fromSpecialInfected)
    {
        if (reincarnationCount < 20) return 1.25; 
        if (reincarnationCount < 30) return 1.50;
        if (reincarnationCount < 40) return 1.75;
        if (reincarnationCount < 50) return 2.00;
        if (reincarnationCount < 60) return 2.25;
        if (reincarnationCount < 70) return 2.50;
        if (reincarnationCount < 80) return 2.75;
        if (reincarnationCount < 90) return 3.00;
        if (reincarnationCount < 100) return 3.25;
        return 3.50;
    }

    // 일반 좀비에게 피해를 입으면 최종적으로 얼마를 받는지 계산
    if (reincarnationCount < 20) return 1.00;
    if (reincarnationCount < 30) return 1.25;
    if (reincarnationCount < 40) return 1.50;
    if (reincarnationCount < 50) return 1.75;
    if (reincarnationCount < 60) return 2.00;
    if (reincarnationCount < 70) return 2.25;
    if (reincarnationCount < 80) return 2.50;
    if (reincarnationCount < 90) return 2.75;
    if (reincarnationCount < 100) return 3.00;
    return 3.25;
}


// Tank는 체력이 0이 되어도 사망 모션이 끝날 때까지 살아 있고, 그 사이 타격이 계속 들어온다.
#define RS_LIFE_ALIVE 0

bool RS_IsTankInDeathAnimation(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return false;

    if (GetClientTeam(client) != TEAM_INFECTED)
        return false;

    if (GetEntProp(client, Prop_Send, "m_zombieClass") != ZC_TANK)
        return false;

    if (GetEntProp(client, Prop_Send, "m_lifeState") != RS_LIFE_ALIVE)
        return true;

    return IsPlayerAlive(client) && GetClientHealth(client) <= 0;
}

bool RS_IsTankDeathAnimHit(int client)
{
    if (client < 1 || client > MaxClients)
        return false;

    return g_bRS_TankDeathAnimHit[client];
}

public Action RS_Difficulty_OnTakeDamage(
    int victim,
    int &attacker,
    int &inflictor,
    float &damage,
    int &damagetype
)
{
    if (victim >= 1 && victim <= MaxClients)
        g_bRS_TankDeathAnimHit[victim] = RS_IsTankInDeathAnimation(victim);

    if (RPG_IsBonusDamageActive(victim))
        return Plugin_Continue;

    if (victim >= 1 && victim <= MaxClients
        && IsClientInGame(victim) && GetClientTeam(victim) == TEAM_INFECTED)
    {
        // Clear an unconsumed capture before processing the next hit.
        g_RS_MeleeDamageBeforeHurt[victim] = 0.0;
        g_RS_MeleeDamageCaptureTime[victim] = 0.0;
        g_RS_MeleeDamageAttacker[victim] = 0;

        if (attacker >= 1 && attacker <= MaxClients
            && IsClientInGame(attacker) && GetClientTeam(attacker) == TEAM_SURVIVOR
            && damage > 0.0)
        {
            bool combatAnalysis = reincarnation[attacker] >= RS_REBIRTH_COMBAT_MIN_REBIRTH
                && RS_Rebirth_HasPerk(attacker, RS_REBIRTH_PERK_COMBAT_ANALYSIS);

            char weaponname[64];
            GetClientWeapon(attacker, weaponname, sizeof(weaponname));
            bool meleeHit = IsSurvivorMeleeHit(attacker, damagetype, weaponname);

            // 각성 번개검은 근접 판정으로 보고, 상한 2376/2.5 + 대상별 각성 피해를 그대로 쓴다.
            if (meleeHit && RS_Pride_IsAwakenedLightningBolt(attacker, damagetype))
            {
                damage = float(RS_Pride_GetAwakenedLightningDamage(victim));
                g_RS_MeleeDamageBeforeHurt[victim] = damage;
                g_RS_MeleeDamageCaptureTime[victim] = GetGameTime();
                g_RS_MeleeDamageAttacker[victim] = attacker;
                return Plugin_Changed;
            }

            if (meleeHit && !RS_SwordMaster_IsDamageSuppressed(victim, attacker))
            {
                float healthMultiplier = g_RS_DifficultyAppliedHealthMultiplier[victim];
                if (healthMultiplier <= 0.0)
                    healthMultiplier = 1.0;

                // Normalize melee damage so scaled Tank health cannot amplify each hit.
                damage /= healthMultiplier;
                float damageCap = float(RS_Difficulty_GetSpecialMeleeDamageCap(attacker, victim));
                if (damage > damageCap)
                    damage = damageCap;
                // Apply after the cap so a hit already sitting on the cap still gains 5%.
                if (combatAnalysis)
                    damage *= 1.05;
                g_RS_MeleeDamageBeforeHurt[victim] = damage;
                g_RS_MeleeDamageCaptureTime[victim] = GetGameTime();
                g_RS_MeleeDamageAttacker[victim] = attacker;
                return Plugin_Changed;
            }

            // Suppressed melee belongs to the lightning sword. Plugin_Continue
            // discards damage changes, so guns and skills must return Plugin_Changed.
            if (combatAnalysis && !meleeHit)
            {
                damage *= 1.05;
                return Plugin_Changed;
            }
        }

        return Plugin_Continue;
    }

    if (victim < 1 || victim > MaxClients
        || !IsClientInGame(victim) || GetClientTeam(victim) != 2
        || damage <= 0.0)
    {
        return Plugin_Continue;
    }

    bool bioShieldDamageReduction = WA1_BSActive[victim];
    if (bioShieldDamageReduction)
        damage *= 0.85;

    bool fromSpecialInfected = false;
    bool fromCommonInfected = false;

    if (attacker >= 1 && attacker <= MaxClients
        && IsClientInGame(attacker) && GetClientTeam(attacker) == 3)
    {
        fromSpecialInfected = true;
    }
    else if (RS_Difficulty_IsCommonInfectedEntity(attacker))
    {
        fromCommonInfected = true;
    }

    if (!fromSpecialInfected && !fromCommonInfected
        && RS_Difficulty_IsCommonInfectedEntity(inflictor))
    {
        fromCommonInfected = true;
    }

    if (!fromSpecialInfected && !fromCommonInfected)
        return bioShieldDamageReduction ? Plugin_Changed : Plugin_Continue;

    if (fromSpecialInfected && g_RS_DifficultyReady)
        damage = RS_Difficulty_GetSpecialDamage(damage);

    damage *= RS_Difficulty_GetReincarnationDamageMultiplier(
        reincarnation[victim],
        fromSpecialInfected
    );

    return Plugin_Changed;
}

float RS_Difficulty_ConsumeMeleeDamage(int victim, int attacker, float fallbackDamage)
{
    if (victim < 1 || victim > MaxClients)
        return fallbackDamage;

    bool isRecentHit = g_RS_MeleeDamageAttacker[victim] == attacker
        && GetGameTime() - g_RS_MeleeDamageCaptureTime[victim] <= 0.25;
    float damage = g_RS_MeleeDamageBeforeHurt[victim];
    g_RS_MeleeDamageBeforeHurt[victim] = 0.0;
    g_RS_MeleeDamageCaptureTime[victim] = 0.0;
    g_RS_MeleeDamageAttacker[victim] = 0;

    if (isRecentHit && damage > 0.0)
        return damage;

    return fallbackDamage;
}

bool RS_Difficulty_IsCommonInfectedEntity(int entity)
{
    if (entity <= MaxClients || !IsValidEntity(entity))
        return false;

    char classname[32];
    GetEntityClassname(entity, classname, sizeof(classname));
    return StrEqual(classname, "infected", false);
}


void RS_Difficulty_OnClientDisconnect(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    g_RS_MeleeDamageBeforeHurt[client] = 0.0;
    g_RS_MeleeDamageCaptureTime[client] = 0.0;
    g_RS_MeleeDamageAttacker[client] = 0;
    g_bRS_TankDeathAnimHit[client] = false;

    for (int target = 1; target <= MaxClients; target++)
    {
        if (g_RS_MeleeDamageAttacker[target] == client)
        {
            g_RS_MeleeDamageBeforeHurt[target] = 0.0;
            g_RS_MeleeDamageCaptureTime[target] = 0.0;
            g_RS_MeleeDamageAttacker[target] = 0;
        }
    }

    if (g_RS_DifficultyDamageHooked[client])
    {
        SDKUnhook(client, SDKHook_OnTakeDamage, RS_Difficulty_OnTakeDamage);
        g_RS_DifficultyDamageHooked[client] = false;
    }

    g_RS_ClientFrozen[client] = false;
    g_RS_DifficultyAppliedHealthMultiplier[client] = 1.0;
}


void RS_Difficulty_FreezeClient(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    if (!g_RS_ClientFrozen[client])
    {
        g_RS_PreviousMoveType[client] = GetEntityMoveType(client);
        g_RS_ClientFrozen[client] = true;
    }

    SetEntityMoveType(client, MOVETYPE_NONE);
    PrintHintText(client, "팀 평균 환생 수를 계산하고 있습니다.");

    if (g_RS_DifficultyHintTimer == null)
    {
        g_RS_DifficultyHintTimer = CreateTimer(
            1.0,
            RS_Difficulty_Timer_ShowPrepareHint,
            _,
            TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
        );
    }
}

Action RS_Difficulty_Timer_ShowPrepareHint(Handle timer)
{
    if (g_RS_DifficultyReady)
    {
        g_RS_DifficultyHintTimer = null;
        return Plugin_Stop;
    }

    bool foundFrozenClient = false;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!g_RS_ClientFrozen[client] || !IsClientInGame(client))
            continue;

        foundFrozenClient = true;
        PrintHintText(client, "팀 평균 환생 수를 계산하고 있습니다.");
    }

    if (!foundFrozenClient)
    {
        g_RS_DifficultyHintTimer = null;
        return Plugin_Stop;
    }

    return Plugin_Continue;
}


void RS_Difficulty_UnfreezeClient(int client)
{
    if (client < 1 || client > MaxClients || !g_RS_ClientFrozen[client])
        return;

    if (IsClientInGame(client))
    {
        SetEntityMoveType(client, g_RS_PreviousMoveType[client]);

        if (g_RS_DifficultyReady)
        {
            char difficultyName[32];
            RS_Difficulty_GetName(g_RS_Difficulty, difficultyName, sizeof(difficultyName));
            PrintHintText(client, "난이도 결정 완료: %s", difficultyName);
        }
    }

    g_RS_ClientFrozen[client] = false;
}

// 플레이어 얼리기 / 해제(대기) 변수 
void RS_Difficulty_FreezeAll()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        RS_Difficulty_FreezeClient(client);
    }
}


void RS_Difficulty_UnfreezeAll()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        RS_Difficulty_UnfreezeClient(client);
    }
}

// 경험치 지급
void RS_Difficulty_GiveSpecialExperience(int client, int baseExperience)
{
    int experience = RS_Difficulty_GetSpecialRewardForPlayer(client, baseExperience);
    RS_Difficulty_AddExperience(client, experience);
}


void RS_Difficulty_GiveCommonExperience(int client, int baseExperience)
{
    int experience = RS_Difficulty_GetPersonalReward(client, baseExperience);
    RS_Difficulty_AddExperience(client, experience);
}


void RS_Difficulty_AddExperience(int client, int experience)
{
    if (!rpgson || client < 1 || client > MaxClients || !IsClientInGame(client))
        return;
    if (RS_Debug_IsXpLocked(client))
        return;

    EXP[client] += experience;

    int holySymbolBonusPercent = RS_Difficulty_GetHolySymbolBonusPercent(client);
    if (holySymbolBonusPercent > 0)
        EXP[client] += RoundToNearest(float(experience) * float(holySymbolBonusPercent) / 100.0);

    RS_TryLevelUp(client);
    RS_Data_MarkDirty(client);
}

stock int RS_Difficulty_GetHolySymbolBonusPercent(int client)
{
    if (!PHSU || client < 1 || client > MaxClients)
        return 0;

    int holySymbolLevel = PHSUV;
    if (holySymbolLevel < 0)
        holySymbolLevel = 0;
    else if (holySymbolLevel > 30)
        holySymbolLevel = 30;

    int amplificationLevel = PHSUV2;
    if (amplificationLevel < 0)
        amplificationLevel = 0;
    else if (amplificationLevel > 30)
        amplificationLevel = 30;

    return (holySymbolLevel * 4) + amplificationLevel;
}