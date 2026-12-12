//============================================================
// RS_SkillReady_Init.sp
// 맵 최초 로드 / 라운드 시작 / 데이터 로드 후
// 스킬 사용 가능 플래그(*BL) 초기화용
//
// 사용법:
//   1. 메인 플러그인(RPG_SHOP_Su_In.sp)에 #include 하거나
//      아래 stock 을 메인 파일에 직접 붙여넣기
//   2. OnMapStart / Event_RoundStart / 데이터 로드 직후 /
//      OnClientPutInServer 등에서 InitSkillReadyFlags(client) 호출
//============================================================

#if defined _RS_SKILL_READY_INIT_INCLUDED
 #endinput
#endif
#define _RS_SKILL_READY_INIT_INCLUDED

/**
 * 스킬 레벨이 있는 경우 사용 가능 플래그(*BL)를 true 로 세팅.
 * 쿨타임(*CoolTime)은 건드리지 않음. (이미 ResetSkillCooldowns 로 0.0 인 상태 가정)
 */
stock void InitSkillReadyFlags(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    // ----- 1차 직업 -----
    if (JD[client] == 1) // 전술가 1차
    {
        if (TC1_MALv[client] > 0)
            TC1_MABL[client] = true;
        if (RS_Tactician_CanCraftSpecialAmmo(client)
            && GetSkillCooldownRemaining(TC1_SACoolTime[client]) <= 0.0)
            TC1_SABL[client] = true;
    }
    else if (JD[client] == 3) // 팔라딘
    {
        if (WA1_BSLv[client] > 0)
            WA1_BSBL[client] = true;
    }
    else if (JD[client] == 4) // 아크메이지 1차
    {
        if (AM1_BZLv[client] > 0)
        {
            AM1_BZBL[client] = true;
            AM1_BZU[client]  = false;
        }
        if (AM1_INLv[client] > 0)
        {
            AM1_INBL[client] = true;
            AM1_INU[client]  = false;
        }
    }
    else if (JD[client] == 6) // 마이스터 1차
    {
        if (MA1_BTLv[client] > 0)
            MA1_BTBL[client] = true;
        if (MA1_PWLv[client] >= 40
            && GetSkillCooldownRemaining(MA1_PWCoolTime[client]) <= 0.0)
            MA1_PWBL[client] = true;
    }
    else if (JD[client] == 7) // 비숍
    {
        if (BS1_HSLv[client] > 0)
            BS1_HSBL[client] = true;
        if (BS1_HLv[client] > 0)
            BS1_BBL[client] = true;
    }

    // ----- 2차 직업 -----
    if (JD2[client] == 1) // 전술가
    {
        if (TC2_F18Lv[client] > 0)
            TC2_F18BL[client] = true;
        if (TC2_SMLv[client] > 0)
            TC2_SMBL[client] = true;
    }
    else if (JD2[client] == 3) // 팔라딘 2차
    {
        if (WA2_PHMLv[client] > 0)
            WA2_PHM[client] = (RS_WA2_GetCharges(client) > 0);
    }
    else if (JD2[client] == 4) // 아크메이지 2차
    {
        if (AM2_LFLv[client] > 0)
            AM2_LFBL[client] = true;
    }
    else if (JD2[client] == 7) // 비숍
    {
        if (BS2_GSLv[client] > 0)
            BS2_GSBL[client] = true;
    }
}

/**
 * 접속 중인 모든 실플레이어에 대해 InitSkillReadyFlags 호출
 */
stock void InitAllSkillReadyFlags()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && !IsFakeClient(i))
            InitSkillReadyFlags(i);
    }
}

/**
 * (선택) 남은 쿨이 0 이면 강제로 *BL = true
 * OnGameFrame 또는 0.1~1초 주기 타이머에서 호출하면
 * 타이머 유실 / 최초 로드 누락을 보완할 수 있음.
 */
stock void EnsureSkillReadyIfCooldownDone(int client)
{
    if (client < 1 || client > MaxClients)
        return;
    if (!IsClientInGame(client) || IsFakeClient(client))
        return;

    // 1차
    if (JD[client] == 1 && TC1_MALv[client] > 0
        && GetSkillCooldownRemaining(TC1_MACoolTime[client]) <= 0.0)
        TC1_MABL[client] = true;

    if (RS_Tactician_CanCraftSpecialAmmo(client)
        && GetSkillCooldownRemaining(TC1_SACoolTime[client]) <= 0.0)
        TC1_SABL[client] = true;

    if (JD[client] == 3 && WA1_BSLv[client] > 0
        && GetSkillCooldownRemaining(WA1_BSCoolTime[client]) <= 0.0)
        WA1_BSBL[client] = true;

    if (JD[client] == 4)
    {
        if (AM1_BZLv[client] > 0
            && GetSkillCooldownRemaining(AM1_BZCoolTime[client]) <= 0.0)
        {
            AM1_BZBL[client] = true;
            // AM1_BZU 는 "시전 대기" 상태이므로 여기서 건드리지 않음
        }
        if (AM1_INLv[client] > 0
            && GetSkillCooldownRemaining(AM1_INCoolTime[client]) <= 0.0)
        {
            AM1_INBL[client] = true;
        }
    }

    if (JD[client] == 6 && MA1_BTLv[client] > 0
        && GetSkillCooldownRemaining(MA1_BTCoolTime[client]) <= 0.0)
        MA1_BTBL[client] = true;

    if (JD[client] == 6 && MA1_PWLv[client] >= 40
        && GetSkillCooldownRemaining(MA1_PWCoolTime[client]) <= 0.0)
        MA1_PWBL[client] = true;

    if (JD[client] == 7)
    {
        if (BS1_HSLv[client] > 0
            && GetSkillCooldownRemaining(BS1_HSCoolTime[client]) <= 0.0)
            BS1_HSBL[client] = true;
        if (BS1_HLv[client] > 0
            && GetSkillCooldownRemaining(BS1_BCoolTime[client]) <= 0.0)
            BS1_BBL[client] = true;
    }

    // 2차
    if (JD2[client] == 1)
    {
        if (TC2_F18Lv[client] > 0
            && GetSkillCooldownRemaining(TC2_F18CoolTime[client]) <= 0.0)
            TC2_F18BL[client] = true;
        if (TC2_SMLv[client] > 0
            && GetSkillCooldownRemaining(TC2_SMCoolTime[client]) <= 0.0)
            TC2_SMBL[client] = true;
    }

    if (JD2[client] == 3 && WA2_PHMLv[client] > 0)
        WA2_PHM[client] = (RS_WA2_GetCharges(client) > 0);

    if (JD2[client] == 4 && AM2_LFLv[client] > 0
        && GetSkillCooldownRemaining(AM2_LFCoolTime[client]) <= 0.0)
        AM2_LFBL[client] = true;

    if (JD2[client] == 7 && BS2_GSLv[client] > 0
        && GetSkillCooldownRemaining(BS2_GSCoolTime[client]) <= 0.0)
        BS2_GSBL[client] = true;
}