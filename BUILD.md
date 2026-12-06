# Сборка

Godot 4.4.1 Standard + актуальный stable Rust (edition 2024). Не Rust 2: такой стабильной версии языка нет.

1. В корне выполнить cargo test и cargo build --release.
2. Linux: скопировать target/release/libcursed_watch.so в godot/bin/.
3. Windows: скопировать target/release/cursed_watch.dll в godot/bin/.
4. Импортировать godot/project.godot в Godot, нажать F6/F5 (основная сцена main.tscn).

CI: .github/workflows/build.yml. Windows и Linux x86_64; в Actions открыть запуск, скачать соответствующий архив и распаковать целиком. GDExtension-библиотека должна оставаться рядом с экспортом в том расположении, которое создал Godot.

## Управление
WASD — движение, ЛКМ — атака в курсор, 1/2/3 — топор/посох/арбалет, R — перезарядка, Space — рывок, Q — отвар. Enter — старт/возврат, U — улучшение в хабе. Z/X — бонусная/запертая комнаты, E — награда, B — назад, C — вперёд. Esc — выход.
