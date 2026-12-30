# Численное решение ДЗ №1 (вариант 15, Луна-25)

Рабочие скрипты для **MATLAB R2019b+** и **GNU Octave 8+** (без локальных функций внутри скриптов).

## Запуск

```bash
cd matlab
octave --no-gui --quiet PRISTRELKA_ITOGI.m   # или открыть в MATLAB и Run
octave --no-gui --quiet GA_ITOGI.m
```

Или в MATLAB: открыть `PRISTRELKA_ITOGI.m` / `GA_ITOGI.m` и выполнить.

Графики сохраняются в `../results/shooting/` и `../results/ga/` (PNG, LineWidth = 2).

### Полный vs быстрый генетический алгоритм

По умолчанию `GA_ITOGI.m` использует параметры отчёта: `NPop=2000`, `NGen=200` (долго в Octave).

Для проверки в CI/облаке:

```bash
GA_FAST=1 octave --no-gui --quiet GA_ITOGI.m
```

(`NPop=400`, `NGen=40`; дожим Ньютоном сохраняет точность терминала при удачной стартовой хромосоме.)

### Octave

```bash
sudo apt install octave octave-optim   # опционально, для пакета optim
```

Отличия: `legend(..., 'best')` → `'northeast'`; `tiledlayout`/`yline` — с запасным вариантом в `plot_results.m`.

## Состав

| Файл | Назначение |
|------|------------|
| `PRISTRELKA_ITOGI.m` | Пристрелка: оценка `Umax`, два этапа с/без насыщения `u` |
| `GA_ITOGI.m` | ГА + дожим Ньютоном |
| `shooting_newton.m` | Ньютон–LM по невязкам краевой задачи |
| `variant_params.m` | **Единый источник** параметров варианта 15 (см. `docs/variant-15.md`) |
| `f_ode.m`, `RK4.m` | Модель 2 и интегрирование |
| `residual_terminal.m` | 6 нормированных невязок |

Эталонные исходники без рефакторинга: `docs/assignment/*.m`.

## Параметры варианта 15

- `tf = 500` с, `ku = 0.75`, `|u| < Umax`, модель 2 (инерция тангажа `T=95` с).
- Терминал: `h=50` м, `Vn=2` м/с, `Vr=-5` м/с; свободны `x`, `m`, `θ` на `tf`.