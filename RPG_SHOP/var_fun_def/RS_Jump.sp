//점프 관련 함수
stock DoubleJump(const any:client)
{
	new	fCurFlags	= GetEntityFlags(client);
	new	fCurButtons	= GetClientButtons(client);
	
	if (g_fLastFlags[client] & FL_ONGROUND) 
	{
		if (!(fCurFlags & FL_ONGROUND) &&!(g_fLastButtons[client] & IN_JUMP) &&fCurButtons & IN_JUMP) 
		{
			OriginalJump(client);
		}
	} 
	else if (fCurFlags & FL_ONGROUND) 
	{
		Landed(client);
	} 
	else if (!(g_fLastButtons[client] & IN_JUMP) &&fCurButtons & IN_JUMP) 
	{
		ReJump(client);
	}
	
	g_fLastFlags[client] = fCurFlags;
	g_fLastButtons[client]	= fCurButtons;
}

stock OriginalJump(const any:client) 
{
	g_iJumps[client]++;
}

stock Landed(const any:client) 
{
	g_iJumps[client] = 0;
}

stock ReJump(const any:client) 
{
	if (g_iJumps[client] <= Jump[client]) 
	{
		g_iJumps[client]++;
		decl Float:vVel[3];
		GetEntPropVector(client, Prop_Data, "m_vecVelocity", vVel);
		
		vVel[2] = 250.0;
		TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, vVel);
	}
}