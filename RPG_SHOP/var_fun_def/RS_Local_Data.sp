//============================================================
// RS_Local_Data.sp
// RPG_SHOP_Su_In.sp - 로컬 파일 데이터 저장/로드 모듈
// SourceMod 1.12 / build 7249
//
// 역할
// 1. RPG 플레이어 데이터의 실제 변수 선언을 이 파일로 이동
// 2. 플레이어 인증 후 데이터 파일 로드
// 3. 60초 간격 변경분 저장
// 4. 플레이어 퇴장 / 맵 종료 / 플러그인 종료 시 저장
//
// 저장 위치:
// addons/sourcemod/data/rpg_shop/<SteamID64>.txt (플레이어 1명당 파일 1개, KeyValues)
// 저장은 <SteamID64>.txt.tmp에 먼저 쓴 뒤 기존 파일과 교체합니다.
//============================================================

//============================================================
// 공통 클라이언트 검증
//============================================================
stock bool IsValidClient(int client, bool alive = false, bool allowBots = false)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return false;
    if (!allowBots && IsFakeClient(client))
        return false;
    if (alive && !IsPlayerAlive(client))
        return false;
    return true;
}

//============================================================
// 저장 대상 RPG 변수
// 이 파일은 메인 파일보다 먼저 include 되어야 합니다.
//============================================================

// 레벨 / 경험치 / 포인트
new Lv[MAXPLAYERS + 1];
new EXP[MAXPLAYERS + 1];
new coins[MAXPLAYERS + 1];
new reincarnationCoins[MAXPLAYERS + 1];
new SkillPoint[MAXPLAYERS + 1];
new StatusPoint[MAXPLAYERS + 1];
new statusvalue[MAXPLAYERS + 1];

// 기본 스탯
new Str[MAXPLAYERS + 1];
new Agi[MAXPLAYERS + 1];
new Endurance[MAXPLAYERS + 1];
new Intelligence[MAXPLAYERS + 1];
new reincarnation[MAXPLAYERS + 1];

// 직업 정보
new JD[MAXPLAYERS + 1];
new JDG[MAXPLAYERS + 1];
new bool:JobChooseBool[MAXPLAYERS + 1];
new JD2[MAXPLAYERS + 1];
new JDG2[MAXPLAYERS + 1];
new bool:JobChooseBool2[MAXPLAYERS + 1];
new JDT[MAXPLAYERS + 1];
new JDT2[MAXPLAYERS + 1];
new SkillConfirm[MAXPLAYERS + 1];

// 생존자 공통
new C_EP[MAXPLAYERS + 1];

// 1차 직업 스킬
new TC1_MALv[MAXPLAYERS + 1];
new TC1_TMLv[MAXPLAYERS + 1];
new RG1_PRLv[MAXPLAYERS + 1];
new RG1_ISLv[MAXPLAYERS + 1];
new WA1_BSLv[MAXPLAYERS + 1];
new WA1_FALv[MAXPLAYERS + 1];
new AM1_BZLv[MAXPLAYERS + 1];
new AM1_INLv[MAXPLAYERS + 1];
new SM_GSLv[MAXPLAYERS + 1];
new SM_LSLv[MAXPLAYERS + 1];
new MA1_DCLv[MAXPLAYERS + 1];
new MA1_BTLv[MAXPLAYERS + 1];
new MA1_PWLv[MAXPLAYERS + 1];
new BS1_HSLv[MAXPLAYERS + 1];
new BS1_HLv[MAXPLAYERS + 1];

// 2차 직업 스킬
new TC2_F18Lv[MAXPLAYERS + 1];
new TC2_SMLv[MAXPLAYERS + 1];
new RG2_CRLv[MAXPLAYERS + 1];
new RG2_FCLv[MAXPLAYERS + 1];
new WA2_PHMLv[MAXPLAYERS + 1];
new WA2_DOELv[MAXPLAYERS + 1];
new SM2_LSLv[MAXPLAYERS + 1];
new SM2_PDLv[MAXPLAYERS + 1];
new MA2_LSWLv[MAXPLAYERS + 1];
new MA2_TRLv[MAXPLAYERS + 1];
new MA2_HPWLv[MAXPLAYERS + 1];
new BS2_GSLv[MAXPLAYERS + 1];
new BS2_MALv[MAXPLAYERS + 1];
new AM2_LFLv[MAXPLAYERS + 1];
new AM2_MALv[MAXPLAYERS + 1];

// 상점/능력 중 영구적으로 유지되는 RPG 데이터
new AmmoUP[MAXPLAYERS + 1];
new Jump[MAXPLAYERS + 1];

//============================================================
// 데이터 저장 상태
//============================================================
#define RPG_DATA_SAVE_NOTIFY_NONE 0
#define RPG_DATA_SAVE_NOTIFY_CLIENT 1

#define RPG_DATA_DIR "data/rpg_shop"
#define RPG_DATA_VERSION 1
#define RPG_DATA_AUTOSAVE_INTERVAL 60.0
#define RPG_MAP_COIN_LIMIT 10000

Handle g_hRPGDataSaveTimer = INVALID_HANDLE;

bool g_bRPGDataReady = false;
bool g_bRPGDataAuthorized[MAXPLAYERS + 1];
bool g_bRPGDataLoaded[MAXPLAYERS + 1];
bool g_bRPGDataDirty[MAXPLAYERS + 1];
bool g_bRPGDataEndSaveTriggered = false;
bool g_bRPGDataUnloading = false;
StringMap g_hRPGMapCoinLimitClients = null;

char g_sRPGSteamId[MAXPLAYERS + 1][64];
bool g_bRPGSteamIdCached[MAXPLAYERS + 1];

stock void RS_Data_MarkDirty(int client)
{
    if (client >= 1 && client <= MaxClients)
        g_bRPGDataDirty[client] = true;
}

// 로드 전에 상점/전직/스킬 투자를 막는다. 막았으면 true.
stock bool RS_BlockIfRPGNotLoaded(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return true;
    if (IsFakeClient(client) || g_bRPGDataLoaded[client])
        return false;

    PrintToChat(client, "\x04[RS]\x03 캐릭터 데이터를 불러오는 중입니다. 잠시 후 다시 시도하세요.");
    return true;
}

stock void RS_Data_ClearSteamCache(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    g_bRPGSteamIdCached[client] = false;
    g_sRPGSteamId[client][0] = '\0';
}

// 파일 이름에 쓰므로 숫자로만 된 SteamID64만 받아들인다.
stock bool RS_Data_IsDigitsOnly(const char[] text)
{
    int len = strlen(text);
    if (len <= 0)
        return false;

    for (int i = 0; i < len; i++)
    {
        if (text[i] < '0' || text[i] > '9')
            return false;
    }
    return true;
}

stock bool RS_Data_CacheSteamId(int client)
{
    if (client < 1 || client > MaxClients || IsFakeClient(client))
        return false;

    if (!g_bRPGSteamIdCached[client] || g_sRPGSteamId[client][0] == '\0')
    {
        if (!GetClientAuthId(client, AuthId_SteamID64, g_sRPGSteamId[client], sizeof(g_sRPGSteamId[]), true)
            || !RS_Data_IsDigitsOnly(g_sRPGSteamId[client]))
        {
            RS_Data_ClearSteamCache(client);
            return false;
        }
        g_bRPGSteamIdCached[client] = true;
    }

    return true;
}

// 값이 저장 가능한 범위(0 이상)를 벗어나지 않게 한다. cellmin/cellmax는 SourcePawn 셀 범위다.
stock int RS_ClampInt(int value, int minValue, int maxValue)
{
    if (value < minValue)
        return minValue;
    if (value > maxValue)
        return maxValue;
    return value;
}

// 카운터, 레벨, 아이디는 음수가 아니라고 본다. 음수 셀은 0으로 저장한다.
stock int RS_ClampStoredInt(int value)
{
    return RS_ClampInt(value, 0, cellmax);
}

// SteamID64는 마지막 4자리만 남긴다. Steam2 "STEAM_1:1:99881234"는 "STEAM_1:1:****1234"가 된다.
stock void RS_MaskSteamId(const char[] steamid, char[] masked, int maxlen)
{
    int len = strlen(steamid);
    if (len <= 0)
    {
        strcopy(masked, maxlen, "없음");
        return;
    }

    int colon = -1;
    for (int i = len - 1; i >= 0; i--)
    {
        if (steamid[i] == ':')
        {
            colon = i;
            break;
        }
    }

    int tail = 4;
    if (len < tail)
        tail = len;

    if (colon >= 0)
    {
        char prefix[40];
        int prefixLen = colon + 2;
        if (prefixLen > sizeof(prefix))
            prefixLen = sizeof(prefix);
        strcopy(prefix, prefixLen, steamid);

        int accountLen = len - colon - 1;
        if (accountLen <= 0)
        {
            FormatEx(masked, maxlen, "%s****", prefix);
            return;
        }
        if (accountLen < tail)
            tail = accountLen;
        FormatEx(masked, maxlen, "%s****%s", prefix, steamid[len - tail]);
        return;
    }

    FormatEx(masked, maxlen, "****%s", steamid[len - tail]);
}

//============================================================
// 저장 파일 경로
//============================================================
stock bool RS_Data_EnsureDir()
{
    char dir[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, dir, sizeof(dir), RPG_DATA_DIR);
    if (DirExists(dir))
        return true;

    if (!CreateDirectory(dir, 493))
    {
        LogError("[RPG Data] 저장 폴더를 만들지 못했습니다: %s", dir);
        return false;
    }
    return true;
}

stock bool RS_Data_BuildPaths(int client, char[] path, int pathLen, char[] tmpPath, int tmpLen)
{
    if (!RS_Data_CacheSteamId(client))
        return false;

    BuildPath(Path_SM, path, pathLen, "%s/%s.txt", RPG_DATA_DIR, g_sRPGSteamId[client]);
    BuildPath(Path_SM, tmpPath, tmpLen, "%s/%s.txt.tmp", RPG_DATA_DIR, g_sRPGSteamId[client]);
    return true;
}

//============================================================
// KeyValues <-> 변수
// 키 이름은 기존 저장 항목 이름을 그대로 쓴다.
// wa2_bbblv / wa2_bbulv 키는 이름이 바뀐 PHM / DOE 스킬 변수의 저장 칸이다.
// health 키는 g_iRangerLegacyStrRefunded 칸이다.
//============================================================
stock int RS_Data_ReadInt(KeyValues kv, const char[] key, int defValue = 0)
{
    return RS_ClampStoredInt(kv.GetNum(key, defValue));
}

stock void RS_Data_FillKv(int client, KeyValues kv)
{
    kv.SetNum("version", RPG_DATA_VERSION);

    kv.SetNum("level", RS_ClampStoredInt(Lv[client]));
    kv.SetNum("exp", RS_ClampStoredInt(EXP[client]));
    kv.SetNum("coins", RS_ClampStoredInt(coins[client]));
    kv.SetNum("reincarnationcoins", RS_ClampStoredInt(reincarnationCoins[client]));
    kv.SetNum("skillpoint", RS_ClampStoredInt(SkillPoint[client]));
    kv.SetNum("statuspoint", RS_ClampStoredInt(StatusPoint[client]));
    kv.SetNum("statusvalue", RS_ClampStoredInt(statusvalue[client]));
    kv.SetNum("str", RS_ClampStoredInt(Str[client]));
    kv.SetNum("agi", RS_ClampStoredInt(Agi[client]));
    kv.SetNum("health", RS_ClampStoredInt(g_iRangerLegacyStrRefunded[client]));
    kv.SetNum("endurance", RS_ClampStoredInt(Endurance[client]));
    kv.SetNum("intelligence", RS_ClampStoredInt(Intelligence[client]));
    kv.SetNum("reincarnation", RS_ClampStoredInt(reincarnation[client]));

    kv.SetNum("job", RS_ClampStoredInt(JD[client]));
    kv.SetNum("job_group", RS_ClampStoredInt(JDG[client]));
    kv.SetNum("job2", RS_ClampStoredInt(JD2[client]));
    kv.SetNum("job2_group", RS_ClampStoredInt(JDG2[client]));
    kv.SetNum("job3", RS_ClampStoredInt(JDT[client]));
    kv.SetNum("job3_group", RS_ClampStoredInt(JDT2[client]));
    kv.SetNum("c_ep", RS_ClampStoredInt(C_EP[client]));

    kv.SetNum("tc1_malv", RS_ClampStoredInt(TC1_MALv[client]));
    kv.SetNum("tc1_tmlv", RS_ClampStoredInt(TC1_TMLv[client]));
    kv.SetNum("rg1_prlv", RS_ClampStoredInt(RG1_PRLv[client]));
    kv.SetNum("rg1_islv", RS_ClampStoredInt(RG1_ISLv[client]));
    kv.SetNum("wa1_bslv", RS_ClampStoredInt(WA1_BSLv[client]));
    kv.SetNum("wa1_falv", RS_ClampStoredInt(WA1_FALv[client]));
    kv.SetNum("am1_bzlv", RS_ClampStoredInt(AM1_BZLv[client]));
    kv.SetNum("am1_inlv", RS_ClampStoredInt(AM1_INLv[client]));
    kv.SetNum("sm_gslv", RS_ClampStoredInt(SM_GSLv[client]));
    kv.SetNum("sm_lslv", RS_ClampStoredInt(SM_LSLv[client]));
    kv.SetNum("ma1_dclv", RS_ClampStoredInt(MA1_DCLv[client]));
    kv.SetNum("ma1_btlv", RS_ClampStoredInt(MA1_BTLv[client]));
    kv.SetNum("ma1_pwlv", RS_ClampStoredInt(MA1_PWLv[client]));
    kv.SetNum("bs1_hslv", RS_ClampStoredInt(BS1_HSLv[client]));
    kv.SetNum("bs1_hlv", RS_ClampStoredInt(BS1_HLv[client]));

    kv.SetNum("tc2_f18lv", RS_ClampStoredInt(TC2_F18Lv[client]));
    kv.SetNum("tc2_smlv", RS_ClampStoredInt(TC2_SMLv[client]));
    kv.SetNum("rg2_crlv", RS_ClampStoredInt(RG2_CRLv[client]));
    kv.SetNum("rg2_fclv", RS_ClampStoredInt(RG2_FCLv[client]));
    kv.SetNum("wa2_bbblv", RS_ClampStoredInt(WA2_PHMLv[client]));
    kv.SetNum("wa2_bbulv", RS_ClampStoredInt(WA2_DOELv[client]));
    kv.SetNum("sm2_lslv", RS_ClampStoredInt(SM2_LSLv[client]));
    kv.SetNum("sm2_pdlv", RS_ClampStoredInt(SM2_PDLv[client]));
    kv.SetNum("ma2_lswlv", RS_ClampStoredInt(MA2_LSWLv[client]));
    kv.SetNum("ma2_trlv", RS_ClampStoredInt(MA2_TRLv[client]));
    kv.SetNum("bs2_gslv", RS_ClampStoredInt(BS2_GSLv[client]));
    kv.SetNum("bs2_malv", RS_ClampStoredInt(BS2_MALv[client]));
    kv.SetNum("ammoup", RS_ClampStoredInt(AmmoUP[client]));
    kv.SetNum("jump", RS_ClampStoredInt(Jump[client]));
    kv.SetNum("rebirth_firstaid_level", RS_ClampStoredInt(RS_Rebirth_GetFirstAidLevel(client)));
    kv.SetNum("rebirth_victory_level", RS_ClampStoredInt(RS_Rebirth_GetVictoryLevel(client)));
    kv.SetNum("am2_lflv", RS_ClampStoredInt(AM2_LFLv[client]));
    kv.SetNum("am2_malv", RS_ClampStoredInt(AM2_MALv[client]));
    kv.SetNum("ma2_hpwl", RS_ClampStoredInt(MA2_HPWLv[client]));
    kv.SetNum("rebirth_perks", RS_ClampInt(RS_Rebirth_GetPerkFlags(client), cellmin, cellmax));
}

// 키가 없으면 기본값을 쓴다. level만 기본값이 1이고 나머지는 0이다.
stock void RS_Data_ApplyKv(int client, KeyValues kv)
{
    Lv[client]            = RS_Data_ReadInt(kv, "level", 1);
    EXP[client]           = RS_Data_ReadInt(kv, "exp");
    coins[client]         = RS_Data_ReadInt(kv, "coins");
    reincarnationCoins[client] = RS_Data_ReadInt(kv, "reincarnationcoins");
    SkillPoint[client]    = RS_Data_ReadInt(kv, "skillpoint");
    StatusPoint[client]   = RS_Data_ReadInt(kv, "statuspoint");
    statusvalue[client]   = RS_Data_ReadInt(kv, "statusvalue");
    Str[client]           = RS_Data_ReadInt(kv, "str");
    Agi[client]           = RS_Data_ReadInt(kv, "agi");
    g_iRangerLegacyStrRefunded[client] = RS_Data_ReadInt(kv, "health");
    Endurance[client]     = RS_Data_ReadInt(kv, "endurance");
    Intelligence[client]  = RS_Data_ReadInt(kv, "intelligence");
    reincarnation[client] = RS_Data_ReadInt(kv, "reincarnation");

    JD[client]            = RS_Data_ReadInt(kv, "job");
    JDG[client]           = RS_Data_ReadInt(kv, "job_group");
    JD2[client]           = RS_Data_ReadInt(kv, "job2");
    JDG2[client]          = RS_Data_ReadInt(kv, "job2_group");
    JDT[client]           = RS_Data_ReadInt(kv, "job3");
    JDT2[client]          = RS_Data_ReadInt(kv, "job3_group");
    C_EP[client]          = RS_Data_ReadInt(kv, "c_ep");

    TC1_MALv[client]       = RS_Data_ReadInt(kv, "tc1_malv");
    TC1_TMLv[client]       = RS_Data_ReadInt(kv, "tc1_tmlv");
    RG1_PRLv[client]       = RS_Data_ReadInt(kv, "rg1_prlv");
    RG1_ISLv[client]       = RS_Data_ReadInt(kv, "rg1_islv");
    WA1_BSLv[client]       = RS_Data_ReadInt(kv, "wa1_bslv");
    WA1_FALv[client]       = RS_Data_ReadInt(kv, "wa1_falv");
    AM1_BZLv[client]       = RS_Data_ReadInt(kv, "am1_bzlv");
    AM1_INLv[client]       = RS_Data_ReadInt(kv, "am1_inlv");
    SM_GSLv[client]       = RS_Data_ReadInt(kv, "sm_gslv");
    SM_LSLv[client]       = RS_Data_ReadInt(kv, "sm_lslv");
    MA1_DCLv[client]       = RS_Data_ReadInt(kv, "ma1_dclv");
    MA1_BTLv[client]       = RS_Data_ReadInt(kv, "ma1_btlv");
    MA1_PWLv[client]       = RS_Data_ReadInt(kv, "ma1_pwlv");
    BS1_HSLv[client]       = RS_Data_ReadInt(kv, "bs1_hslv");
    BS1_HLv[client]        = RS_Data_ReadInt(kv, "bs1_hlv");

    TC2_F18Lv[client]      = RS_Data_ReadInt(kv, "tc2_f18lv");
    TC2_SMLv[client]       = RS_Data_ReadInt(kv, "tc2_smlv");
    RG2_CRLv[client]       = RS_Data_ReadInt(kv, "rg2_crlv");
    RG2_FCLv[client]       = RS_Data_ReadInt(kv, "rg2_fclv");
    WA2_PHMLv[client]      = RS_Data_ReadInt(kv, "wa2_bbblv");
    WA2_DOELv[client]      = RS_Data_ReadInt(kv, "wa2_bbulv");
    SM2_LSLv[client]      = RS_Data_ReadInt(kv, "sm2_lslv");
    SM2_PDLv[client]      = RS_Data_ReadInt(kv, "sm2_pdlv");
    MA2_LSWLv[client]     = RS_Data_ReadInt(kv, "ma2_lswlv");
    MA2_TRLv[client]      = RS_Data_ReadInt(kv, "ma2_trlv");
    BS2_GSLv[client]       = RS_Data_ReadInt(kv, "bs2_gslv");
    BS2_MALv[client]       = RS_Data_ReadInt(kv, "bs2_malv");
    AmmoUP[client]        = RS_Data_ReadInt(kv, "ammoup");
    Jump[client]          = RS_Data_ReadInt(kv, "jump");
    // rebirth_perks is a bit mask. ClampLevels keeps the low bits, including when the stored cell is negative.
    RS_Rebirth_SetLevels(client, RS_Data_ReadInt(kv, "rebirth_firstaid_level"), RS_Data_ReadInt(kv, "rebirth_victory_level"), RS_ClampInt(kv.GetNum("rebirth_perks", 0), cellmin, cellmax));
    AM2_LFLv[client]       = RS_Data_ReadInt(kv, "am2_lflv");
    AM2_MALv[client]       = RS_Data_ReadInt(kv, "am2_malv");
    MA2_HPWLv[client]      = RS_Data_ReadInt(kv, "ma2_hpwl");
    JobChooseBool[client] = JD[client] != 0;
    JobChooseBool2[client] = JD2[client] != 0;
}

//============================================================
// 파일 읽기
// 반환: 1 = 읽음, 0 = 파일 없음(신규), -1 = 읽지 못함
// 읽지 못하면 기본값으로 덮어쓰지 않도록 호출한 쪽이 로드를 보류한다.
//============================================================
stock int RS_Data_ReadPlayerFile(int client, KeyValues kv, bool &recovered)
{
    recovered = false;

    char path[PLATFORM_MAX_PATH];
    char tmpPath[PLATFORM_MAX_PATH];
    if (!RS_Data_BuildPaths(client, path, sizeof(path), tmpPath, sizeof(tmpPath)))
    {
        LogError("[RPG Data] %N SteamID64 확인 실패. 로드를 건너뜁니다.", client);
        return -1;
    }

    char masked[64];
    RS_MaskSteamId(g_sRPGSteamId[client], masked, sizeof(masked));

    // 교체 도중 멈췄다면 기존 파일은 없고 완성된 .tmp만 남는다.
    char source[PLATFORM_MAX_PATH];
    if (FileExists(path))
    {
        strcopy(source, sizeof(source), path);
    }
    else if (FileExists(tmpPath))
    {
        strcopy(source, sizeof(source), tmpPath);
        recovered = true;
        LogMessage("[RPG Data] %s.txt가 없어 .tmp에서 복구합니다. steam=%s", g_sRPGSteamId[client], masked);
    }
    else
    {
        return 0;
    }

    if (!kv.ImportFromFile(source))
    {
        LogError("[RPG Data] 데이터 파일을 읽지 못했습니다. steam=%s file=%s", masked, source);
        return -1;
    }

    // 빈 파일이나 잘린 파일을 신규 데이터로 착각하지 않도록 version이 반드시 있어야 한다.
    int version = kv.GetNum("version", 0);
    if (version < 1 || version > RPG_DATA_VERSION)
    {
        LogError("[RPG Data] 지원하지 않는 데이터 형식입니다. steam=%s version=%d file=%s", masked, version, source);
        return -1;
    }

    return 1;
}

//============================================================
// 플레이어 로드
//============================================================
stock bool RS_Data_LoadPlayer(int client)
{
    if (client < 1 || client > MaxClients || IsFakeClient(client))
        return false;

    if (!g_bRPGDataAuthorized[client] || g_bRPGDataLoaded[client])
        return false;

    if (!IsClientInGame(client))
        return false;

    if (!g_bRPGDataReady || !RS_Data_EnsureDir())
        return false;

    KeyValues kv = new KeyValues("RPGPlayer");
    bool recovered = false;
    int result = RS_Data_ReadPlayerFile(client, kv, recovered);
    if (result < 0)
    {
        delete kv;
        PrintToChat(client, "\x04[RS]\x03 캐릭터 데이터를 읽지 못했습니다. 서버 관리자에게 문의하세요.");
        return false;
    }

    if (result == 1)
        RS_Data_ApplyKv(client, kv);
    delete kv;

    if (result == 1)
    {
        g_bRPGDataLoaded[client] = true;
        g_bRPGDataDirty[client] = recovered;
        RS_Ranger_MigrateLegacyStrength(client);
        RS_Data_ApplyMapCoinLimit(client);
        RS_Tank_FlushPendingRewards(client);
        LogMessage("[RPG Data] 플레이어 데이터 로드 완료: client=%d userid=%d",
            client, GetClientUserId(client));

        // 저장 데이터로부터 액티브 스킬 사용 가능 플래그를 다시 구성
        RS_Data_RebuildSkillReadyFlags(client);
        RS_WA2_InitializeClient(client);
        RS_SwordMaster_ScheduleKatana(client);
        if (IsPlayerAlive(client))
            RPG_ApplyHealthStat(client);

        PrintToChat(client, "\x01[\x03SYSTEM\x01] \x03 Data loading complete.");
    }
    else
    {
        RS_Data_CreateNewPlayer(client);
    }

    RS_Data_AnnouncePlayerReady(client);
    RS_Debug_OnPlayerLoaded(client);
    return true;
}

//============================================================
// 신규 플레이어 생성
//============================================================
stock void RS_Data_CreateNewPlayer(int client)
{
    LogMessage("[RPG Data] 저장된 데이터 파일이 없어 신규 데이터 생성: client=%d userid=%d",
        client, GetClientUserId(client));

    // 신규 데이터는 Lv=1로 시작하고 나머지는 현재 메모리 값(기본 0)을 사용
    if (Lv[client] <= 0)
    {
        Lv[client] = 1;
        SkillPoint[client] = 1;
        StatusPoint[client] = 5;
    }

    g_iRangerLegacyStrRefunded[client] = 1;
    JobChooseBool[client] = JD[client] != 0;
    JobChooseBool2[client] = JD2[client] != 0;

    g_bRPGDataLoaded[client] = true;
    g_bRPGDataDirty[client] = true;
    RS_Data_ApplyMapCoinLimit(client);
    RS_Tank_FlushPendingRewards(client);
    RS_Data_RebuildSkillReadyFlags(client);
    RS_Data_SavePlayer(client, false);

    PrintToChat(client, "\x04[RS] \x03신규 플레이어 데이터가 생성되었습니다.");
}

// 이미 로드된 플레이어의 저장 파일로 메모리를 다시 덮어쓴다.
// 읽지 못하면 메모리와 로드 상태를 그대로 둔다.
stock bool RS_Data_RequestReload(int client)
{
    if (!g_bRPGDataReady)
        return false;
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
        return false;
    if (!g_bRPGDataAuthorized[client])
        return false;

    bool wasLoaded = g_bRPGDataLoaded[client];
    g_bRPGDataLoaded[client] = false;
    if (!RS_Data_LoadPlayer(client))
    {
        g_bRPGDataLoaded[client] = wasLoaded;
        return false;
    }
    return true;
}

// 기본 재로드. 저장할 변경이 있으면 먼저 저장하고, 저장에 성공한 뒤에 읽는다.
// 저장하지 못했거나 재로드를 시작하지 못하면 메모리를 그대로 두고 -1, 재로드를 마쳤으면 1.
stock int RS_Data_RequestSaveThenReload(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
        return -1;
    if (!g_bRPGDataAuthorized[client])
        return -1;
    if (g_bRPGDataLoaded[client] && RS_Debug_ShouldSkipSave(client))
        return -1;

    if (g_bRPGDataLoaded[client] && g_bRPGDataDirty[client]
        && !RS_Data_SavePlayer(client, false, RPG_DATA_SAVE_NOTIFY_CLIENT))
        return -1;

    return RS_Data_RequestReload(client) ? 1 : -1;
}

//============================================================
// 초기화
// 메인 파일의 OnPluginStart()에서 RS_Data_Init() 호출
//============================================================
stock void RS_Data_Init()
{
    g_bRPGDataReady = false;
    g_bRPGDataUnloading = false;

    if (g_hRPGMapCoinLimitClients == null)
        g_hRPGMapCoinLimitClients = new StringMap();

    if (g_hRPGDataSaveTimer != INVALID_HANDLE)
    {
        KillTimer(g_hRPGDataSaveTimer);
        g_hRPGDataSaveTimer = INVALID_HANDLE;
    }

    if (!RS_Data_EnsureDir())
        LogError("[RPG Data] 저장 폴더를 사용할 수 없어 데이터를 불러오지 못할 수 있습니다.");

    g_bRPGDataReady = true;
    g_hRPGDataSaveTimer = CreateTimer(
        RPG_DATA_AUTOSAVE_INTERVAL,
        RS_Data_AutoSaveTimer,
        _,
        TIMER_REPEAT
    );
    LogMessage("[RPG Data] 데이터 저장 준비 완료.");

    // 플러그인이 서버 실행 중에 로드된 경우 이미 접속한 플레이어를 여기서 로드
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientConnected(client) || IsFakeClient(client) || !IsClientAuthorized(client))
            continue;

        g_bRPGDataAuthorized[client] = true;
        RS_Data_CacheSteamId(client);
        if (!g_bRPGDataLoaded[client])
            RS_Data_LoadPlayer(client);
    }
}

//============================================================
// 플레이어 Steam 인증 완료
//============================================================
public void OnClientAuthorized(int client, const char[] auth)
{
    if (client < 1 || client > MaxClients || IsFakeClient(client))
        return;

    g_bRPGDataAuthorized[client] = true;
    g_bRPGDataLoaded[client] = false;
    g_bRPGDataDirty[client] = false;
    RS_Data_ClearSteamCache(client);
    RS_Data_CacheSteamId(client);

    if (g_bRPGDataReady)
        RS_Data_LoadPlayer(client);
}

public void OnClientPutInServer(int client)
{
    RS_Debug_HookClient(client);
    if (client < 1 || client > MaxClients || IsFakeClient(client)
        || !IsClientAuthorized(client))
        return;

    g_bRPGDataAuthorized[client] = true;
    if (g_bRPGDataReady && !g_bRPGDataLoaded[client])
        RS_Data_LoadPlayer(client);
}

//============================================================
// 60초 자동 저장
//============================================================
public Action RS_Data_AutoSaveTimer(Handle timer)
{
    if (!g_bRPGDataReady)
        return Plugin_Continue;

    int saved = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || IsFakeClient(client))
            continue;

        if (!g_bRPGDataLoaded[client] || !g_bRPGDataDirty[client])
            continue;

        if (RS_Data_SavePlayer(client, false))
            saved++;
    }

    if (saved > 0)
        LogMessage("[RPG Data] 자동 저장 완료: %d명", saved);

    return Plugin_Continue;
}

//============================================================
// 플레이어 저장
// 1. <SteamID64>.txt.tmp에 먼저 쓴다.
// 2. 성공하면 기존 파일을 지우고 .tmp 이름을 바꾼다.
// 어느 단계든 실패하면 LogError를 남기고, 기존 파일은 가능한 한 그대로 둔다.
//============================================================
stock bool RS_Data_WritePlayerFile(int client)
{
    if (!RS_Data_EnsureDir())
        return false;

    char path[PLATFORM_MAX_PATH];
    char tmpPath[PLATFORM_MAX_PATH];
    if (!RS_Data_BuildPaths(client, path, sizeof(path), tmpPath, sizeof(tmpPath)))
    {
        LogError("[RPG Data] %N 저장 실패: SteamID64 확인 실패.", client);
        return false;
    }

    char masked[64];
    RS_MaskSteamId(g_sRPGSteamId[client], masked, sizeof(masked));

    KeyValues kv = new KeyValues("RPGPlayer");
    RS_Data_FillKv(client, kv);
    kv.Rewind();
    bool exported = kv.ExportToFile(tmpPath);
    delete kv;

    if (!exported || FileSize(tmpPath) <= 0)
    {
        LogError("[RPG Data] 임시 파일 쓰기 실패. 기존 파일을 유지합니다. steam=%s file=%s", masked, tmpPath);
        if (FileExists(tmpPath))
            DeleteFile(tmpPath);
        return false;
    }

    if (FileExists(path) && !DeleteFile(path))
    {
        LogError("[RPG Data] 기존 파일을 지우지 못했습니다. 기존 파일을 유지합니다. steam=%s file=%s", masked, path);
        DeleteFile(tmpPath);
        return false;
    }

    if (!RenameFile(path, tmpPath))
    {
        LogError("[RPG Data] 임시 파일 이름 변경 실패. 다음 로드 때 .tmp에서 복구합니다. steam=%s file=%s", masked, tmpPath);
        return false;
    }

    return true;
}

stock bool RS_Data_SavePlayer(int client, bool disconnectSave = false, int notifyMode = RPG_DATA_SAVE_NOTIFY_NONE)
{
    if (!g_bRPGDataReady)
        return false;

    if (client < 1 || client > MaxClients || IsFakeClient(client))
        return false;

    if (RS_Debug_ShouldSkipSave(client))
        return false;

    // 로드가 끝나기 전에 저장하면 빈 데이터로 기존 파일을 덮어쓴다.
    if (!g_bRPGDataLoaded[client])
    {
        if (disconnectSave)
            LogError("[RPG Data] %N 퇴장 저장을 건너뜁니다: 데이터 로드가 완료되지 않았습니다.", client);
        return false;
    }

    if (!RS_Data_WritePlayerFile(client))
    {
        g_bRPGDataDirty[client] = true;
        if (!disconnectSave && notifyMode == RPG_DATA_SAVE_NOTIFY_CLIENT && IsClientInGame(client))
            PrintToChat(client, "\x04[RS]\x03 데이터를 저장하지 못했습니다.");
        return false;
    }

    g_bRPGDataDirty[client] = false;
    if (!disconnectSave && notifyMode == RPG_DATA_SAVE_NOTIFY_CLIENT && IsClientInGame(client))
        PrintToChat(client, "\x04[RS]\x03 데이터 저장 완료.");
    return true;
}

//============================================================
// 저장된 스킬 레벨에 맞춰 사용 가능 플래그 재구성
// 기존 메인/스킬 코드의 플래그 명칭을 그대로 사용
//============================================================
stock void RS_Data_RebuildSkillReadyFlags(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    // 메인 플러그인에 이미 존재하는 초기화 함수를 사용하여
    // 저장된 스킬 레벨에 맞는 사용 가능 플래그를 재구성합니다.
    InitSkillReadyFlags(client);
}

//============================================================
// 플러그인 종료 저장
// 로드된 플레이어를 모두 저장한다. 파일 저장은 즉시 끝나므로 기다릴 것이 없다.
//============================================================
stock void RS_Data_OnPluginEnd()
{
    if (g_bRPGDataUnloading)
        return;

    g_bRPGDataUnloading = true;
    if (g_hRPGDataSaveTimer != INVALID_HANDLE)
    {
        KillTimer(g_hRPGDataSaveTimer);
        g_hRPGDataSaveTimer = INVALID_HANDLE;
    }

    int failed = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || IsFakeClient(client) || !g_bRPGDataLoaded[client])
            continue;

        if (RS_Debug_ShouldSkipSave(client))
            continue;

        if (!RS_Data_SavePlayer(client, true))
            failed++;
    }

    if (failed > 0)
        LogError("[RPG Data] 플러그인 종료 저장 중 %d건을 파일에 쓰지 못했습니다.", failed);
    else
        LogMessage("[RPG Data] 플러그인 종료 저장을 마쳤습니다.");
}

//============================================================
// 맵/라운드 종료 저장
//============================================================
stock void RS_Data_SaveAllLoadedPlayers()
{
    if (!g_bRPGDataReady)
        return;

    // mission_lost -> map_transition/finale_win 등이 연속으로 발생할 수 있으므로
    // 같은 맵 종료 과정에서 중복 저장하지 않는다.
    if (g_bRPGDataEndSaveTriggered)
        return;

    g_bRPGDataEndSaveTriggered = true;

    int saved = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || IsFakeClient(client))
            continue;

        if (!g_bRPGDataLoaded[client])
            continue;

        if (RS_Data_SavePlayer(client, false))
            saved++;
    }

    if (saved > 0)
        LogMessage("[RPG Data] 맵/미션 종료 저장: %d명", saved);
}

stock void RS_Data_ResetEndSaveState()
{
    g_bRPGDataEndSaveTriggered = false;
}

public void OnMapEnd()
{
    // 이벤트가 발생하지 않은 경우에도 최종 안전 저장.
    // 종료 저장 가드는 다음 맵의 OnMapStart에서만 되살린다.
    RS_Data_SaveAllLoadedPlayers();
    RS_ClearAndResetAllSurvivorMovement();
    RS_Pride_OnMapEnd();
    RS_Difficulty_OnMapEnd();
    RS_Debug_OnMapEnd();
}

stock void RS_Data_OnMapStart()
{
    RS_Data_ResetEndSaveState();

    if (g_hRPGMapCoinLimitClients == null)
        g_hRPGMapCoinLimitClients = new StringMap();
    else
        g_hRPGMapCoinLimitClients.Clear();

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client) && !IsFakeClient(client) && g_bRPGDataLoaded[client])
            RS_Data_ApplyMapCoinLimit(client);
    }
}

stock void RS_Data_ApplyMapCoinLimit(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client)
        || IsFakeClient(client) || !g_bRPGDataLoaded[client])
        return;

    if (!RS_Data_CacheSteamId(client))
    {
        LogError("[RPG Data] %N 맵 코인 제한 적용 실패: SteamID64 확인 실패.", client);
        return;
    }

    if (g_hRPGMapCoinLimitClients == null)
        g_hRPGMapCoinLimitClients = new StringMap();

    if (g_hRPGMapCoinLimitClients.ContainsKey(g_sRPGSteamId[client]))
        return;

    g_hRPGMapCoinLimitClients.SetValue(g_sRPGSteamId[client], 1);

    if (coins[client] > RPG_MAP_COIN_LIMIT)
    {
        int removedCoins = coins[client] - RPG_MAP_COIN_LIMIT;
        coins[client] = RPG_MAP_COIN_LIMIT;
        RS_Data_MarkDirty(client);
        RS_Data_SavePlayer(client);
        LogMessage("[RPG Data] %N 맵 전환 코인 제한: %d 코인 차감 (잔액 %d)",
            client, removedCoins, coins[client]);
    }
}

//============================================================
// 플레이어 퇴장
// 메인 OnClientDisconnect()에서 호출
//============================================================
stock void RS_Data_ClientDisconnect(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    if (!IsFakeClient(client) && g_bRPGDataLoaded[client])
    {
        RS_Data_SavePlayer(client, true, RPG_DATA_SAVE_NOTIFY_NONE);
    }

    g_bRPGDataAuthorized[client] = false;
    g_bRPGDataLoaded[client] = false;
    g_bRPGDataDirty[client] = false;
    RS_Data_ClearSteamCache(client);
    RS_ResetClientRPGData(client);
}

// 슬롯을 다음 플레이어가 쓰기 전에 RPG 진행 데이터를 기본값으로 되돌린다.
stock void RS_ResetClientRPGData(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    Lv[client] = 0;
    EXP[client] = 0;
    coins[client] = 0;
    reincarnationCoins[client] = 0;
    SkillPoint[client] = 0;
    StatusPoint[client] = 0;
    statusvalue[client] = 0;
    Str[client] = 0;
    Agi[client] = 0;
    Endurance[client] = 0;
    Intelligence[client] = 0;
    reincarnation[client] = 0;
    g_iRangerLegacyStrRefunded[client] = 0;

    JD[client] = 0;
    JDG[client] = 0;
    JobChooseBool[client] = false;
    JD2[client] = 0;
    JDG2[client] = 0;
    JobChooseBool2[client] = false;
    JDT[client] = 0;
    JDT2[client] = 0;
    SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
    C_EP[client] = 0;

    TC1_MALv[client] = 0;
    TC1_TMLv[client] = 0;
    RG1_PRLv[client] = 0;
    RG1_ISLv[client] = 0;
    WA1_BSLv[client] = 0;
    WA1_FALv[client] = 0;
    AM1_BZLv[client] = 0;
    AM1_INLv[client] = 0;
    SM_GSLv[client] = 0;
    SM_LSLv[client] = 0;
    MA1_DCLv[client] = 0;
    MA1_BTLv[client] = 0;
    MA1_PWLv[client] = 0;
    BS1_HSLv[client] = 0;
    BS1_HLv[client] = 0;

    TC2_F18Lv[client] = 0;
    TC2_SMLv[client] = 0;
    RG2_CRLv[client] = 0;
    RG2_FCLv[client] = 0;
    WA2_PHMLv[client] = 0;
    WA2_DOELv[client] = 0;
    SM2_LSLv[client] = 0;
    SM2_PDLv[client] = 0;
    MA2_LSWLv[client] = 0;
    MA2_TRLv[client] = 0;
    MA2_HPWLv[client] = 0;
    BS2_GSLv[client] = 0;
    BS2_MALv[client] = 0;
    AM2_LFLv[client] = 0;
    AM2_MALv[client] = 0;
    AmmoUP[client] = 0;
    Jump[client] = 0;
    BS2_GSCT[client] = 0;

    TC1_MABL[client] = false;
    TC1_SABL[client] = false;
    WA1_BSBL[client] = false;
    WA1_BSActive[client] = false;
    AM1_BZBL[client] = false;
    AM1_BZU[client] = false;
    AM1_BZU2[client] = false;
    AM1_INBL[client] = false;
    AM1_INU[client] = false;
    AM1_INU2[client] = false;
    MA1_BTBL[client] = false;
    MA1_PWBL[client] = false;
    MA1_PWActive[client] = false;
    BS1_HSBL[client] = false;
    BS1_BBL[client] = false;
    BS1_HS_Cheak[client] = false;
    TC2_F18BL[client] = false;
    TC2_SMBL[client] = false;
    AM2_LFBL[client] = false;
    WA2_PHM[client] = false;
    BS2_GSBL[client] = false;
    BS2_GSU[client] = false;
    BS2_GSU2[client] = false;

    buyitem[client] = -1;
    melee_speed[client] = 0.85;
    RS_WA2_ResetClient(client);
}

//============================================================
// 데이터 로드 완료 시 전체 접속 알림
//============================================================
stock void RS_Data_AnnouncePlayerReady(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
        return;

    char jobName[64];
    RS_Data_GetJobName(client, jobName, sizeof(jobName));

    PrintToChatAll(
        "\x04[RS] \x03%N님이 접속했습니다. [Lv.%d | 환생 %d | 직업: %s]",
        client,
        Lv[client],
        reincarnation[client],
        jobName
    );
}


stock void RS_Data_GetJobName(int client, char[] buffer, int maxlen)
{
    // =========================================================
    // 2차 직업이 존재하면 1차 직업은 표시하지 않음
    // =========================================================
    if (JD2[client] != 0)
    {
        switch (JD2[client])
        {
            case 1:
                strcopy(buffer, maxlen, "전술가 2차");

            case 2:
                strcopy(buffer, maxlen, "레인저 2차");

            case 3:
                strcopy(buffer, maxlen, "팔라딘 2차");

            case 4:
                strcopy(buffer, maxlen, "아크메이지 2차");

            case 5:
                strcopy(buffer, maxlen, "소드마스터 2차");

            case 6:
                strcopy(buffer, maxlen, "마이스터 2차");

            case 7:
                strcopy(buffer, maxlen, "비숍 2차");

            default:
                strcopy(buffer, maxlen, "2차 직업");
        }

        return;
    }

    // =========================================================
    // 2차 직업이 없으면 1차 직업 표시
    // =========================================================
    switch (JD[client])
    {
        case 1:
            strcopy(buffer, maxlen, "전술가 1차");

        case 2:
            strcopy(buffer, maxlen, "레인저 1차");

        case 3:
            strcopy(buffer, maxlen, "팔라딘 1차");

        case 4:
            strcopy(buffer, maxlen, "아크메이지 1차");

        case 5:
            strcopy(buffer, maxlen, "소드마스터 1차");

        case 6:
            strcopy(buffer, maxlen, "마이스터 1차");

        case 7:
            strcopy(buffer, maxlen, "비숍 1차");

        default:
            strcopy(buffer, maxlen, "모험가");
    }
}
