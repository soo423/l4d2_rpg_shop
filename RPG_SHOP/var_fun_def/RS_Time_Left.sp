//============================================================
// RS_Time_Left.sp
// 액티브 스킬 남은 쿨타임 계산
// - GetSkillCooldownRemaining 사용 (음수/0 이하 방지)
// - *CoolTime 이 0.0 이면 "쿨타임 없음(사용 가능)" 으로 처리
//============================================================

#if defined _RS_TIME_LEFT_INCLUDED
 #endinput
#endif
#define _RS_TIME_LEFT_INCLUDED

/**
 * 남은 쿨타임(초) 반환. 0 이하면 0.0 반환.
 * endTime: SetSkillCooldown 으로 저장된 종료 시각 (GameTime 기준)
 */
stock float GetSkillCooldownRemaining(float endTime)
{
    if (endTime <= 0.0)
        return 0.0;

    float remaining = endTime - GetGameTime();
    if (remaining <= 0.0)
        return 0.0;

    return remaining;
}

stock Float:TimeTC1_MA(client)
{
    return GetSkillCooldownRemaining(TC1_MACoolTime[client]);
}

stock Float:TimeWA1_BS(client)
{
    return GetSkillCooldownRemaining(WA1_BSCoolTime[client]);
}

stock Float:TimeMA1_BT(client)
{
    return GetSkillCooldownRemaining(MA1_BTCoolTime[client]);
}

stock Float:TimeAM1_BZ(client)
{
    return GetSkillCooldownRemaining(AM1_BZCoolTime[client]);
}

stock Float:TimeAM1_IN(client)
{
    return GetSkillCooldownRemaining(AM1_INCoolTime[client]);
}

stock Float:TimeBS1_HS(client)
{
    return GetSkillCooldownRemaining(BS1_HSCoolTime[client]);
}

stock Float:TimeBS1_H(client)
{
    return GetSkillCooldownRemaining(BS1_BCoolTime[client]);
}

stock Float:TimePG_DB(client)
{
    return GetSkillCooldownRemaining(PG_DBCoolTime[client]);
}

stock Float:TimeTC2_F18(client)
{
    return GetSkillCooldownRemaining(TC2_F18CoolTime[client]);
}

stock Float:TimeTC2_SM(client)
{
    return GetSkillCooldownRemaining(TC2_SMCoolTime[client]);
}

stock Float:TimeWA2_PHM(client)
{
    return GetSkillCooldownRemaining(WA2_PHMCoolTime[client]);
}

stock Float:TimeBS2_GS(client)
{
    return GetSkillCooldownRemaining(BS2_GSCoolTime[client]);
}