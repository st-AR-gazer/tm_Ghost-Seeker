namespace RecordScrubber {
    namespace Playback {
        const string unlockMarker = IO::FromStorageFolder("unlock.pending");
        int interruptedUnlocks = 0;
        bool unlocking = false;
        uint failedUnlockVersion = 0xffffffff;
        int unlockTargetMs;
        uint unlockVersion;

        int ReadUnlockMarker() {
            if (!IO::FileExists(unlockMarker)) return 0;
            try {
                string count = _IO::File::ReadFileToEnd(unlockMarker).Trim();
                if (Regex::IsMatch(count, "^[1-9][0-9]{0,8}$")) return Text::ParseInt(count);
            } catch {
                log(
                    "Could not read unlock marker: " + getExceptionInfo(),
                    LogLevel::Warning,
                    16,
                    "RecordScrubber::Playback::ReadUnlockMarker"
                );
            }
            return 1;
        }

        string UnlockWarning() {
            if (interruptedUnlocks == 1) return "The game may have crashed during the last timeline unlock.";
            if (interruptedUnlocks == 2) return "The game may have crashed twice during timeline unlock.";
            return "The game may have crashed " + interruptedUnlocks + " times during timeline unlock.";
        }

        string UnlockStatus(bool canUnlock) {
#if DEPENDENCY_GHOSTS_PP
            if (GhostsPlus::Ready()) {
                if (unlocking) return "Unlocking with Ghosts++...";
                if (canUnlock) {
                    return interruptedUnlocks > 0 ?
                        UnlockWarning() + " Drag to confirm a retry." :
                        "Drag into yellow to advance the map clock with Ghosts++.";
                }
                if (failedUnlockVersion == rangeVersion) return "Ghosts++ could not unlock this timeline.";
                return "Ghosts++ cannot unlock this session.";
            }
            if (GhostsPlus::importsFailed) return "Ghosts++ integration failed. Check the plugin versions and reload Record Scrubber.";
            if (GhostsPlus::Enabled()) return "Ghosts++ blocked timeline unlock because this game version is unverified.";
#endif
            return "Timeline unlock requires Ghosts++.";
        }

        bool CanUnlock(CSmArenaRulesMode@ mode) {
#if DEPENDENCY_GHOSTS_PP
            if (failedUnlockVersion == rangeVersion ||
                !CanScrub(mode) ||
                !HasSingleTarget() ||
                GetApp().Editor !is null ||
                cast<CSmArenaClient>(GetApp().CurrentPlayground) is null ||
                !Permissions::ViewRecords() ||
                !Permissions::PlayRecords()
            ) return false;
            return GhostsPlus::AllowsUnlock(mode);
#else
            return false;
#endif
        }

#if DEPENDENCY_GHOSTS_PP
        void BeginUnlock() {
            unlocking = true;
            startnew(UnlockAndScrub);
        }

        void UnlockAndScrub() {
            auto mode = cast<CSmArenaRulesMode>(GetApp().PlaygroundScript);
            if (!App::enabled ||
                unlockVersion != rangeVersion ||
                !CanUnlock(mode)
            ) {
                unlocking = false;
                return;
            }

            if (unlockTargetMs <= ScrubLimit(mode)) {
                unlocking = false;
                JumpTo(mode, unlockTargetMs);
                return;
            }

            int previousPause = pausedMs;
            bool ready = false;
            try {
                _IO::File::WriteFile(unlockMarker, tostring(interruptedUnlocks + 1));
                ready = IO::FileExists(unlockMarker);
            } catch {
                log(
                    "Could not write unlock marker: " + getExceptionInfo(),
                    LogLevel::Warning,
                    94,
                    "RecordScrubber::Playback::UnlockAndScrub"
                );
            }
            if (ready) GhostsPlus::Unlock(mode);

            if (App::enabled &&
                unlockVersion == rangeVersion &&
                CanScrub(mode) &&
                HasSingleTarget()
            ) {
                pausedMs = previousPause;
                if (GhostsPlus::importsFailed) {
                    UI::ShowNotification(
                        pluginName,
                        UnlockStatus(false)
                    );
                } else if (!ready || unlockTargetMs > ScrubLimit(mode)) {
                    failedUnlockVersion = rangeVersion;
                    UI::ShowNotification(
                        pluginName,
                        ready ?
                            "Ghosts++ could not reach the requested time." :
                            "Could not save the unlock safety marker."
                    );
                } else {
                    JumpTo(mode, unlockTargetMs);
                }
            }
            unlocking = false;
            if (ready) {
                try {
                    IO::Delete(unlockMarker);
                } catch {
                    log(
                        "Could not clear unlock marker: " + getExceptionInfo(),
                        LogLevel::Warning,
                        131,
                        "RecordScrubber::Playback::UnlockAndScrub"
                    );
                }
                interruptedUnlocks = ReadUnlockMarker();
            }
        }
#endif
    }
}
