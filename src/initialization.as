void Main() {
    GhostSeeker::App::Start();
}

void Update(float dt) {
    GhostSeeker::App::Update();
}

void RenderMenuMain() {
    GhostSeeker::Ui::menuHeight = UI::GetWindowSize().y;
}

void RenderMenu() {
    GhostSeeker::App::RenderMenu();
}

void Render() {
    GhostSeeker::App::Render();
}

void OnDisabled() {
    GhostSeeker::App::Shutdown();
}

void OnDestroyed() {
    GhostSeeker::App::Shutdown();
}
