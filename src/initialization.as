void Main() {
    GhostScout::App::Start();
}

void Update(float dt) {
    GhostScout::App::Update();
}

void RenderMenu() {
    GhostScout::App::RenderMenu();
}

void RenderInterface() {
    GhostScout::App::RenderInterface();
}

void OnDisabled() {
    GhostScout::App::Shutdown();
}

void OnDestroyed() {
    GhostScout::App::Shutdown();
}
