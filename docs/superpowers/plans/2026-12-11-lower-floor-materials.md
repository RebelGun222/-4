# Нижние этажи: соляные кладовые и подклеть

Срез B2 плана переработки. Основа bd27143. Только отрисовка: этаж 1 сохраняет
«Улицу под водой», этаж 2 становится соляными кладовыми, этаж 3 — подклетом
перевёрнутых изб. Не менять физику, спавн, случайные числа, путь дверей и сейвы.
Новые развилки, баланс и персонажи — отдельные проверяемые задачи.

1. Добавить тест профилей через штатные сцену и снимок состояния. Зафиксировать
   красный результат на базе. Для кадров 2–3 использовать тестовые снимки, явно
   не считать это ручным прохождением. Проверить те же координаты и карту дверей.
2. Создать две плоскости материалов без предметов: матовый соляной сланец и
   тёмный настил в золе. Нормализовать в 1326×675 WebP, максимум 250 KiB
   на материал. Не менять исходники.
3. Подключить по номеру этажа: фон за краем комнаты, единая плоскость пола,
   перекладины и проходы. Соляные стены светлее пола, подклеть теплее на кромках.
   Вода и свет отражений остаются только на первом этаже. Старые атласы дверей,
   их положение и логика сохраняются; ни одна декоративная черта не обозначает
   новый ход. Подписать зоны в HUD без ломки масштаба.
4. Повторить все Rust и Godot сценарии, получить игровые кадры фиксированного
   состояния на двух размерах окна, затем собрать ZIP и проверить PCK и PE.
   Отдельно указать, что нативный запуск Windows и полный забег не проверены.

## Материалы

Обе фактуры созданы для проекта, без сторонних ассетов. Запросы к генератору:

- `New original game asset: flat overhead dark desaturated blue-gray matte salt-crusted slate floor, full 2:1 frame completely covered in continuous traversable floor, fine hand painted ink and gouache videogame material, no geometry other than completely flat ground, no isolated objects or borders, subtle chalk seams and broad salt bloom more toward outer edges, center quiet, no gradients with orange or glow, 1326x675 if possible.`
- `New original game asset: entirely top-down continuous floor texture for game, 2:1 aspect ratio. Packed soot and black-brown aged wood sleepers laid in a few broad courses beneath an ancient Slavic cottage foundation. Restrained medium-dark reddish umber, dry ash gray and burnt wood. Scuffed slate-black edges, irregular large timber grain, fine texture only within broad weathered surfaces. Quiet center. Refined hand-painted game material and deliberately low contrast with subtle few worn ashy marks. No objects, no repeated checkerboard, no cobblestones, no fire, no ember glow, no bright lines, no environment beyond ground, no light source, no forced perspective, no black holes, flat horizontal continuous walkable mat, completely fills frame.`

Обработка: центр, размер 1326×675, WebP quality 83/84; 63 204 и 91 308 байт.
Панорама подклета использует верхнюю четверть существующей water-иллюстрации
как задний план, без воды внутри арены. Рисование не записывает состояние ядра.
