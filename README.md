# task_of_landing_on_the_Moon

Домашнее задание по оптимальному управлению: посадка **Луна-25**, вариант **15** (модель 2, ПМП, пристрелка и ГА).

## Структура репозитория

- [`matlab/`](matlab/) — **рабочие скрипты** (MATLAB / GNU Octave), см. [`matlab/README.md`](matlab/README.md)
- [`docs/assignment/`](docs/assignment/) — исходные материалы (PDF, эталонные `.m` из архива)
- [`docs/variant-15.md`](docs/variant-15.md) — зафиксированные параметры варианта 15 (табл. 1–2, 4 ДЗ1.pdf)
- [`docs/verification-report.md`](docs/verification-report.md) — отчёт о проверке и прогоне в облаке
- [`results/`](results/) — PNG-графики после запуска
- [`report/`](report/) — отчёт `draft-submission.docx` и аналитический раздел
- [`deliver/`](deliver/) — архив сдачи `task_of_landing_on_the_Moon_var15.zip`

## Отчёт и архив

```bash
python3 report/build_report.py      # пересобрать отчёт из results/ и matlab/ (нужен python-docx)
./scripts/make_submission_zip.sh    # собрать архив сдачи
```

Отчёт доделывается вручную: формулы по жёлтым пометкам `[MathType: …]`, фамилия, группа и даты на титульном листе. После ручной правки `build_report.py` не запускайте — он перезапишет файл. Сохраните отчёт под тем же именем и заново соберите только архив.

## Быстрый старт

```bash
cd matlab
octave --no-gui --quiet PRISTRELKA_ITOGI.m
GA_FAST=1 octave --no-gui --quiet GA_ITOGI.m   # или полный ГА без GA_FAST
```