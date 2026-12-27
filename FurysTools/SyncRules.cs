// What each addon's saved file holds, by the name of the saved part inside the file. The addon's Rules.lua and the
// script version's FurysAccountSyncEngine.ps1 hold the same list.
using System;
using System.Collections.Generic;

namespace FurysTools
{
    enum RuleKind
    {
        Unknown,    // not on the list: skipped unless ticked
        Settings,   // the main's account-wide part goes to each account
        Except,     // the same, but some parts stay as each account has them
        Data,       // never copied: inventories, knowledge, history, guild data
        Own         // the game's own files, and what this tool replaces
    }

    sealed class SyncRule
    {
        public RuleKind Kind;
        public string[] Keep = new string[0];
        public string Why;
        public bool Harvest;   // HarvestMap's own layout

        static readonly Dictionary<string, SyncRule> Rules = Build();

        public static SyncRule For(string part)
        {
            SyncRule rule;
            if (Rules.TryGetValue(part, out rule)) return rule;
            // Fury's own addons keep their data and settings together, so they are never copied.
            if (part.StartsWith("Fury", StringComparison.Ordinal)) return new SyncRule { Kind = RuleKind.Data, Why = "data and settings are stored together" };
            return new SyncRule();
        }

        const string SettingsParts =
            "AddonSelectorSavedVars AdvancedFilters_Settings ArchiveHelperSavedVars " +
            "AsquartOsseinCageHelperSavedVariables AutoBindVariables AutoCategorySavedVars AutoCatRules " +
            "AutoInviteSettings AutoRecruitSavedVars BanditsCompanions_SavedVars BSCHTKASaved BUI_VARS " +
            "CombatInsightsSavedVariables CombatMetrics_Save CombatMetronomeSavedVars CrutchAlertsSavedVariables " +
            "DDPositions_Mirror_SavedVars DDPositions_SavedVars dolgubonslazysetcraftersavedvars " +
            "DryzlerElderGeekNetTauntSavedVariables FancyActionBarSV GroupFinderPlus_SavedVariables GroupManager_Data " +
            "HodorReflexesSavedVars HowToCloudrestVariables HowToKyneVariables HowToSunspireVariables ILeadListVars " +
            "InsatiableHungerBlocker_SV LBooks_SavedVariables LibCustomIconsSV LibScrollableMenu_SavedVars " +
            "LPNSavedVars MeterskullSettings MP_SavedGlobal NowhereVaultSecretSeekerSavedVars OSIStore " +
            "OsseinCageHelperSavedVariables PerfectPixel PerfectWeaveSV PersonalAssistant_SavedVariables " +
            "PersonalAssistantBanking_SavedVariables PersonalAssistantConsume_SavedVariables " +
            "PersonalAssistantIntegration_SavedVariables PersonalAssistantJunk_SavedVariables " +
            "PersonalAssistantLoot_SavedVariables PersonalAssistantRepair_SavedVariables " +
            "PersonalAssistantWorker_SavedVariables PotionMaker_Data PowerfulAssaultTrackerSavedVars " +
            "QcellDreadsailReefHelperSavedVariables QcellRockgroveHelperSavedVariables QuestMap_SavedVariables " +
            "RDLVars ResistOMeterSettings RNVars SanitysEdgeHelperSavedVariables StudsGroupFinderTweaksVars " +
            "SurveyZoneListSavedVariables Untaunted_Save VotansMiniMap_Data WhoPulledVariables WritWorthyVars";

        const string DataParts =
            "ArmoryStyleManagerData AutomateSavedVars AwesomeGuildStore_Data BUI_REPORTS CombatInsightsFightDataSV " +
            "CombatMetricsFightData CraftStore_Account CraftStore_Character DecoTrackSavedVars DSSTSavedVariables " +
            "EssentialHousingCommunitySavedVars FurnitureCatalogue_Settings IIFA_DATABASE LeoAltholicSavedVariables " +
            "LibCharacterKnowledgeData LibCustomNamesSV LibDebugLoggerLog LibDebugLoggerSettings " +
            "LibHistoire_GuildHistoryCache LibHistoire_Settings MP_ChestData MP_ThievesTrove PithkaSavedVariables " +
            "SUPERSTAR USPF_Settings WPamA_SV_Debug WPamA_SV_Main ZO_InternalIngame_SavedVariables";

        const string OwnParts = "FurysAccountSync_SV ZO_Pregame_SavedVariables";

        static Dictionary<string, SyncRule> Build()
        {
            var all = new Dictionary<string, SyncRule>(StringComparer.OrdinalIgnoreCase);
            foreach (string part in SettingsParts.Split(' ')) all.Add(part, new SyncRule { Kind = RuleKind.Settings });
            foreach (string part in DataParts.Split(' ')) all.Add(part, new SyncRule { Kind = RuleKind.Data });
            foreach (string part in OwnParts.Split(' ')) all.Add(part, new SyncRule { Kind = RuleKind.Own });
            all.Add("Harvest_SavedVars", new SyncRule { Kind = RuleKind.Settings, Harvest = true });
            all.Add("FCOItemSaver_Settings", new SyncRule { Kind = RuleKind.Data, Why = "item markers and settings are stored together" });
            all.Add("AccountSettings_SV", new SyncRule { Kind = RuleKind.Own, Why = "Synced Account Settings, which this replaces" });
            all.Add("ZO_Ingame_SavedVariables", new SyncRule { Kind = RuleKind.Own, Why = "base game: use the chat and window option" });

            AddExcept(all, "BeamMeUp_SV", "portCounterPerZone", "lastPortedZones", "savedGold", "initialTimeStamp",
                "houseFurnitureCount_LII", "lastofflineReminder");
            AddExcept(all, "CSPSSavedVariables", "charData");
            AddExcept(all, "DolgubonsWritCrafterSavedVars", "rewards", "craftLog", "writLocations", "skipItemQuests", "totalCraftsCount");
            AddExcept(all, "EzStalking_SavedVars", "log");
            AddExcept(all, "MagicCarpetSavedVars", "EarnedTrophies", "LastOogyBoogy");
            AddExcept(all, "MagicSorter", "Data");
            AddExcept(all, "PCHAT_OPTS", "LineStrings", "history");
            AddExcept(all, "PortToFriendsHouseVars", "myHousesFavorites");
            AddExcept(all, "ResearchAssistant_Settings_Server", "acquiredTraits", "blacksmithCharacter", "clothierCharacter",
                "leatherworkerCharacter", "weaponsmithCharacter", "woodworkingCharacter", "jewelryCraftingCharacter");
            AddExcept(all, "SkillLinesSavedVars", "NA Megaserver", "EU Megaserver");
            AddExcept(all, "TamrielTradeCentreVars", "NAData", "EUData");
            AddExcept(all, "WizardsWardrobeSV", "accountWideStorage");
            AddExcept(all, "XLGearBankerSavedVariables", "gearSetList", "pages", "displayingSet", "displayingPage");
            return all;
        }

        static void AddExcept(Dictionary<string, SyncRule> all, string part, params string[] keep)
        {
            all.Add(part, new SyncRule { Kind = RuleKind.Except, Keep = keep });
        }
    }
}
