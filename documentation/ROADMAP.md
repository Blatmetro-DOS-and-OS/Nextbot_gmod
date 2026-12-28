# Roadmap

## 0.1.0 — Foundation
- [x] Autorun loader and shared defaults
- [x] Initial behavior and target helpers
- [x] Example NextBot

## 0.2.0 — Modular framework
- [x] Split server modules for AI, perception, navigation, movement, behavior, animation, sound, damage and debug
- [x] Extensible state, NextBot and module registries
- [x] Target memory, return-to-spawn and patrol states
- [x] Bounded Nav Mesh path retries and no-mesh handling
- [x] Russian setup and developer documentation
- [ ] Runtime validation in Garry's Mod on maps with and without Nav Mesh

## 0.3.0 — Преследование и перемещение
- [x] Бессмертие, ранний удар и настройка дальности обзора
- [x] Реакция на шаги и выстрелы игроков
- [x] Прыжок к цели на высоте, открывание дверей и подъём по лестницам Nav Mesh
- [x] Проверка свободного места и перенос застрявшего бота
- [ ] Проверка физики прыжка, дверей и лестниц на игровых картах Garry's Mod

## Next
- [ ] Stuck recovery profiles and map-specific traversal hooks
- [ ] Optional ranged attack module
- [ ] More example bot profiles and spawn menu configuration
- [ ] Automated GLua linting in CI
