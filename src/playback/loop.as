namespace GhostSeeker {
    namespace Playback {
        const int finishLeadMs = 60;
        int loopStartMs = 0;
        int loopSpanMs = 0;
        int originalStartMs = 0;
        int sectionIndex = -1;
        uint loopVersion = 0;

        int Boundary(uint index) {
            if (index == 0) return 0;
            if (index > checkpoints.Length) return durationMs;
            return checkpoints[index - 1];
        }

        bool StartSection(CSmArenaRulesMode@ mode, int timeMs) {
            if (checkpoints.Length == 0) return false;
            uint index = 0;
            while (index < checkpoints.Length && checkpoints[index] <= timeMs) {
                index++;
            }
            return StartLoop(mode, Boundary(index), Boundary(index + 1), int(index));
        }

        bool StartLoop(CSmArenaRulesMode@ mode, int firstMs, int endMs, int index = -1) {
            if (!CanSeek(mode) || mode !is GetApp().PlaygroundScript) return false;
            if (firstMs < 0 ||
                endMs <= firstMs ||
                endMs > durationMs ||
                firstMs > int(mode.Now)
            ) return false;

            sectionIndex = index;
            originalStartMs = firstMs;
            loopStartMs = firstMs;
            loopSpanMs = endMs - firstMs;
            loopVersion = rangeVersion;
            pausedMs = -1;
            Seek(mode, firstMs);
            return true;
        }

        void StopLoop() {
            loopStartMs = 0;
            loopSpanMs = 0;
        }

        void MoveLoop(CSmArenaRulesMode@ mode, int firstMs) {
            if (firstMs == loopStartMs || firstMs > int(mode.Now)) return;
            loopStartMs = Math::Clamp(firstMs, 0, durationMs - loopSpanMs);
            int positionMs = Position(int(mode.Now));
            if (positionMs < loopStartMs || positionMs >= loopStartMs + loopSpanMs) Seek(mode, loopStartMs);
        }

        void UpdateLoop(CSmArenaRulesMode@ mode) {
            if (durationMs == 0) return;
            bool lostTarget = LostTarget();
            if (clockMode !is mode || startMs < 0) {
                if (lostTarget) Seek(mode, 0);
                return;
            }

            int positionMs = int(mode.Now) - startMs;
            if (loopSpanMs == 0) {
                int restartMs = durationMs - Math::Min(finishLeadMs, durationMs / 4);
                if (pausedMs < 0 && (positionMs >= restartMs || (lostTarget && positionMs > 0))) {
                    Seek(mode, 0);
                }
                return;
            }
            bool sectionChanged = sectionIndex >= 0 &&
                                  (Boundary(uint(sectionIndex)) != originalStartMs ||
                                   Boundary(uint(sectionIndex + 1)) != originalStartMs + loopSpanMs);
            if (loopVersion != rangeVersion || sectionChanged) {
                StopLoop();
                return;
            }
            if (pausedMs >= 0) return;

            int elapsedMs = positionMs - loopStartMs;
            int leadMs = loopStartMs + loopSpanMs == durationMs ? Math::Min(finishLeadMs, loopSpanMs / 4) : 0;
            if (elapsedMs < 0 || lostTarget) {
                Seek(mode, loopStartMs);
            } else if (elapsedMs >= loopSpanMs - leadMs) {
                Seek(mode, loopStartMs + elapsedMs % (loopSpanMs - leadMs));
            }
        }
    }
}
