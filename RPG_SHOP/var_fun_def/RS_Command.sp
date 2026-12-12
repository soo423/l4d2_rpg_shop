// 관리자 명령어 수치 인자 검증: 빈 문자열/숫자 외 문자 거부, allowNegative일 때만 선행 '-' 허용
stock bool:RS_IsValidIntString(const String:str[], bool:allowNegative)
{
	new len = strlen(str);
	new i = 0;
	if (allowNegative && len > 0 && str[0] == '-')
	{
		i = 1;
	}
	if (i >= len)
	{
		return false;
	}
	for (; i < len; i++)
	{
		if (!IsCharNumeric(str[i]))
		{
			return false;
		}
	}
	return true;
}

// 관리자 레벨 지급: 일반 레벨업(RS_Timer_Events.sp RS_TryLevelUp)과 동일하게 레벨당 스탯 +5, 스킬 +1
// 음수면 같은 양을 차감. 레벨 최소 1, 포인트 최소 0
stock RS_Cmd_GiveLevels(target, amount)
{
	new oldLv = Lv[target];
	new newLv = oldLv + amount;
	if (newLv < 1)
	{
		newLv = 1;
	}
	new delta = newLv - oldLv;
	Lv[target] = newLv;
	StatusPoint[target] += delta * 5;
	SkillPoint[target] += delta * 1;
	if (StatusPoint[target] < 0)
	{
		StatusPoint[target] = 0;
	}
	if (SkillPoint[target] < 0)
	{
		SkillPoint[target] = 0;
	}
}

public Action:Command_Give_RP(client, args)
{
	if (args < 2)
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_giverp [#userid|이름] [포인트]");
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_giverp [#userid|이름] [포인트]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	
	new targetclient;
	
	if ((target_count = ProcessTargetString( arg, client, target_list, MAXPLAYERS, COMMAND_FILTER_ALIVE, target_name, sizeof(target_name), tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			reincarnation[targetclient] += StringToInt(arg2);
			if (reincarnation[targetclient] < 0)
			{
				reincarnation[targetclient] = 0;
			}
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}

public Action:Command_Give_LV(client, args)
{
	if(client < 1 && client > MaxClients) return Plugin_Handled;
	if (args < 2)
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_givelv [#userid|이름] [레벨]");
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_givelv [#userid|이름] [레벨]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	new targetclient;
	
	if ((target_count = ProcessTargetString( arg, client, target_list, MAXPLAYERS, COMMAND_FILTER_ALIVE, target_name, sizeof(target_name), tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			RS_Cmd_GiveLevels(targetclient, StringToInt(arg2));
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}


public Action:Command_All_RP(client, args)
{
	new String:arg[16];
	GetCmdArg(1, arg, sizeof(arg));
	if (args > 0 && !RS_IsValidIntString(arg, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_giveallrp [포인트]");
		return Plugin_Handled;
	}
	if (args > 0)
	{
		PrintToChatAll("\x01[\x03SYSTEM\x01] \x04관리자\x01가 \x05%s\x03 환생 포인트\x01을 지급하였습니다.", arg);
		for (new i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i))
				continue;
			reincarnation[i] += StringToInt(arg);
			if (reincarnation[i] < 0)
			{
				reincarnation[i] = 0;
			}
			StatusPoint[i] += reincarnation[i]*5;
			if (StatusPoint[i] < 0)
			{
				StatusPoint[i] = 0;
			}
			if (g_bRPGDataLoaded[i])
				RS_Data_MarkDirty(i);
		}
	}
	else
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_giveallrp [포인트]");
	}
	
	return Plugin_Handled;
}

public Action:Command_All_LV(client, args)
{
	new String:arg[16];
	GetCmdArg(1, arg, sizeof(arg));
	if (args > 0 && !RS_IsValidIntString(arg, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_givealllv [포인트]");
		return Plugin_Handled;
	}
	if (args > 0)
	{
		PrintToChatAll("\x01[\x03SYSTEM\x01] \x04관리자\x01가 \x05%s\x03 레벨\x01을 지급하였습니다.", arg);
		for (new i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i))
				continue;
			RS_Cmd_GiveLevels(i, StringToInt(arg));
			if (g_bRPGDataLoaded[i])
				RS_Data_MarkDirty(i);
		}
	}
	else
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_givealllv [포인트]");
	}
	
	return Plugin_Handled;
}

public Action:Command_All_EXP(client, args)
{
	new String:arg[16];
	GetCmdArg(1, arg, sizeof(arg));
	if (args > 0 && !RS_IsValidIntString(arg, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_giveallexp [값]");
		return Plugin_Handled;
	}
	if (args > 0)
	{
		PrintToChatAll("\x01[\x03SYSTEM\x01] \x04관리자\x01가 \x05%s\x03 경험치\x01를 지급하였습니다.", arg);
		for (new i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i))
				continue;
			EXP[i] += StringToInt(arg);
			if (EXP[i] < 0)
			{
				EXP[i] = 0;
			}
			RS_TryLevelUp(i);
			RS_Data_MarkDirty(i);
		}
	}
	else
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_giveallexp [값]");
	}
	
	return Plugin_Handled;
}


public Action:Command_All_STP(client, args)
{
	new String:arg[16];
	GetCmdArg(1, arg, sizeof(arg));
	if (args > 0 && !RS_IsValidIntString(arg, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_giveallstp [포인트]");
		return Plugin_Handled;
	}
	if (args > 0)
	{
		PrintToChatAll("\x01[\x03SYSTEM\x01] \x04관리자\x01가 \x05%s\x03 스탯 포인트\x01을 지급하였습니다.", arg);
		for (new i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i))
				continue;
			StatusPoint[i] += StringToInt(arg);
			if (StatusPoint[i] < 0)
			{
				StatusPoint[i] = 0;
			}
			if (g_bRPGDataLoaded[i])
				RS_Data_MarkDirty(i);
		}
	}
	else
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_giveallstp [포인트]");
	}
	
	return Plugin_Handled;
}

public Action:Command_All_SKP(client, args)
{
	new String:arg[16];
	GetCmdArg(1, arg, sizeof(arg));
	if (args > 0 && !RS_IsValidIntString(arg, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_giveallskp [포인트]");
		return Plugin_Handled;
	}
	if (args > 0)
	{
		PrintToChatAll("\x01[\x03SYSTEM\x01] \x04관리자\x01가 \x05%s\x03 스킬 포인트\x01을 지급하였습니다.", arg);
		for (new i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i))
				continue;
			SkillPoint[i] += StringToInt(arg);
			if (SkillPoint[i] < 0)
			{
				SkillPoint[i] = 0;
			}
			if (g_bRPGDataLoaded[i])
				RS_Data_MarkDirty(i);
		}
	}
	else
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_giveallskp [포인트]");
	}
	
	return Plugin_Handled;
}

public Action:Command_Give1(client, args)
{
	if (args < 1)
	{
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_give1 [#userid|이름] [포인트]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	
	new targetclient;
	
	if ((target_count = ProcessTargetString(
			arg,
			client,
			target_list,
			MAXPLAYERS,
			COMMAND_FILTER_ALIVE,
			target_name,
			sizeof(target_name),
			tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			Str[targetclient] += StringToInt(arg2);
			if (Str[targetclient] < 0)
			{
				Str[targetclient] = 0;
			}
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}

public Action:Command_Give2(client, args)
{
	if (args < 1)
	{
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_give2 [#userid|이름] [포인트]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	
	new targetclient;
	
	if ((target_count = ProcessTargetString(
			arg,
			client,
			target_list,
			MAXPLAYERS,
			COMMAND_FILTER_ALIVE,
			target_name,
			sizeof(target_name),
			tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			Agi[targetclient] += StringToInt(arg2);
			if (Agi[targetclient] < 0)
			{
				Agi[targetclient] = 0;
			}
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}

public Action:Command_Give3(client, args)
{
	ReplyToCommand(client, "[RS] 체력 스탯은 제거되었습니다.");
	return Plugin_Handled;
}

public Action:Command_Give4(client, args)
{
	if (args < 1)
	{
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_give4 [#userid|이름] [포인트]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	
	new targetclient;
	
	if ((target_count = ProcessTargetString(
			arg,
			client,
			target_list,
			MAXPLAYERS,
			COMMAND_FILTER_ALIVE,
			target_name,
			sizeof(target_name),
			tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			Endurance[targetclient] += StringToInt(arg2);
			if (Endurance[targetclient] < 0)
			{
				Endurance[targetclient] = 0;
			}
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}

public Action:Command_Give5(client, args)
{
	if (args < 1)
	{
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_give5 [#userid|이름] [포인트]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	new targetclient;
	
	if ((target_count = ProcessTargetString( arg, client, target_list, MAXPLAYERS, COMMAND_FILTER_ALIVE, target_name, sizeof(target_name), tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			Intelligence[targetclient] += StringToInt(arg2);
			if (Intelligence[targetclient] < 0)
			{
				Intelligence[targetclient] = 0;
			}
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}

public Action:Command_GiveCoins(client, args)
{
	if (args < 1)
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_clientgivepoints [이름] [포인트]");
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_givepoints [#userid|이름] [코인]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	new targetclient;
	
	if ((target_count = ProcessTargetString(arg, client, target_list, MAXPLAYERS, COMMAND_FILTER_ALIVE, target_name, sizeof(target_name), tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			coins[targetclient] += StringToInt(arg2);
			if (coins[targetclient] < 0)
			{
				coins[targetclient] = 0;
			}
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}

public Action:Command_SetCoins(client, args)
{
	if (args < 2)
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_setpoints [#userid|이름] [코인]");
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH];
	new String:arg2[32];
	
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, false))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03음수가 아닌 정수를 입력하세요. 사용법: sm_setpoints [#userid|이름] [코인]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS];
	new target_count;
	new targetclient;
	new bool:tn_is_ml;
	
	if ((target_count = ProcessTargetString(arg, client, target_list, MAXPLAYERS, COMMAND_FILTER_ALIVE, target_name, sizeof(target_name), tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			coins[targetclient] = StringToInt(arg2);
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	
	return Plugin_Handled;
}

public Action:Command_GiveAllCoins(client, args)
{
	new String:arg[32];
	GetCmdArg(1, arg, sizeof(arg));
	if (args > 0 && !RS_IsValidIntString(arg, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_giveallcoins [코인]");
		return Plugin_Handled;
	}
	
	if (args > 0)
	{
		PrintToChatAll("\x01[\x03SYSTEM\x01] \x04관리자\x01가 \x05%s\x03 코인\x01을 지급하였습니다.", arg);
		for (new i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i))
				continue;
			coins[i] += StringToInt(arg);
			if (coins[i] < 0)
			{
				coins[i] = 0;
			}
			if (g_bRPGDataLoaded[i])
				RS_Data_MarkDirty(i);
		}
	}
	else
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_giveallcoins [코인]");
	}
	
	return Plugin_Handled;
}

public Action:Command_SetAllCoins(client, args)
{
	new String:arg[32];
	GetCmdArg(1, arg, sizeof(arg));
	if (args > 0 && !RS_IsValidIntString(arg, false))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03음수가 아닌 정수를 입력하세요. 사용법: sm_setallpoints [포인트]");
		return Plugin_Handled;
	}
	
	if (args > 0)
	{
		PrintToChatAll("\x01[\x03SYSTEM\x01] \x04관리자\x01가 \x05%s\x03 코인로 설정하였습니다.", arg);
		for (new i = 1; i <= MaxClients; i++)
		{
			if (!IsClientInGame(i) || IsFakeClient(i))
				continue;
			coins[i] = StringToInt(arg);
			if (g_bRPGDataLoaded[i])
				RS_Data_MarkDirty(i);
		}
	}
	else
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_setallpoints [포인트]");
	}
	
	return Plugin_Handled;
}

public Action:Command_GiveReincarnationCoins(client, args)
{
	if (args < 1)
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03사용법: sm_clientgivereincarnationcoins [이름] [포인트]");
		return Plugin_Handled;
	}

	new String:arg[MAX_NAME_LENGTH], String:arg2[16];
	GetCmdArg(1, arg, sizeof(arg));

	if (args > 1)
	{
		GetCmdArg(2, arg2, sizeof(arg2));
	}
	if (!RS_IsValidIntString(arg2, true))
	{
		ReplyToCommand(client, "\x01[\x03SYSTEM\x01] \x03올바른 정수를 입력하세요. 사용법: sm_clientgivereincarnationcoins [#userid|이름] [포인트]");
		return Plugin_Handled;
	}
	new String:target_name[MAX_TARGET_LENGTH];
	new target_list[MAXPLAYERS], target_count, bool:tn_is_ml;
	new targetclient;
	
	if ((target_count = ProcessTargetString(arg, client, target_list, MAXPLAYERS, COMMAND_FILTER_ALIVE, target_name, sizeof(target_name), tn_is_ml)) > 0)
	{
		for (new i = 0; i < target_count; i++)
		{
			targetclient = target_list[i];
			reincarnationCoins[targetclient] += StringToInt(arg2);
			if (reincarnationCoins[targetclient] < 0)
			{
				reincarnationCoins[targetclient] = 0;
			}
			if (IsClientInGame(targetclient) && !IsFakeClient(targetclient) && g_bRPGDataLoaded[targetclient])
				RS_Data_MarkDirty(targetclient);
		}
	}
	else
	{
		ReplyToTargetError(client, target_count);
	}
	return Plugin_Handled;
}

/* AMXX-Studio Notes - DO NOT MODIFY BELOW HERE
*{\\ rtf1\\ ansi\\ ansicpg949\\ deff0{\\ fonttbl{\\ f0\\ fnil\\ fcharset129 Tahoma;}}\n\\ viewkind4\\ uc1\\ pard\\ lang1042\\ f0\\ fs16 \n\\ par }
*/
