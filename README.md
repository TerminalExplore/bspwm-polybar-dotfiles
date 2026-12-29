# bspwm + polybar dotfiles

Мой рабочий сетап **bspwm + polybar** для Ubuntu (X11): два монитора, светлая/тёмная тема, кастомный бар с рабочими столами, погодой, плеером, батареями, треем и меню питания.

## Состав

```
.config/
├── bspwm/
│   ├── bspwmrc                     конфиг bspwm (запуск sxhkd, правила окон, темы, автостарт)
│   ├── dual_monitors.sh            логика двух мониторов и отдельных рабочих столов
│   ├── dunstrc                     уведомления (dunst)
│   ├── obs-chatterino-layout.json  раскладка OBS + Chatterino на втором мониторе
│   └── picom_configurations/       конфиги picom: обычный, для батареи, анимации
├── polybar/
│   ├── config.ini                  бары [bar/top] и [bar/top_external]
│   ├── modules.ini                 модули: bspwm, погода, плеер, батареи, трей, громкость, яркость, раскладка, powermenu
│   ├── colors.ini                  палитра (подхватывается из темы)
│   └── launch.sh                   запуск баров с автоопределением мониторов/батареи/подсветки
├── sxhkd/
│   └── sxhkdrc                     горячие клавиши (Super+Enter, Super+1..0, Super+H/J/K/L и т.д.)
├── rofi/
│   ├── config.rasi                 лаунчер приложений
│   ├── menu.rasi, system.rasi      меню/системные диалоги
│   └── colors.rasi, catppuccin.rasi палитры
└── theme/
    ├── current.sh, current.json    текущая тема (light/dark)
    ├── theme.conf                  настройки
    └── palettes/{light,dark}.json  палитры
```

Все файлы — «как есть» из повседневной работы, с комментариями на русском.

## Возможности

- **bspwm:** `window_gap 8`, тонкие рамки, `focus_follows_pointer`, плавающие окна для диалогов/настроек, отдельные наборы рабочих столов для каждого монитора (основной: 1–10, внешний: 101–103), «парковочный» монитор для свёрнутых окон, правила для OBS и Chatterino на втором мониторе, переключение светлой/тёмной темы.
- **polybar:** два бара (ноутбук + внешний монитор), автоопределение монитора через `xrandr`, воркспейсы с иконками, погода и часы по центру, сейчас играет, громкость, яркость, раскладка, батарея ноутбука/мыши/наушников, трей, меню питания.

## Зависимости

- `bspwm`, `sxhkd`, `polybar`, `picom`, `dunst`, `rofi`, `kitty`, `feh`
- `xrandr`, `xrdb`, `brightnessctl`, `pamixer`, `bluez`/`blueman`
- `python3`
- шрифты: `Terminess Nerd Font` (или другой Nerd Font с патчем), `Noto Sans Mono CJK SC`, `DejaVu Sans`
- поликит-агент (например, `mate-polkit` или `polkit-gnome`) для окон аутентификации

## Важно: вспомогательные скрипты

Конфиги bspwm и polybar вызывают мои личные скрипты из `~/bin` (в этот репозиторий они не входят):

`alttabd`, `battery-alert`, `battery-watch`, `brightness`, `btmenu`, `bt-watch`, `cursor_tracker.sh`, `desktop-edit`, `desktop-switch`, `fnrow-watch`, `idle-screen-off`, `kbd-grab-guard`, `keyboard-setup`, `launcher`, `minimize`, `minimized-watch`, `minimize-watch`, `monitor-setup`, `monitor-watch`, `mouse-battery`, `nightlight`, `obs-chatterino-layout`, `player-watch`, `powermenu`, `power-mode`, `quickpanel`, `random_wallpaper`, `settings`, `super-tap`, `swipe-desktops`, `theme`, `touchpad-setup`, `trayd`, `tray-menu`, `tray-more-click`, `tray-space`, `volume-cap`, `weather-watch`, `wifimenu`.

Без них часть модулей бара и строк автостарта в `bspwmrc` не заработает: после копирования конфигов либо добавьте свои реализации с теми же именами, либо закомментируйте/удалите соответствующие блоки в `bspwmrc`, `modules.ini` и `launch.sh`. Горячие клавиши — в `.config/sxhkd/sxhkdrc` (входит в репозиторий; часть биндов тоже вызывает скрипты из `bin/`).

## Установка

```bash
git clone https://github.com/TerminalExplore/bspwm-polybar-dotfiles.git
cp -a bspwm-polybar-dotfiles/.config/. ~/.config/
# поправить bspwmrc/launch.sh под свои скрипты и железо
# перелогиниться (bspwm должен запускаться из ~/.xinitrc или display manager)
```

Права на исполнение у `bspwmrc`, `dual_monitors.sh`, `launch.sh` уже выставлены в git.

## Заметки

- Имена мониторов, батареи и подсветки по возможности определяются автоматически (`launch.sh`, `dual_monitors.sh`); в `bspwmrc` для правила OBS/Chatterino остался пример с `DisplayPort-0` и столом `101` — поправьте под свой внешний монитор.
- `config.ini` подключает `colors.ini` и `modules.ini` через `include-file` из `$HOME/.config/polybar/`.
- Часть модулей (тема, настройки, quickpanel) завязана на `~/.config/theme` и скрипты из `~/bin` — это осознанная часть дизайна, а не самостоятельные файлы.
- Репозиторий публичный, секретов и личных данных в конфигах нет.

## Лицензия

MIT — см. [LICENSE](LICENSE).
