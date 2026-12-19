namespace GhostSkimmer {
    namespace Playback {
        const int finishLeadMs = 60;
        int loopStartMs = 0;
        int loopSpanMs = 0;

        bool StartSection(CSmArenaRulesMode@ mode, int timeMs) {
            if (checkpoints.Length == 0) return false;
            int firstMs = 0;
            for (uint i = 0; i < checkpoints.Length; i++) {
                if (checkpoints[i] > timeMs) return StartLoop(mode, firstMs, checkpoints[i]);
                firstMs = checkpoints[i];
            }
            return StartLoop(mode, firstMs, durationMs);
        }

        bool StartLoop(CSmArenaRulesMode@ mode, int firstMs, int endMs) {
            if (!CanSeek(mode) ||
                firstMs < 0 ||
                firstMs > SeekLimit(mode) ||
                endMs <= firstMs ||
                endMs > durationMs
            ) return false;

            loopStartMs = firstMs;
            loopSpanMs = endMs - firstMs;
            pausedMs = -1;
            Seek(mode, firstMs);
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
            if (firstMs == loopStartMs || firstMs > SeekLimit(mode)) return;
            loopStartMs = Math::Clamp(firstMs, 0, durationMs - loopSpanMs);
            int positionMs = Position(int(mode.Now));
            if (positionMs < loopStartMs || positionMs >= loopEndMs) Seek(mode, loopStartMs);
        }

        void UpdateLoop(CSmArenaRulesMode@ mode) {
            if (durationMs == 0) return;
            bool lostTarget = LostTarget();
            if (clockMode !is mode || startMs < 0) {
                if (lostTarget) Seek(mode, 0);
                return;
            }

            if (pausedMs >= 0) return;
            int positionMs = int(mode.Now) - startMs;
            int leadMs = Math::Min(finishLeadMs, (loopSpanMs > 0 ? loopSpanMs : durationMs) / 4);
            if (loopSpanMs == 0) {
                if (positionMs >= durationMs - leadMs || (lostTarget && positionMs > 0)) Seek(mode, 0);
                return;
            }

            int elapsedMs = positionMs - loopStartMs;
            if (loopEndMs != durationMs) leadMs = 0;
            if (elapsedMs < 0 || lostTarget) {
                Seek(mode, loopStartMs);
            } else if (elapsedMs >= loopSpanMs - leadMs) {
                Seek(mode, loopStartMs + elapsedMs % (loopSpanMs - leadMs));
            }
        }
    }
}
