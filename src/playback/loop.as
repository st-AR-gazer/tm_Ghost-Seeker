namespace RecordScrubber {
    namespace Playback {
        const int finishLeadMs = 60;
        int loopStartMs = 0;
        int loopSpanMs = 0;

        int ZoomSpanMs() {
            return Math::Clamp(durationMs / 4, 1, 10000);
        }

        bool StartSection(CSmArenaRulesMode@ mode, int timeMs) {
            if (checkpoints.IsEmpty()) {
                int span = ZoomSpanMs();
                int start = Math::Clamp(timeMs - span / 2, 0, durationMs - span);
                return StartLoop(mode, start, start + span);
            }
            int firstMs = 0;
            for (uint i = 0; i < checkpoints.Length; i++) {
                if (checkpoints[i] > timeMs) return StartLoop(mode, firstMs, checkpoints[i]);
                firstMs = checkpoints[i];
            }
            return StartLoop(mode, firstMs, durationMs);
        }

        bool StartLoop(CSmArenaRulesMode@ mode, int firstMs, int endMs) {
            if (!CanScrub(mode) ||
                firstMs < 0 ||
                firstMs > ScrubLimit(mode) ||
                endMs <= firstMs ||
                endMs > durationMs
            ) return false;

            loopStartMs = firstMs;
            loopSpanMs = endMs - firstMs;
            pausedMs = -1;
            Scrub(mode, firstMs);
            return true;
        }

        void StopLoop() {
            loopStartMs = 0;
            loopSpanMs = 0;
        }

        int get_loopEndMs() {
            return loopStartMs + loopSpanMs;
        }

        void MoveLoop(CSmArenaRulesMode@ mode, int firstMs) {
            if (firstMs == loopStartMs || firstMs > ScrubLimit(mode)) return;
            loopStartMs = Math::Clamp(firstMs, 0, durationMs - loopSpanMs);
            int positionMs = Position(int(mode.Now));
            if (positionMs < loopStartMs || positionMs >= loopEndMs) Scrub(mode, loopStartMs);
        }

        void UpdateLoop(CSmArenaRulesMode@ mode) {
            if (durationMs == 0) return;
            bool lostTarget = LostTarget();
            if (clockMode !is mode || startMs < 0) {
                if (lostTarget) Scrub(mode, 0);
                return;
            }

            if (pausedMs >= 0) return;
            int positionMs = int(mode.Now) - startMs;
            int leadMs = Math::Min(finishLeadMs, (loopSpanMs > 0 ? loopSpanMs : durationMs) / 4);
            if (loopSpanMs == 0) {
                if (positionMs >= durationMs - leadMs || (lostTarget && positionMs > 0)) Scrub(mode, 0);
                return;
            }

            int elapsedMs = positionMs - loopStartMs;
            if (loopEndMs != durationMs) leadMs = 0;
            if (elapsedMs < 0 || lostTarget) {
                Scrub(mode, loopStartMs);
            } else if (elapsedMs >= loopSpanMs - leadMs) {
                Scrub(mode, loopStartMs + elapsedMs % (loopSpanMs - leadMs));
            }
        }
    }
}
