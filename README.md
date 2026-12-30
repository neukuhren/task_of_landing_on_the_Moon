# task_of_landing_on_the_Moon

Домашнее задание по оптимальному управлению: посадка **Луна-25**, вариант **15** (модель 2, ПМП, пристрелка и ГА).

## Структура репозитория

- [`matlab/`](matlab/) — **рабочие скрипты** (MATLAB / GNU Octave), см. [`matlab/README.md`](matlab/README.md)
- [`docs/assignment/`](docs/assignment/) — исходные материалы (PDF, эталонные `.m` из архива)
- [`docs/verification-report.md`](docs/verification-report.md) — отчёт о проверке и прогоне в облаке
- [`results/`](results/) — PNG-графики после запуска

## Быстрый старт

```bash
cd matlab
octave --no-gui --quiet PRISTRELKA_ITOGI.m
GA_FAST=1 octave --no-gui --quiet GA_ITOGI.m   # или полный ГА без GA_FAST
```