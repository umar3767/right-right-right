# Проверенная среда

| Компонент | Версия и применение |
|---|---|
| Godot | 4.8.stable.official.6b1d9928d, Compatibility |
| Экспорт | Android templates 4.8.stable, штатный APK без Gradle |
| Java | Microsoft JDK 17.0.21.1+2 на Windows, JDK 17 на GitHub |
| SDK | android-36, platform-tools с ADB, Build Tools 36.0.0 и 36.1.0 |
| Node | 24, встроенный WebSocket для интеграционного теста |
| Эмулятор | Android Emulator 37.3.10, WHPX, Google APIs API 35 x86_64 rev 9 |

Windows-скрипты ожидают Godot, Android и Java в $HOME/GameDev. Диагностика bash scripts/check-toolchain.sh ориентируется на PATH, поэтому дополнительно проверяйте точные пути в scripts/package.ps1. Редактор требует наличия 36.1.0 даже при доступных 36.0.0. Существующие инструменты и шаблоны используются повторно. Модели строятся в Godot. С версии 0.2 нужен FFmpeg с libvorbis в PATH для сборки радио. Подготовка запускается в scripts/package.ps1 и scripts/test.sh перед импортом. Для ручного запуска используйте команды из README.

В CI scripts/engine.sh и scripts/android.sh проверяют Linux-редактор и шаблоны по контрольным суммам официального выпуска. Запускайте scripts/android.sh только в одноразовом окружении CI, так как он создаёт профиль настроек и временный ключ. В Windows профиль изолирован в build/.
