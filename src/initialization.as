void Main() {
    GhostSkimmer::App::Start();
}

void Update(float dt) {
    GhostSkimmer::App::Update();
}

void RenderMenuMain() {
    GhostSkimmer::Ui::menuHeight = UI::GetWindowSize().y;
}

void RenderMenu() {
    GhostSkimmer::App::RenderMenu();
}

void Render() {
    GhostSkimmer::App::Render();
}

void OnDisabled() {
    GhostSkimmer::App::Shutdown();
}

void OnDestroyed() {
    GhostSkimmer::App::Shutdown();
}
