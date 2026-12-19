namespace GhostScout {
    namespace Playback {
        int playgroundIndex = 0;
        int clientIndex = 0;

        void Update() {
            auto script = GetApp().PlaygroundScript;
            if (GetApp().CurrentPlayground is null) {
                Reset();
                return;
            }

            if (script is null || script.DataFileMgr is null) playgroundIndex = 0;
            if (GetClientFiles() is null) clientIndex = 0;
            if (!IsForcedSpectator(script)) seekMs = 0;
        }

        bool IsForcedSpectator(CGamePlaygroundScript@ script) {
            if (script is null || script.UIManager is null) return false;
            auto config = script.UIManager.UIAll;
            return config !is null && config.ForceSpectator;
        }

        void Reset() {
            playgroundIndex = 0;
            clientIndex = 0;
            seekMs = 0;
        }

        CGameDataFileManagerScript@ GetClientFiles() {
            auto network = GetApp().Network;
            if (network is null || network.ClientManiaAppPlayground is null) return null;
            return network.ClientManiaAppPlayground.DataFileMgr;
        }

        CSmScriptPlayer@ GetLocalPlayer() {
            auto app = GetApp();
            auto playground = app.CurrentPlayground;
            if (playground is null || playground.GameTerminals.Length == 0 || app.LocalPlayerInfo is null) return null;

            auto terminal = playground.GameTerminals[0];
            if (terminal is null) return null;

            auto player = cast<CSmPlayer>(terminal.ControlledPlayer);
            if (player is null || player.User !is app.LocalPlayerInfo) return null;
            return cast<CSmScriptPlayer>(player.ScriptAPI);
        }

        void InspectRun(CSmArenaRulesMode@ mode, CSmScriptPlayer@ player) {
            auto files = mode.DataFileMgr;
            if (files is null) return;

            auto recording = mode.Ghost_RetrieveFromPlayer2(player, false);
            if (recording is null) {
                NotifyWarning("No recording available for this run.");
                return;
            }

            auto id = recording.Id;
            int durationMs = ReadDuration(recording);
            uint splits = recording.Result is null ? 0 : recording.Result.Checkpoints.Length;
            files.Ghost_Release(id);

            string time = durationMs > 0 ? Time::Format(durationMs) : "No finish time";
            NotifyInfo("Current run: " + time + " (" + splits + " splits)");
        }
    }
}
