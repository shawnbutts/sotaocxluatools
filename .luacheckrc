-- luacheck configuration: https://luacheck.readthedocs.io
-- Run with: luacheck ocx-tools.lua
-- The game runs addons in MoonSharp, which follows Lua 5.2.
std = "lua52"

-- formatting is not checked
max_line_length = false
ignore = { "6.." }

-- window show/handler functions share fixed signatures and often ignore some arguments
unused_args = false

-- globals the addon defines: its own table, host callbacks and periodic timer functions
globals = {
    "ocx",
    "_ocx_periodic_1s", "_ocx_periodic_5s", "_ocx_periodic_10s", "_ocx_periodic_60s",
    -- host callbacks (https://catnipgames.net/lua/reference.html)
    "ShroudOnAchievementsChanged", "ShroudOnBuffsChanged", "ShroudOnCombatEvents",
    "ShroudOnCombatModeChanged", "ShroudOnConsoleInput", "ShroudOnDeathChanged",
    "ShroudOnDisableScript", "ShroudOnExperienceChanged", "ShroudOnExperienceGain", "ShroudOnGUI",
    "ShroudOnHttpResponse", "ShroudOnInputChange", "ShroudOnInventoryChanged",
    "ShroudOnItemsGained", "ShroudOnLogOut", "ShroudOnMouseClick", "ShroudOnMouseOut",
    "ShroudOnMouseOver", "ShroudOnNotificationsChanged", "ShroudOnPlayEmote", "ShroudOnPlayFX",
    "ShroudOnPlaySound", "ShroudOnRecipesChanged", "ShroudOnSceneLoaded", "ShroudOnSceneUnloaded",
    "ShroudOnSkillsChanged", "ShroudOnSocialChanged", "ShroudOnStart", "ShroudOnTargetChanged",
    "ShroudOnTasksChanged", "ShroudOnTitlesChanged", "ShroudOnToggleChange", "ShroudOnUpdate",
    "ShroudOnX",
}

-- the host API, from https://catnipgames.net/lua/reference.html (API 14);
-- a name missing here is either a typo or a newer API to add
read_globals = {
    "UI", "TextAnchor", "InvalidStatResult", "ConsoleLog", "ShroudDataPath",
    Shroud = { other_fields = true },
    "ShroudButton", "ShroudButtonRepeat", "ShroudClearBeacon", "ShroudConsoleLog",
    "ShroudCurrentDeck", "ShroudDataPath", "ShroudDeckList", "ShroudDeleteInkVariable",
    "ShroudDeleteSavedVar", "ShroudDeltaTime", "ShroudDestroyObject", "ShroudDrawTexture",
    "ShroudDrawTextureTooltip", "ShroudEmoteList", "ShroudFlushSavedVars", "ShroudForceGC",
    "ShroudGetAchievements", "ShroudGetActiveTitle", "ShroudGetAttenuation",
    "ShroudGetAttenuationAdventurerStatus", "ShroudGetAttenuationProducerStatus",
    "ShroudGetBeacon", "ShroudGetBuffCount", "ShroudGetBuffDescription", "ShroudGetBuffIcon",
    "ShroudGetBuffName", "ShroudGetBuffTimeRemaining", "ShroudGetBuffTooltip",
    "ShroudGetCharacterSheetPosition", "ShroudGetClientInfo", "ShroudGetCompassMarkers",
    "ShroudGetCurrentDungeonName", "ShroudGetCurrentDungeonOwner", "ShroudGetCurrentSceneIsPOT",
    "ShroudGetCurrentSceneIsPVP", "ShroudGetCurrentSceneMaxPlayerCount",
    "ShroudGetCurrentSceneName", "ShroudGetCurrentSceneNameRaw",
    "ShroudGetCurrentSceneOrientation", "ShroudGetDeckCardList", "ShroudGetDescriptionUnderMouse",
    "ShroudGetEquipmentIcons", "ShroudGetEquipmentItems", "ShroudGetEquipments",
    "ShroudGetFullScreen", "ShroudGetGameTime", "ShroudGetIdUnderMouse", "ShroudGetInputText",
    "ShroudGetInventory", "ShroudGetInventoryIcons", "ShroudGetInventoryItems", "ShroudGetKeyDown",
    "ShroudGetKindUnderMouse", "ShroudGetKnownRecipes", "ShroudGetLevelProgress",
    "ShroudGetNameUnderMouse", "ShroudGetNotifications", "ShroudGetOnKeyDown", "ShroudGetOnKeyUp",
    "ShroudGetParentID", "ShroudGetParentObjectKind", "ShroudGetPartyMember",
    "ShroudGetPartyMemberCount", "ShroudGetPartyMemberCountInScene",
    "ShroudGetPartyMemberCurrentFocus", "ShroudGetPartyMemberCurrentFocusInScene",
    "ShroudGetPartyMemberCurrentHealth", "ShroudGetPartyMemberCurrentHealthInScene",
    "ShroudGetPartyMemberMaxFocus", "ShroudGetPartyMemberMaxFocusInScene",
    "ShroudGetPartyMemberMaxHealth", "ShroudGetPartyMemberMaxHealthInScene",
    "ShroudGetPartyMemberName", "ShroudGetPartyMemberNamesInScene", "ShroudGetPetBuff",
    "ShroudGetPetInfo", "ShroudGetPlayerBuff", "ShroudGetPlayerCombatMode",
    "ShroudGetPlayerCompassHeading", "ShroudGetPlayerName", "ShroudGetPlayerOrientation",
    "ShroudGetPooledAdventurerExperience", "ShroudGetPooledProducerExperience",
    "ShroudGetPosition", "ShroudGetResurrectTimeRemaining", "ShroudGetSavedVar",
    "ShroudGetSceneCap", "ShroudGetSceneInfo", "ShroudGetScreenX", "ShroudGetScreenY",
    "ShroudGetSkill", "ShroudGetSkillIcon", "ShroudGetSkills", "ShroudGetSocialSummary",
    "ShroudGetSpecializations", "ShroudGetStatCount", "ShroudGetStatDescriptionByNumber",
    "ShroudGetStatNameByNumber", "ShroudGetStatValueByName", "ShroudGetStatValueByNumber",
    "ShroudGetTargetBuff", "ShroudGetTargetBuffCount", "ShroudGetTargetBuffDescription",
    "ShroudGetTargetBuffIcon", "ShroudGetTargetBuffName", "ShroudGetTargetBuffTimeRemaining",
    "ShroudGetTargetBuffTooltip", "ShroudGetTargetCurrent", "ShroudGetTargetCurrentFocus",
    "ShroudGetTargetCurrentHealth", "ShroudGetTargetId", "ShroudGetTargetMaxFocus",
    "ShroudGetTargetMaxHealth", "ShroudGetTargetName", "ShroudGetTargetStatValueBy",
    "ShroudGetTargetStatValueByName", "ShroudGetTargetStatValueByNumber", "ShroudGetTasks",
    "ShroudGetTextureSize", "ShroudGetTitles", "ShroudGetToggle",
    "ShroudGetTotalAdventurerExperience", "ShroudGetTotalProducerExperience", "ShroudGetWeather",
    "ShroudGUILabel", "ShroudGUITooltip", "ShroudHasInkVariable", "ShroudHasTarget",
    "ShroudHideLuaUI", "ShroudHideObject", "ShroudHttpGet", "ShroudIsChannelPlaying",
    "ShroudIsCharacterSheetActive", "ShroudIsPlayerDead", "ShroudIsStatVisible",
    "ShroudIsTargetDead", "ShroudIsTargetHealthHidden", "ShroudIsUIActive", "ShroudIsWindowOpen",
    "ShroudListPeriodics", "ShroudListSound", "ShroudListSoundReset", "ShroudListStockWindows",
    "ShroudLoadInkVariable", "ShroudLoadSound", "ShroudLoadTexture", "ShroudLuaApiVersion",
    "ShroudLuaPath", "ShroudMinMaxSize", "ShroudModifyImage", "ShroudModifyText", "ShroudMouseX",
    "ShroudMouseY", "ShroudPlayEmote", "ShroudPlayEmoteText", "ShroudPlayerCurrentFocus",
    "ShroudPlayerCurrentHealth", "ShroudPlayerGold", "ShroudPlayerX", "ShroudPlayerY",
    "ShroudPlayerZ", "ShroudPlaySound", "ShroudPlaySoundChannel", "ShroudRaycastObject",
    "ShroudRealDeltaTime", "ShroudRegisterPeriodic", "ShroudRemovePeriodic", "ShroudRotateObject",
    "ShroudSaveInkVariable", "ShroudSceneMusic", "ShroudServerTime", "ShroudSetAnchorMax",
    "ShroudSetAnchorMin", "ShroudSetBeacon", "ShroudSetButton", "ShroudSetButtonColor",
    "ShroudSetButtonImage", "ShroudSetButtonParent", "ShroudSetButtonTransition",
    "ShroudSetClickListener", "ShroudSetColor", "ShroudSetDragguable", "ShroudSetFontSize",
    "ShroudSetImageParent", "ShroudSetInOutListener", "ShroudSetInput",
    "ShroudSetInputBackgroundColor", "ShroudSetInputCharacterLimit", "ShroudSetInputContentType",
    "ShroudSetInputReadonly", "ShroudSetInputText", "ShroudSetMask", "ShroudSetPanelParent",
    "ShroudSetParent", "ShroudSetPivot", "ShroudSetPlaceholderText", "ShroudSetPosition",
    "ShroudSetResizable", "ShroudSetSavedVar", "ShroudSetScale", "ShroudSetSize",
    "ShroudSetTextAlignment", "ShroudSetTextParent", "ShroudSetTextureClamp", "ShroudSetToggle",
    "ShroudSetToggleReadonly", "ShroudSetTransparency", "ShroudShow", "ShroudShowLuaUI",
    "ShroudShowObject", "ShroudStopFX", "ShroudStopSound", "ShroudStopUISound", "ShroudSwitchDeck",
    "ShroudTime", "ShroudToggleWindow", "ShroudUIButton", "ShroudUIImage", "ShroudUIInput",
    "ShroudUIPanel", "ShroudUIText", "ShroudUIToggle", "ShroudUnsetClickListener",
    "ShroudUnsetDragguable", "ShroudUnsetInOutListener", "ShroudUnsetMask",
    "ShroudUseLuaConsoleForPrint", "ShroudWorldToScreenPoint",
}
