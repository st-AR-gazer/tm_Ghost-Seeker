namespace GhostSkimmer {
    namespace Playback {
        const uint noGhost = 0xffffffff;
        uint instanceId = noGhost;
        Recording@ current;
        Recording@ preferred;
        array<Recording@> choices;

        class Recording {
            uint id;
            string name;
            int duration;

            Recording(CGameGhostScript@ ghost) {
                id = ghost.Id.Value;
                name = ghost.Nickname;
                duration = ReadDuration(ghost);
            }

            bool Matches(CGameGhostScript@ ghost) const {
                return id == ghost.Id.Value && name == ghost.Nickname && duration == ReadDuration(ghost);
            }
        }

        int get_durationMs() {
            return current is null ? 0 : current.duration;
        }

        void ReleasePlayback() {
            controlsClock = false;
            hadTarget = false;
            pausedMs = -1;
            StopLoop();
        }

        void ClearTarget() {
            reloadPending = false;
            instanceId = noGhost;
            @preferred = null;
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

        CGameGhostScript@ FindRun(const array<CGameGhostScript@> &in runs, uint id) {
            for (uint i = 0; i < runs.Length; i++) {
                if (runs[i].Id.Value == id) return runs[i];
            }
            return null;
        }

        void CollectRuns(CGameDataFileManagerScript@ files, array<CGameGhostScript@> &inout runs) {
            if (files is null) return;
            for (uint i = 0; i < files.Ghosts.Length; i++) {
                auto ghost = files.Ghosts[i];
                if (ReadDuration(ghost) == 0 || FindRun(runs, ghost.Id.Value) !is null) continue;
                runs.InsertLast(ghost);
            }
        }

        CGameGhostScript@ ResolveTarget(CSmArenaRulesMode@ mode) {
            choices.Resize(0);
            array<CGameGhostScript@> runs;
            CollectRuns(mode.DataFileMgr, runs);
            auto client = GetApp().Network.ClientManiaAppPlayground;
            if (client !is null && client.DataFileMgr !is mode.DataFileMgr) CollectRuns(client.DataFileMgr, runs);
            if (runs.IsEmpty()) return null;
            bool single = runs.Length == 1;
            if (!single && preferred !is null) {
                auto ghost = FindRun(runs, preferred.id);
                if (ghost !is null && preferred.Matches(ghost)) return ghost;
            }
            @preferred = null;
            auto match = single ? runs[0] : MatchSpectator(mode, runs);
            if (reloadPending) @match = RestorePlayback(mode, runs, match);
            if (match !is null) {
                if (!single) @preferred = Recording(match);
                return match;
            }
            for (uint i = 0; i < runs.Length; i++) {
                choices.InsertLast(Recording(runs[i]));
            }
            return null;
        }
    }
}
