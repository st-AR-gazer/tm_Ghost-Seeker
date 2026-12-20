void Main() {
    RecordScrubber::App::Start();
}

void Update(float dt) {
    RecordScrubber::App::Update();
}

void RenderMenuMain() {
    RecordScrubber::Ui::menuHeight = UI::GetWindowSize().y;
}

void RenderMenu() {
    RecordScrubber::App::RenderMenu();
}

#if DEPENDENCY_GHOSTS_PP
void RenderEarly() {
    RecordScrubber::App::Render();
}

void Render() {
    RecordScrubber::GhostsPlus::RestoreScrubber();
}
#else
void Render() {
    RecordScrubber::App::Render();
}
#endif

void OnDisabled() {
    RecordScrubber::App::Shutdown();
}

void OnDestroyed() {
    RecordScrubber::App::Shutdown();
}
