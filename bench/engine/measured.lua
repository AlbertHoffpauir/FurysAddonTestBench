-- measured.lua: where the game's documentation and the game itself disagree, as measured in the game on Dec 27, 2026
-- (game version 12.1.7). The documentation lists these 50 methods; in the game the objects do not have them, so a call
-- is an error there ("attempt to call method ... (a nil value)") and must be one here.
local E = ...
local R = E.real
local C = E.controls
local MISSING = {
    BackdropControl = { "SetCenterTextureFileName", "SetEdgeTextureFileName" },
    Control = { "SetControlAlpha", "SetControlScale" },
    LabelControl = { "GetControlColor", "SetControlColor" },
    TextureControl = { "GetControlColor", "GetTextureCoordsInPixels", "SetControlColor", "SetTextureFileName" },
    WindowManager = { "ConvertRGBToHSL", "ConvertRGBToHSV", "CopyToClipboard", "CreateFont", "EscapeMarkup",
        "GetAddOnManager", "GetAnimationManager", "GetCameraForward", "GetControlCreatingSourceCallSiteInfo",
        "GetControlCreatingSourceName", "GetFontStyleString", "GetInterfaceVerticalFieldOfView",
        "GetMinUICanvasHeight", "GetMinUICanvasWidth", "GetNumControlCreatingSourceCallSites",
        "GetNumControlCreatingSources", "GetScriptProfilerCFunctionInfo", "GetScriptProfilerClosureInfo",
        "GetScriptProfilerFrameNumRecords", "GetScriptProfilerGarbageCollectionInfo",
        "GetScriptProfilerNumCFunctions", "GetScriptProfilerNumClosures", "GetScriptProfilerNumFrames",
        "GetScriptProfilerNumGarbageCollectionTypes", "GetScriptProfilerNumUserEvents",
        "GetScriptProfilerRecordInfo", "GetScriptProfilerUserEventInfo", "GetUICustomScale", "GetUIGlobalScale",
        "GetUIMouseDeltas", "GetWindowManager", "IsScriptProfilerEnabled", "LocalizeString", "MouseIsInside",
        "MouseIsOver", "RecordScriptProfilerUserEvent", "RedirectTexture", "SetInterfaceVerticalFieldOfView",
        "StartScriptProfiler", "StopScriptProfiler" },
}
-- Methods the bench once offered that are in no documentation and in none of the game's own files. Two of them
-- (the label's) were asked for in the game and were not there; the rest go by the same reasoning.
local NEVER = {
    LabelControl = { "GetMaxLineCount", "GetWrapMode" },
    AnimationManager = { "GetAnimationFromVirtual", "IsAnimationTimelineDefined" },
    Control = { "GetResizeHandleSize", "IsMovable" },
    EditControl = { "IsEditEnabled" },
    TooltipControl = { "Appear", "ClearOwner", "HideImmediately" },
    WindowManager = { "GetAppRoot", "GetMaxUIScale", "GetMinUIScale" },
}
for _, lists in ipairs({ MISSING, NEVER }) do
    for class, list in R.pairs(lists) do
        local methods = C.methods[class]
        if methods then for _, name in ipairs(list) do R.rawset(methods, name, nil) end end
    end
end

-- MEASURED: these names are methods of the window manager only. As plain functions they do not exist in the game.
E.notGlobal = {}
for name in ([[CompareControlVisualOrder CreateCursor DestroyCursor GetControlAtCursor GetControlByName GetCursorPosition
    GetFocusControl GetHandler GetIMECandidate GetIMECandidatePageInfo GetMouseCursor GetMouseFocusControl
    GetMouseOverControl GetNumIMECandidates HasFocusControl IsChoosingIMECandidate IsHandlingHardwareEvent
    IsMouseOverWorld IsSecureRenderModeEnabled IsUsingCustomCandidateList LoadUntrustedString SetFocusByName SetHandler
    SetMouseCursor SetMouseFocusByName UpdateCursorPosition]]):gmatch("%S+") do
    E.notGlobal[name] = true
end
-- MEASURED: private in the game, though the documentation does not mark it.
E.docs.access.CopyToClipboard = "private"
