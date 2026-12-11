# Сборка

Godot 4.4.1 Standard + актуальный stable Rust (edition 2024).

1. В корне выполнить cargo test и cargo build --release.
2. Linux: скопировать target/release/libcursed_watch.so в godot/bin/.
3. Windows: скопировать target/release/cursed_watch.dll в godot/bin/.
4. Импортировать godot/project.godot в Godot, нажать F5.

CI: .github/workflows/build.yml. Windows и Linux x86_64; в Actions открыть запуск, скачать соответствующий архив и распаковать целиком.

## Управление
WASD — движение и переходы через двери, ЛКМ — атака, E — подобрать оружие/поговорить с кузнецом, R — перезарядка, Space — рывок, Q — отвар. Enter — старт/возврат, Esc — выход.

## Локальная приёмка на Windows x86_64

В PowerShell разработчика Visual Studio с установленными C++ Build Tools, Git, Rust stable (MSVC) и Godot 4.4.1 Standard поместить консольный исполняемый файл Godot в PATH под именем godot_console.exe. Бинарники и профиль теста остаются на машине. В новом каталоге выполнить следующие команды по порядку. При ненулевом $LASTEXITCODE остановиться на соответствующем шаге.

~~~powershell
git clone --single-branch --branch dev/who-must-burn https://github.com/RebelGun222/-4 forge-check
cd forge-check
git rev-parse HEAD
godot_console.exe --version
cargo test
cargo build --release
Copy-Item target/release/cursed_watch.dll godot/bin/
$env:APPDATA = Join-Path $env:TEMP ("watch-check-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $env:APPDATA | Out-Null
godot_console.exe --headless --path godot --editor --import
godot_console.exe --headless --path godot --script res://tests/art_test.gd
godot_console.exe --headless --path godot -- --smoke-test
godot_console.exe --headless --path godot --script res://tests/name_book_test.gd
godot_console.exe --path godot --script res://tests/forge_walk_test.gd
godot_console.exe --path godot
~~~

В окне начать забег через Enter, у листа нажать B и 2. В первой кузнице подойти к Дарье, нажать F дважды и сравнить счётчик Q. Ожидается один новый отвар. E у кузнеца предлагает улучшение за четыре осколка. Записать ревизию, SID, вывод тестов и фактический результат боя.
