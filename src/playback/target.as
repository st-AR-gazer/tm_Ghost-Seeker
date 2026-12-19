namespace GhostSkimmer {
    namespace Playback {
        const uint noGhost = 0xffffffff;
        uint instanceId = noGhost;
        uint recordingId = noGhost;
        string recordingName;
        array<uint> runIds;
        array<string> choices;

        void ReleasePlayback() {
            controlsClock = false;
            hadTarget = false;
            pausedMs = -1;
            StopLoop();
        }

        void ClearTarget() {
            @pending = null;
            instanceId = noGhost;
            recordingId = noGhost;
            recordingName = "";
            runIds.Resize(0);
            choices.Resize(0);
        }

        bool ObserveTarget(CMwStack &in stack, CMwNod@ node) {
            auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
            if (mode is null ||
                mode.UIManager is null ||
                node !is mode.UIManager.UIAll
            ) return true;
            uint id = stack.CurrentId(0).Value;
            if (id == instanceId) return true;

            ResetRange();
            instanceId = id;
            return true;
        }

        void CollectRuns(CGameDataFileManagerScript@ files, array<CGameGhostScript@> &inout runs) {
            if (files is null) return;
            for (uint i = 0; i < files.Ghosts.Length; i++) {
                auto ghost = files.Ghosts[i];
                if (ReadDuration(ghost) == 0 || runIds.Find(ghost.Id.Value) >= 0) continue;
                runIds.InsertLast(ghost.Id.Value);
                runs.InsertLast(ghost);
            }
        }

        CGameGhostScript@ ResolveTarget(CSmArenaRulesMode@ mode) {
            bool wasSingle = runIds.Length == 1;
            choices.Resize(0);
            runIds.Resize(0);
            array<CGameGhostScript@> runs;
            CollectRuns(mode.DataFileMgr, runs);
            auto client = GetApp().Network.ClientManiaAppPlayground;
            if (client !is null && client.DataFileMgr !is mode.DataFileMgr) CollectRuns(client.DataFileMgr, runs);
            if (runs.IsEmpty()) return null;
            if (runs.Length == 1) return runs[0];

            int index = runIds.Find(recordingId);
            if (!wasSingle && index >= 0) {
                if (recordingName.Length == 0) return runs[index];
                int expected = pending is null ? durationMs : int(pending["duration"]);
                if (runs[index].Nickname == recordingName && ReadDuration(runs[index]) == expected) return runs[index];
            }

            auto match = MatchSpectator(mode, runs);
            if (match !is null) return match;
            for (uint i = 0; i < runs.Length; i++) {
                choices.InsertLast(runs[i].Nickname + "  " + Time::Format(ReadDuration(runs[i])));
            }
            return null;
        }
    }
}
