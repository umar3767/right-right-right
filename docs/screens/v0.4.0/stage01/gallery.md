# Сравнение кадров

[К отчёту](README.md) · [RC4 и RC1 в движении](before.mp4) · [RC1 без MSAA и с 4×](aaoff.mp4)

В каждой паре слева исходный вариант. Кадры из Godot, 1152 × 540. Для оценки пикселей откройте оригинал. Видеоряд показывает две роли по 3,6 с при 20 кадрах/с. Траектория и повороты заданы тестом. Измерения времени кадра проходили отдельно.

| Режим | Водитель | Штурман |
|---|---|---|
| Low | [RC4](before/driver0.jpg) · [RC1](after/driver0.jpg) | [RC4](before/navigator0.jpg) · [RC1](after/navigator0.jpg) |
| Medium | [RC4](before/driver1.jpg) · [RC1](after/driver1.jpg) | [RC4](before/navigator1.jpg) · [RC1](after/navigator1.jpg) |
| High | [RC4](before/driver2.jpg) · [RC1](after/driver2.jpg) | [RC4](before/navigator2.jpg) · [RC1](after/navigator2.jpg) |
| Auto | [RC4](before/driver3.jpg) · [RC1](after/driver3.jpg) | [RC4](before/navigator3.jpg) · [RC1](after/navigator3.jpg) |

| High | Лес | Скалы | Пустыня | Снег | Деревня | Побережье |
|---|---|---|---|---|---|---|
| RC4 | [Кадр](before/biome0.jpg) | [Кадр](before/biome1.jpg) | [Кадр](before/biome2.jpg) | [Кадр](before/biome3.jpg) | [Кадр](before/biome4.jpg) | [Кадр](before/biome5.jpg) |
| RC1 | [Кадр](after/biome0.jpg) | [Кадр](after/biome1.jpg) | [Кадр](after/biome2.jpg) | [Кадр](after/biome3.jpg) | [Кадр](after/biome4.jpg) | [Кадр](after/biome5.jpg) |

## Разница только в MSAA

Тот же RC1 в масштабе 1,0. [Водитель без MSAA](aa-off-driver2.jpg) · [Штурман без MSAA](aa-off-navigator2.jpg) · [Ограждение без MSAA](aa-off-wet.jpg). Ниже один участок ограждения, увеличенный втрое без интерполяции. Вверху MSAA выключено, внизу 4×.

![Кромка отбойника](edges.png)

## High

| Вид | 0.3.0 RC4 | 0.4.0 RC1 |
|---|---|---|
| Водитель | ![RC4 driver2](before/driver2.jpg) | ![RC1 driver2](after/driver2.jpg) |
| Штурман | ![RC4 navigator2](before/navigator2.jpg) | ![RC1 navigator2](after/navigator2.jpg) |
| Перчатки вблизи | ![RC4 driver-detail](before/driver-detail.jpg) | ![RC1 driver-detail](after/driver-detail.jpg) |
| Кисти вблизи, HUD скрыт | ![RC4 navigator-detail](before/navigator-detail.jpg) | ![RC1 navigator-detail](after/navigator-detail.jpg) |
| Левый упор | ![RC4 turn-1.0](before/turn-1.0.jpg) | ![RC1 turn-1.0](after/turn-1.0.jpg) |
| Полповорота | ![RC4 turn0.5](before/turn0.5.jpg) | ![RC1 turn0.5](after/turn0.5.jpg) |
| Правый упор | ![RC4 turn1.0](before/turn1.0.jpg) | ![RC1 turn1.0](after/turn1.0.jpg) |
| Развёрнутая карта | ![RC4 map](before/map.jpg) | ![RC1 map](after/map.jpg) |
| Кузов и фары | ![RC4 garage](before/garage.jpg) | ![RC1 garage](after/garage.jpg) |
| Мокрый асфальт | ![RC4 wet](before/wet.jpg) | ![RC1 wet](after/wet.jpg) |
| Сухой асфальт | ![RC4 dry](before/dry.jpg) | ![RC1 dry](after/dry.jpg) |
| Ночь | ![RC4 night](before/night.jpg) | ![RC1 night](after/night.jpg) |
| Светильники | ![RC4 lights](before/lights.jpg) | ![RC1 lights](after/lights.jpg) |
| Тоннель | ![RC4 tunnel](before/tunnel.jpg) | ![RC1 tunnel](after/tunnel.jpg) |
| Лес | ![RC4 land0](before/land0.jpg) | ![RC1 land0](after/land0.jpg) |
| Скалы | ![RC4 land1](before/land1.jpg) | ![RC1 land1](after/land1.jpg) |
| Пустыня | ![RC4 land2](before/land2.jpg) | ![RC1 land2](after/land2.jpg) |
| Снег | ![RC4 land3](before/land3.jpg) | ![RC1 land3](after/land3.jpg) |
| Деревня | ![RC4 land4](before/land4.jpg) | ![RC1 land4](after/land4.jpg) |
| Побережье | ![RC4 land5](before/land5.jpg) | ![RC1 land5](after/land5.jpg) |
