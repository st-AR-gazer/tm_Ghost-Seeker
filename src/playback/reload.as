namespace GhostSkimmer {
    namespace Playback {
        bool reloadPending = false;
        const uint reloadWindowMs = 10000;

        bool IsCurrentSession(Json::Value@ state, CSmArenaRulesMode@ mode) {
            return GetApp().RootMap !is null &&
                   HasSingleTarget() &&
                   string(state["map"]) == GetApp().RootMap.MapInfo.MapUid &&
                   Time::Now - uint64(state["saved"]) <= reloadWindowMs &&
                   mode.Now - uint(state["now"]) <= reloadWindowMs;
        }

        void SavePlayback() {
            if (durationMs == 0 || GetApp().RootMap is null) return;
            auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
            if (!CanSeek(mode) || !HasSingleTarget()) return;
            try {
                Json::Value state = Json::Object();
                state["map"] = GetApp().RootMap.MapInfo.MapUid;
                state["saved"] = Time::Now;
                state["now"] = mode.Now;
                state["id"] = current.id;
                state["name"] = current.name;
                state["duration"] = durationMs;
                state["start"] = mode is clockMode ? startMs :-1;
                state["paused"] = pausedMs;
                state["controlled"] = controlsClock;
                state["loopStart"] = loopStartMs;
                state["loopSpan"] = loopSpanMs;
                state["section"] = sectionIndex;
                state["original"] = originalStartMs;
                Json::ToFile(IO::FromStorageFolder("reload.json"), state);
            } catch {
                log(
                    "Could not save ghost playback: " + getExceptionInfo(),
                    LogLevel::Warning,
                    35,
                    "GhostSkimmer::Playback::SavePlayback"
                );
            }
        }

        CGameGhostScript@ RestorePlayback(
            CSmArenaRulesMode@ mode,
            const array<CGameGhostScript@> &in runs,
            CGameGhostScript@ live
        ) {
            reloadPending = false;
            string path = IO::FromStorageFolder("reload.json");
            if (!IO::FileExists(path)) return live;
            try {
                auto state = Json::FromFile(path);
                IO::Delete(path);
                if (!IsCurrentSession(state, mode)) return live;
                uint id = uint(state["id"]);
                auto ghost = live is null ? FindRun(runs, id) : live;
                int duration = ReadDuration(ghost);
                if (ghost is null ||
                    ghost.Id.Value != id ||
                    ghost.Nickname != string(state["name"]) ||
                    duration != int(state["duration"])
                ) return live;

                int start = int(state["start"]);
                int span = int(state["loopSpan"]);
                int first = int(state["loopStart"]);
                int paused = int(state["paused"]);
                if (startMs >= 0 ||
                    start < 0 ||
                    start > int(mode.Now) ||
                    paused < -1 ||
                    paused > duration ||
                    span < 0 ||
                    span > duration ||
                    first < 0 ||
                    first > duration - span
                ) return ghost;

                bool controlled = bool(state["controlled"]);
                int section = int(state["section"]);
                int original = int(state["original"]);
                RecordStart(mode, start);
                pausedMs = paused;
                controlsClock = controlled;
                loopStartMs = first;
                loopSpanMs = span;
                sectionIndex = section;
                originalStartMs = original;
                return ghost;
            } catch {
                log(
                    "Could not restore ghost playback: " + getExceptionInfo(),
                    LogLevel::Warning,
                    92,
                    "GhostSkimmer::Playback::SavePlayback"
                );
                return live;
            }
        }
    }
}
