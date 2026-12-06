# Сборка

Godot 4.4.1 Standard + актуальный stable Rust (edition 2024).

1. В корне выполнить cargo test и cargo build --release.
2. Linux: скопировать target/release/libcursed_watch.so в godot/bin/.
3. Windows: скопировать target/release/cursed_watch.dll в godot/bin/.
4. Импортировать godot/project.godot в Godot, нажать F5.

CI: .github/workflows/build.yml. Windows и Linux x86_64; в Actions открыть запуск, скачать соответствующий архив и распаковать целиком.

## Управление
WASD — движение и переходы через двери, ЛКМ — атака, E — подобрать оружие/поговорить с кузнецом, R — перезарядка, Space — рывок, Q — отвар. Enter — старт/возврат, Esc — выход.
