namespace GhostSkimmer {
    namespace Playback {
        Json::Value@ pending;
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
                state["id"] = recordingId;
                state["name"] = recordingName;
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

        void LoadPlayback() {
            string path = IO::FromStorageFolder("reload.json");
            if (!IO::FileExists(path)) return;
            try {
                auto state = Json::FromFile(path);
                IO::Delete(path);
                auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
                if (!CanSeek(mode) || !IsCurrentSession(state, mode)) return;
                int duration = int(state["duration"]);
                int span = int(state["loopSpan"]);
                int first = int(state["loopStart"]);
                int paused = int(state["paused"]);
                if (duration <= 0 ||
                    paused < -1 ||
                    paused > duration ||
                    span < 0 ||
                    span > duration ||
                    first < 0 ||
                    first > duration - span
                ) return;
                recordingName = string(state["name"]);
                recordingId = uint(state["id"]);
                @pending = state;
            } catch {
                log(
                    "Could not read ghost playback: " + getExceptionInfo(),
                    LogLevel::Warning,
                    68,
                    "GhostSkimmer::Playback::LoadPlayback"
                );
            }
        }

        void RestorePlayback(CSmArenaRulesMode@ mode) {
            auto state = pending;
            @pending = null;
            if (startMs >= 0) return;

            if (!IsCurrentSession(state, mode) ||
                uint(state["id"]) != recordingId ||
                string(state["name"]) != recordingName ||
                int(state["duration"]) != durationMs
            ) return;

            int start = int(state["start"]);
            if (start < 0 || start > int(mode.Now)) return;
            RecordStart(mode, start);
            pausedMs = int(state["paused"]);
            controlsClock = bool(state["controlled"]);
            loopStartMs = int(state["loopStart"]);
            loopSpanMs = int(state["loopSpan"]);
            sectionIndex = int(state["section"]);
            originalStartMs = int(state["original"]);
            if (pausedMs >= 0) Seek(mode, pausedMs);
        }
    }
}
