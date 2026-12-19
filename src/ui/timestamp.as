namespace GhostSeeker {
    namespace Ui {
        bool editingTime = false;
        bool focusTime = false;
        uint editVersion = 0;
        string timeInput;
        string timeError;

        int ParseTimestamp(const string &in input) {
            string text = input.Trim().Replace(",", ".");
            if (text.Length == 0 || text.Length > 16) return -1;

            auto parts = text.Split(".");
            if (parts.Length > 2) return -1;
            int fractionMs = 0;
            if (parts.Length == 2) {
                if (!Regex::IsMatch(parts[1], "^[0-9]{1,3}$")) return -1;
                fractionMs = Text::ParseInt((parts[1] + "00").SubStr(0, 3));
            }

            auto fields = parts[0].Split(":");
            if (fields.Length > 3) return -1;
            int64 seconds = 0;
            for (uint i = 0; i < fields.Length; i++) {
                if (!Regex::IsMatch(fields[i], "^[0-9]{1,7}$")) return -1;
                int value = Text::ParseInt(fields[i]);
                if (i > 0 && (fields[i].Length > 2 || value >= 60)) return -1;
                seconds = seconds * 60 + value;
            }

            int64 timeMs = seconds * 1000 + fractionMs;
            return timeMs <= 0x7fffffff ? int(timeMs) :-1;
        }

        void RenderTimestamp(CSmArenaRulesMode@ mode, int positionMs) {
            if (editVersion != Playback::rangeVersion) editingTime = false;
            if (!editingTime) {
                string label = positionMs < 0 ? "-:--.---" : Time::Format(positionMs);
                UI::PushStyleColor(UI::Col::Button, vec4(0));
                bool clicked = UI::Button(label + "###seek-time-button");
                UI::PopStyleColor();
                if (UI::IsItemHovered()) UI::SetTooltip("Click to seek by time");
                if (clicked) {
                    timeInput = positionMs < 0 ? "" : Time::Format(positionMs);
                    timeError = "";
                    editVersion = Playback::rangeVersion;
                    editingTime = true;
                    focusTime = true;
                }
                return;
            }

            if (focusTime) UI::SetKeyboardFocusHere();
            focusTime = false;
            UI::SetNextItemWidth(105);
            bool submitted = false;
            auto flags = UI::InputTextFlags::AutoSelectAll | UI::InputTextFlags::EnterReturnsTrue;
            string value = UI::InputText("##seek-time", timeInput, submitted, flags);
            if (value != timeInput) timeError = "";
            timeInput = value;
            if (UI::IsKeyPressed(UI::Key::Escape)) {
                editingTime = false;
            } else if (submitted) {
                SubmitTimestamp(mode);
            } else if (UI::IsItemDeactivated()) {
                editingTime = false;
            }
            if (editingTime && timeError.Length > 0) UI::SetTooltip(timeError);
        }

        void SubmitTimestamp(CSmArenaRulesMode@ mode) {
            int targetMs = ParseTimestamp(timeInput);
            int limitMs = Math::Min(Playback::durationMs, int(mode.Now));
            if (targetMs < 0 || targetMs > limitMs) {
                timeError = targetMs < 0 ? "Enter seconds or m:ss.mmm" : "Latest time: " + Time::Format(limitMs);
                focusTime = true;
                return;
            }

            int startMs = Playback::loopStartMs;
            if (Playback::loopSpanMs > 0 && (targetMs < startMs || targetMs >= startMs + Playback::loopSpanMs)) {
                Playback::StopLoop();
                zoomStartMs = -1;
            }
            Playback::Seek(mode, targetMs);
            editingTime = false;
        }
    }
}
