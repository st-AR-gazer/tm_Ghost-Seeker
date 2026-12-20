#if DEPENDENCY_GHOSTS_PP
import bool IsPlayerDriving() from "Ghosts_PP";
import bool IsTimerUnlocked(CSmArenaRulesMode@ ps) from "Ghosts_PP";
import bool IsGameVersionSafe_GhostsPP() from "Ghosts_PP";
import void UnlockPlaygroundTimer(CSmArenaRulesMode@ ps) from "Ghosts_PP";
#endif

namespace RecordScrubber {
    namespace GhostsPlus {
#if DEPENDENCY_GHOSTS_PP
        bool importsFailed = false;

        void DisableImports(const string &in reason) {
            importsFailed = true;
            log(
                "Ghosts++ integration unavailable until reload: " + reason,
                LogLevel::Warning,
                15,
                "RecordScrubber::GhostsPlus::DisableImports"
            );
        }

        bool Enabled() {
            auto plugin = Meta::GetPluginFromID("ghosts-pp");
            return plugin !is null && plugin.Enabled;
        }

        bool Ready() {
            if (importsFailed || !Enabled()) return false;
            try {
                return IsGameVersionSafe_GhostsPP();
            } catch {
                DisableImports(getExceptionInfo());
                return false;
            }
        }
#endif

        bool TrySetStartTime(CSmArenaRulesMode@ mode, int startTime) {
#if DEPENDENCY_GHOSTS_PP
            if (Ready()) {
                try {
                    Ghosts_PP::Call_Ghosts_SetStartTime(mode, uint(startTime));
                    return true;
                } catch {
                    DisableImports(getExceptionInfo());
                }
            }
#endif
            return false;
        }

#if DEPENDENCY_GHOSTS_PP
        bool AllowsUnlock(CSmArenaRulesMode@ mode) {
            if (!Ready()) return false;
            try {
                return !IsTimerUnlocked(mode) && !IsPlayerDriving();
            } catch {
                DisableImports(getExceptionInfo());
                return false;
            }
        }

        void Unlock(CSmArenaRulesMode@ mode) {
            try {
                UnlockPlaygroundTimer(mode);
                for (int i = 0; i < 3; i++) yield();
            } catch {
                DisableImports(getExceptionInfo());
            }
        }

        Meta::PluginSetting@ hiddenScrubber;

        void HideScrubber() {
            auto plugin = Meta::GetPluginFromID("ghosts-pp");
            if (plugin is null || !plugin.Enabled) return;
            auto show = plugin.GetSetting("S_Scrubber");
            if (show is null ||
                show.Type != Meta::PluginSettingType::Bool ||
                !show.ReadBool()
            ) return;
            @hiddenScrubber = show;
            show.WriteBool(false);
        }

        void RestoreScrubber() {
            if (hiddenScrubber is null) return;
            hiddenScrubber.WriteBool(true);
            @hiddenScrubber = null;
        }
#endif
    }
}
