namespace GhostSeeker {
    namespace Ui {
        uint dragVersion = 0;

        void RenderTimeline(CSmArenaRulesMode@ mode) {
            int durationMs = Playback::durationMs;
            int positionMs = Playback::Position(int(mode.Now));
            if (UI::Button(Icons::Undo + "##restart")) Playback::Seek(mode, 0);
            if (UI::IsItemHovered()) UI::SetTooltip("Restart all playing ghosts");

            UI::SameLine();
            UI::Text(positionMs < 0 ? "-:--.---" : Time::Format(positionMs));
            UI::SameLine();
            RenderTrack(mode, positionMs, durationMs);
            UI::SameLine();
            UI::TextDisabled(Time::Format(durationMs));
        }

        int TimeAt(float x, float left, float right, int durationMs) {
            float fraction = Math::Clamp((x - left) / (right - left), 0.0f, 1.0f);
            return int(double(fraction) * durationMs + 0.5);
        }

        void RenderTrack(CSmArenaRulesMode@ mode, int positionMs, int durationMs) {
            UI::InvisibleButton("##ghost-timeline", vec2(330, 24));
            vec4 rect = UI::GetItemRect();
            float radius = rect.w * 0.22f;
            float left = rect.x + radius;
            float right = rect.x + rect.z - radius;
            float y = rect.y + rect.w * 0.5f;
            if (right <= left) return;

            bool hovered = UI::IsItemHovered();
            bool clicked = UI::IsItemClicked();
            if (clicked) dragVersion = Playback::rangeVersion;
            bool dragging = UI::IsItemActive() && dragVersion == Playback::rangeVersion;
            if (hovered ||
                dragging ||
                clicked
            ) {
                int targetMs = TimeAt(UI::GetMousePos().x, left, right, durationMs);
                int limitMs = Math::Min(durationMs, int(mode.Now));
                if (dragging || clicked) {
                    positionMs = Math::Min(targetMs, limitMs);
                    Playback::Seek(mode, positionMs);
                } else {
                    float wheel = UI::GetMouseWheelDelta();
                    if (wheel != 0 && positionMs >= 0) {
                        int steps = Math::Max(1, int(Math::Abs(wheel)));
                        int stepMs = (wheel > 0 ? steps :-steps) * Math::Clamp(App::wheelStepMs, 1, 1000);
                        positionMs = int(Math::Clamp(int64(positionMs) + stepMs, int64(0), int64(limitMs)));
                        Playback::Seek(mode, positionMs);
                    }
                }
                UI::SetTooltip(Time::Format(Math::Min(targetMs, limitMs)));
            }

            auto draw = UI::GetWindowDrawList();
            vec4 accent = hovered || dragging ? vec4(0.9f, 0.9f, 0.9f, 1.0f) : vec4(0.75f, 0.82f, 0.92f, 1.0f);
            float thickness = radius * 0.7f;
            draw.AddLine(vec2(left, y), vec2(right, y), vec4(0.48f, 0.54f, 0.62f, 0.55f), thickness);
            if (positionMs < 0) return;

            float x = left + (right - left) * (float(positionMs) / durationMs);
            draw.AddLine(vec2(left, y), vec2(x, y), accent, thickness);
            draw.AddCircleFilled(vec2(x, y), radius, accent);
        }
    }
}
