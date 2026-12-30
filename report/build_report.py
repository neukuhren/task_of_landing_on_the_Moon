#!/usr/bin/env python3
"""Сборка report/draft-submission.docx.

Источники: report/analytics-variant-15.md (аналитика), results/*/metrics_*.txt
(числа прогонов), results/ (графики), matlab/ (листинги).
Запуск из корня репозитория: python3 report/build_report.py
"""
import re
import sys
from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK, WD_COLOR_INDEX
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

sys.dont_write_bytecode = True
from md_to_docx import add_inline, render, table

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "report" / "draft-submission.docx"
REPO_URL = "https://github.com/neukuhren/task_of_landing_on_the_Moon"

LISTINGS_A = [
    "variant_params.m", "model_params_from_variant.m", "default_model_params.m",
    "initial_state.m", "f_ode.m", "f_state.m", "RK4.m", "rk4_final.m",
    "residual_terminal.m", "direct_solve.m", "multiple_shooting.m",
    "shooting_newton.m", "write_metrics.m", "print_results.m", "plot_results.m",
    "PRISTRELKA_ITOGI.m", "run_all.m",
]
LISTINGS_B = ["GA_ITOGI.m", "ga_optimize.m", "ga_fitness_batch.m", "ga_control_fitness.m"]


def set_font(style, name="Times New Roman", size=14, bold=None):
    style.font.name = name
    style.font.size = Pt(size)
    style.font.color.rgb = RGBColor(0, 0, 0)
    if bold is not None:
        style.font.bold = bold
    fonts = style.element.get_or_add_rPr().get_or_add_rFonts()
    for key in ("w:ascii", "w:hAnsi", "w:cs", "w:eastAsia"):
        fonts.set(qn(key), name)
    for key in ("w:asciiTheme", "w:hAnsiTheme", "w:cstheme", "w:eastAsiaTheme"):
        fonts.attrib.pop(qn(key), None)


def setup(doc):
    sec = doc.sections[0]
    sec.page_width, sec.page_height = Cm(21), Cm(29.7)
    sec.left_margin, sec.right_margin = Cm(3), Cm(1.5)
    sec.top_margin, sec.bottom_margin = Cm(2), Cm(2)
    sec.different_first_page_header_footer = True

    normal = doc.styles["Normal"]
    set_font(normal)
    fmt = normal.paragraph_format
    fmt.first_line_indent = Cm(1.25)
    fmt.line_spacing = 1.5
    fmt.space_after = Pt(0)
    fmt.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

    for level in (1, 2, 3):
        style = doc.styles[f"Heading {level}"]
        set_font(style, size=14, bold=True)
        style.font.italic = False
        hf = style.paragraph_format
        hf.first_line_indent = Cm(0 if level == 1 else 1.25)
        hf.alignment = WD_ALIGN_PARAGRAPH.CENTER if level == 1 else WD_ALIGN_PARAGRAPH.JUSTIFY
        hf.space_before, hf.space_after = Pt(12), Pt(6)
        hf.line_spacing = 1.5
        hf.keep_with_next = True

    code = doc.styles.add_style("Listing", WD_STYLE_TYPE.PARAGRAPH)
    code.base_style = normal
    set_font(code, "Courier New", 9)
    cf = code.paragraph_format
    cf.first_line_indent = Cm(0)
    cf.line_spacing = 1.0
    cf.alignment = WD_ALIGN_PARAGRAPH.LEFT

    par = sec.footer.paragraphs[0]
    par.paragraph_format.first_line_indent = Cm(0)
    par.alignment = WD_ALIGN_PARAGRAPH.CENTER
    field = OxmlElement("w:fldSimple")
    field.set(qn("w:instr"), "PAGE")
    par._p.append(field)


def centered(doc, text="", bold=False, size=14, highlight=False):
    par = doc.add_paragraph()
    par.paragraph_format.first_line_indent = Cm(0)
    par.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = par.add_run(text)
    run.bold = bold
    run.font.size = Pt(size)
    if highlight:
        run.font.highlight_color = WD_COLOR_INDEX.YELLOW
    return par


def signature(doc, label, value, highlight=False):
    par = doc.add_paragraph()
    par.paragraph_format.first_line_indent = Cm(0)
    par.paragraph_format.left_indent = Cm(8)
    par.alignment = WD_ALIGN_PARAGRAPH.LEFT
    par.add_run(label)
    run = par.add_run(value)
    if highlight:
        run.font.highlight_color = WD_COLOR_INDEX.YELLOW


def page_break(doc):
    doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)


def title_page(doc):
    centered(doc, "Московский государственный технический университет")
    centered(doc, "Факультет «Информатика и системы управления»")
    centered(doc, "Кафедра «Системы автоматического управления» (ИУ-1)")
    for _ in range(3):
        centered(doc)
    centered(doc, "ОТЧЕТ", True, 18)
    centered(doc, "по домашнему заданию")
    centered(doc)
    centered(doc, "«Поиск оптимального управления", True, 16)
    centered(doc, "методом максимума Понтрягина»", True, 16)
    centered(doc)
    centered(doc, "по дисциплине")
    centered(doc, "«Оптимальное управление»")
    for _ in range(3):
        centered(doc)
    signature(doc, "Выполнил: ", "Павлов А.П.", True)
    signature(doc, "Группа: ", "ИУ1-72", True)
    signature(doc, "Вариант: ", "15")
    signature(doc, "Проверил: ", "Щербак О.Ю.")
    centered(doc)
    signature(doc, "Работа выполнена: ", "[дата]", True)
    signature(doc, "Отчет сдан: ", "[дата]", True)
    signature(doc, "Оценка: ", "")
    page_break(doc)


def caption_table(doc, number, text):
    par = doc.add_paragraph()
    par.paragraph_format.first_line_indent = Cm(0)
    par.paragraph_format.keep_with_next = True
    par.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    add_inline(par, f"Таблица {number} – {text}")


def figure(doc, path, number, text, width=16.0):
    par = doc.add_paragraph()
    par.paragraph_format.first_line_indent = Cm(0)
    par.paragraph_format.line_spacing = 1.0
    par.paragraph_format.keep_with_next = True
    par.alignment = WD_ALIGN_PARAGRAPH.CENTER
    par.add_run().add_picture(str(path), width=Cm(width))
    cap = doc.add_paragraph()
    cap.paragraph_format.first_line_indent = Cm(0)
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_inline(cap, f"Рисунок {number} – {text}")


def condition(doc):
    centered(doc, "Условие задания", True)
    caption_table(doc, 1, "Численные параметры математической модели")
    table(doc, [
        ["Параметр", "Значение"],
        ["Тяга двигателя $P$, Н", "4414,5450 (450 кгс); в расчётах 4414,5"],
        ["Гравитационный параметр $\\mu$, м³/с²", "$4{,}9028 \\cdot 10^{12}$"],
        ["Коэффициент расхода топлива $K$, кг/(Н·с)", "$8 \\cdot 10^{-5}$"],
        ["Постоянная времени привода $T_\\vartheta$, с", "95"],
        ["Радиус Луны $R_L$, м", "1 737 400"],
    ], widths=[9.5, 6.5])
    caption_table(doc, 2, "Начальные и требуемые терминальные условия")
    table(doc, [
        ["Параметр", "Начальное значение", "Параметр", "Терминальное значение"],
        ["$t_0$, с", "0", "$t_f$, с", "500"],
        ["$x(t_0)$, м", "0", "$x(t_f)$, м", "—"],
        ["$h(t_0)$, м", "18000 над поверхностью", "$h(t_f)$, м", "50 над поверхностью"],
        ["$V_r(t_0)$, м/с", "0", "$V_r(t_f)$, м/с", "−5"],
        ["$V_n(t_0)$, м/с", "1650", "$V_n(t_f)$, м/с", "2"],
        ["$m(t_0)$, кг", "1200", "$m(t_f)$, кг", "—"],
        ["$\\vartheta(t_0)$, град", "0", "$\\vartheta(t_f)$, град", "—"],
    ], widths=[3.2, 4.8, 3.2, 4.8])
    caption_table(doc, 3, "Особенности решения рассматриваемой задачи")
    table(doc, [
        ["Параметр", "Значение"],
        ["Вектор пристрелки", "$[\\lambda_1(0), \\ldots, \\lambda_6(0)]^{\\mathrm{T}}$"],
        ["Заданный вектор состояния", "$[h, V_n, V_r]^{\\mathrm{T}}$"],
        ["Вектор нормировочных коэффициентов", "[50 м, 10 м/с, 10 м/с]$^{\\mathrm{T}}$"],
    ], widths=[8, 8])
    caption_table(doc, 4, "Функционал качества и тип задачи, вариант № 15")
    table(doc, [
        ["Модель", "Функционал качества", "Тип задачи"],
        ["2", "[MathType: J=\\int_{t_0}^{t_f}(\\mathbf{q}^T\\mathbf{Q}\\mathbf{q}+u^2)dt,\\ "
              "\\mathbf{Q}=\\mathrm{diag}(18000^{-2},200^{-2},1650^{-2})]",
         "$t_f = 500$ с; $|u| \\le U_{\\max}$; $k_u = 0{,}75$"],
    ], widths=[2, 10, 4])


def split_analytics():
    text = (ROOT / "report" / "analytics-variant-15.md").read_text(encoding="utf-8")
    text = text.replace("\r\n", "\n").split("## Служебные замечания")[0]
    parts = re.split(r"^(?=## )", text, flags=re.M)
    sections = {}
    for part in parts:
        m = re.match(r"## (\d+)\.", part)
        if m:
            sections[int(m.group(1))] = part.split("\n", 1)[1]
    model = re.sub(r"### 1\.2\. .*?(?=### )", "", sections[1], flags=re.S)
    return model, sections


def analytics_heading(doc, level, text):
    text = re.sub(r"^\d+(\.\d+)*\.\s*", "", text)
    add_inline(doc.add_heading(level=3), text)


def theory(doc):
    model, sections = split_analytics()
    doc.add_heading("1. Формирование терминального управления методом максимума Понтрягина", 1)
    doc.add_heading("1.1. Постановка задачи терминального управления для модели КА "
                    "«Луна-25» в плоскости xy", 2)
    add_inline(doc.add_paragraph(),
               "Математическая модель описывает движение КА «Луна-25» в системе координат, "
               "представленной на рисунке 1.")
    figure(doc, ROOT / "report" / "figures" / "ris1_sistema_koordinat.png", 1,
           "Начальная стартовая система координат и параметры движения на этапе "
           "основного торможения", 12)
    heading = lambda level, text: analytics_heading(doc, level, text)
    render(doc, model, heading)

    doc.add_heading("1.2. Решение задачи с использованием принципа максимума Понтрягина", 2)
    titles = {2: "Функция Понтрягина", 3: "Оптимальное управление",
              4: "Уравнения для вспомогательных переменных", 5: "Граничные условия",
              6: "Условия трансверсальности", 7: "Оптимальная траектория и первые интегралы"}
    for key, title in titles.items():
        doc.add_heading(title, 3)
        render(doc, sections[key], heading)

    doc.add_heading("1.3. Численное решение краевой задачи", 2)
    render(doc, sections[8], heading)


def read_metrics(folder, name):
    """Строки вида ключ=значение из results/<folder>/<name>."""
    text = (ROOT / "results" / folder / name).read_text(encoding="utf-8")
    return dict(line.strip().split("=", 1) for line in text.splitlines() if "=" in line)


def sci_str(token):
    """Число из файла метрик без потери знаков: мантисса и порядок."""
    if "e" not in token:
        return token.replace("-", "−").replace(".", ",")
    mantissa, exp = token.split("e")
    exp = str(int(exp)).replace("-", "−")
    return f"{mantissa.replace('.', ',').replace('-', '−')}·$10^{{{exp}}}$"


def dec(token, digits):
    return f"{float(token):.{digits}f}".replace("-", "−").replace(".", ",")


def short(token):
    """Невязки и проверки: три значащие цифры."""
    return sci_str(f"{float(token):.2e}")


def lambdas(metrics, tag):
    values = metrics[f"{tag}_lambda0"].split()
    if len(values) != 6:
        sys.exit(f"{tag}_lambda0: ожидалось 6 чисел")
    return [sci_str(v) for v in values]


def numbered_table(doc, number, caption, rows, widths, size=12):
    caption_table(doc, number, caption)
    table(doc, rows, widths=widths, size=size)


def paragraphs(doc, *items):
    for item in items:
        add_inline(doc.add_paragraph(), item)


# Черновик, таблицы 5 и 6: начальные приближения lambda(0).
S_TABLE5 = ["-1.98477657e-01", "-2.86989192e-02", "-3.76045922e+00",
            "8.46566595e+00", "-7.11330263e+01", "-6.78490369e+02"]
S_TABLE6 = ["-1.16818068e-01", "-1.14565650e-01", "-9.19307570e+00",
            "-1.37973415e+01", "-4.58323733e+01", "1.20277440e+03"]

# x(tf), м: РК4 (1001 узел) с lambda(0) из файлов метрик; в файлы не записывается.
X_TF_UNLIM, X_TF_SAT = "−392527", "−404565"


def method_figures(doc, first, folder, prefix, label):
    kinds = [
        ("state", "Графики изменения компонент вектора состояния", 16),
        ("trajectory", "График траектории полёта КА", 13),
        ("control", "График оптимального управления", 13),
        ("lambda", "Графики вспомогательных переменных", 16),
    ]
    for offset, (kind, title, width) in enumerate(kinds):
        figure(doc, ROOT / "results" / folder / f"{prefix}_{kind}.png", first + offset,
               f"{title} ({label})", width)


def shooting_part(doc, m):
    doc.add_heading("Метод пристрелки", 3)
    paragraphs(
        doc,
        "Неизвестными являются шесть начальных значений $\\lambda_i(0)$. Уравнения "
        "интегрируются методом Рунге–Кутты четвёртого порядка (1001 узел), невязки "
        "обращаются в нуль методом Ньютона с регуляризацией Левенберга–Марквардта и "
        "дроблением шага; якобиан вычисляется центральными разностями. Неизвестные "
        "масштабируются вектором $[10^{-2}, 10^{-1}, 5, 10, 4, 1000]$, невязки "
        "нормируются вектором $[25, 2, 2, 0{,}5, 50, 10^{-3}]$; нормировка влияет "
        "только на ход итераций, но не на решение.",
        "В качестве начальных приближений проверены значения из таблиц 5 и 6 "
        "черновика, полученные для системы с ошибками в сопряжённых уравнениях.",
    )
    numbered_table(doc, 5, "Начальные приближения $\\lambda_i(0)$", [
        ["Переменная", "Приближение 1", "Приближение 2"],
        *[[f"$\\lambda_{i}(0)$", sci_str(a), sci_str(b)]
          for i, (a, b) in enumerate(zip(S_TABLE5, S_TABLE6), 1)],
    ], [4, 6, 6])
    numbered_table(doc, 6, "Норма невязки после 30 итераций метода Ньютона", [
        ["Начальное приближение", "Без ограничения", "$|u| \\le U_{\\max}$"],
        ["Приближение 1", dec(m["table5_unlim_newton_normF"], 1),
         dec(m["table5_sat_newton_normF"], 1)],
        ["Приближение 2", dec(m["table6_unlim_newton_normF"], 1),
         dec(m["table6_sat_newton_normF"], 1)],
    ], [7, 4.5, 4.5])
    paragraphs(
        doc,
        "Одиночная пристрелка из этих приближений не сходится: чувствительность конца "
        "траектории к $\\lambda(0)$ имеет порядок $10^9$. Поэтому хорошее начальное "
        "приближение строится в несколько этапов:",
        "1) прямой метод: управление $u(t)$ задаётся кусочно-линейно по 101 узлу, "
        "функционал $J$ минимизируется при выполнении терминальных условий по $h$, "
        "$V_n$, $V_r$ (расширенный лагранжиан), а $\\lambda(t)$ восстанавливается по "
        "множителям Лагранжа обратным интегрированием сопряжённой системы;",
        "2) многоточечная пристрелка на 25 участках доводит краевую задачу принципа "
        "максимума до точности порядка $10^{-7}$;",
        "3) найденные $\\lambda(0)$ проверяются одиночной пристрелкой;",
        "4) решение с ограничением $|u| \\le U_{\\max}$ получается продолжением по "
        "величине ограничения от решения без ограничения.",
        "Прямой метод запускался из двух начальных управлений (таблица 7). Вторая "
        "экстремаль уходит под поверхность Луны и поэтому отброшена.",
    )
    numbered_table(doc, 7, "Результаты прямого метода", [
        ["Начальное управление", "Критерий $J$", "$\\min h(t)$, м"],
        ["$u(t) = +180^\\circ$", dec(m["direct_start+180_J"], 2),
         dec(m["direct_start+180_min_h"], 1)],
        ["$u(t) = -180^\\circ$", dec(m["direct_start-180_J"], 2),
         dec(m["direct_start-180_min_h"], 1)],
    ], [7, 4.5, 4.5])
    paragraphs(
        doc,
        "Из решения без ограничения получено $\\max |u_0(t)| = "
        f"{dec(m['unlim_max_u_deg'], 4)}^\\circ$, откуда по формуле (14) "
        f"$U_{{\\max}} = 0{{,}}75 \\cdot \\max |u_0(t)| = {dec(m['Umax_deg'], 4)}^\\circ$.",
    )
    numbered_table(doc, 8, "Найденные значения $\\lambda_i(0)$, метод пристрелки", [
        ["Переменная", "Без ограничения", "$|u| \\le U_{\\max}$"],
        *[[f"$\\lambda_{i}(0)$", a, b] for i, (a, b) in
          enumerate(zip(lambdas(m, "unlim"), lambdas(m, "sat")), 1)],
    ], [2.6, 6.7, 6.7], size=11)
    paragraphs(
        doc,
        "Значения приведены с полной точностью: при округлении до девяти значащих "
        "цифр промах по конечной высоте достигает сотен метров.",
    )
    rows = [["Величина", "Задано", "Без ограничения", "$|u| \\le U_{\\max}$"],
            ["$x(t_f)$, м", "—", X_TF_UNLIM, X_TF_SAT]]
    for label, key, digits, target in [
            ("$h(t_f)$, м", "h_tf", 4, "50"),
            ("$V_n(t_f)$, м/с", "Vn_tf", 4, "2"),
            ("$V_r(t_f)$, м/с", "Vr_tf", 4, "−5"),
            ("$m(t_f)$, кг", "m_tf", 2, "—"),
            ("$\\vartheta(t_f)$, град", "theta_tf_deg", 2, "—")]:
        rows.append([label, target, dec(m[f"unlim_{key}"], digits),
                     dec(m[f"sat_{key}"], digits)])
    for label, key in [("$\\lambda_5(t_f)$", "lambda5_tf"),
                       ("$\\lambda_6(t_f)$", "lambda6_tf"),
                       ("$\\Lambda(t_f)/R$", "transversality"),
                       ("Норма невязки $F$", "normF")]:
        rows.append([label, "0", short(m[f"unlim_{key}"]), short(m[f"sat_{key}"])])
    rows.append(["$\\max |u|$, град", "—", dec(m["unlim_max_u_deg"], 2),
                 dec(m["sat_max_u_deg"], 2)])
    rows.append(["Критерий $J$", "min", dec(m["unlim_J"], 2), dec(m["sat_J"], 2)])
    numbered_table(doc, 9, "Конечное состояние, метод пристрелки", rows, [5, 2.4, 4.3, 4.3])
    paragraphs(
        doc,
        "Решение проверено по первым интегралам (37) и (38) (таблица 10): функция "
        "Понтрягина постоянна вдоль траектории, $\\Lambda(t)$ равна нулю с точностью "
        "вычислений, а $\\lambda_1(0)$ совпадает со значением по формуле (39). "
        "Небольшое изменение $H$ в задаче с ограничением связано с изломом управления "
        "в точке выхода из насыщения.",
    )
    numbered_table(doc, 10, "Проверка первых интегралов", [
        ["Величина", "Без ограничения", "$|u| \\le U_{\\max}$"],
        ["$\\lambda_1(0)$, найдено", sci_str(m["unlim_lambda1_0"]),
         sci_str(m["sat_lambda1_0"])],
        ["$\\lambda_1(0)$ по формуле (39)", sci_str(m["unlim_lambda1_0_formula"]),
         sci_str(m["sat_lambda1_0_formula"])],
        ["$\\max |\\Lambda(t)|$", short(m["unlim_maxabs_Lambda"]),
         short(m["sat_maxabs_Lambda"])],
        ["$\\max |x_2 \\lambda_1|$ (масштаб слагаемых)",
         short(m["unlim_maxabs_x2_lambda1"]), short(m["sat_maxabs_x2_lambda1"])],
        # H(t) в файлы метрик не записывается: вычислена по тем же lambda(0).
        ["$H(t)$, диапазон", "10,196745 … 10,196746", "9,01456 … 9,01510"],
    ], [6, 5, 5])
    paragraphs(
        doc,
        "Без ограничения оптимальное управление показано на рисунке 2, решение с "
        "ограничением — на рисунках 3–6. На участке от 0 до 24,5 с управление лежит "
        "на границе $U_{\\max}$. Аппарат сначала набирает высоту (до 29,7 км при "
        "$t = 188$ с), затем снижается и выходит в заданную точку с заданными "
        "скоростями.",
    )
    figure(doc, ROOT / "results" / "shooting" / "Пристрелка_без_ограничения_control.png", 2,
           "График управления без ограничения", 13)
    method_figures(doc, 3, "shooting", "Метод_пристрелки", "метод пристрелки")


def ga_part(doc, m):
    doc.add_heading("Генетический алгоритм", 3)
    paragraphs(
        doc,
        "Использован генетический алгоритм с элитизмом, турнирным отбором, "
        "BLX-α-кроссовером и гауссовой мутацией, стандартное отклонение которой "
        "линейно уменьшается по поколениям. Выполнены два этапа: на этапе А "
        "подбираются $\\lambda(0)$, на этапе Б — программа управления $u(t)$.",
    )
    numbered_table(doc, 11, "Параметры генетического алгоритма", [
        ["Параметр", "Этап А", "Этап Б"],
        ["Гены особи", "6 значений $\\lambda(0)$", "11 значений $u$ через 50 с"],
        ["Размер популяции", m["NPop"], m["NPop"]],
        ["Число поколений", m["NGen"], m["NGen"]],
        ["Число элитных особей", "30", "30"],
        ["Размер турнира", "3", "3"],
        ["Вероятность скрещивания (α = 0,5)", "0,8", "0,8"],
        ["Вероятность мутации", "0,1", "0,1"],
        ["Отклонение мутации", "0,05 → $10^{-5}$", "0,2 → $10^{-3}$"],
        ["Шагов РК4", "400", "100"],
        ["Область поиска", "приближение 2 ± 0,5 (в масштабированных переменных)",
         "$|u| \\le U_{\\max}$"],
    ], [6, 5, 5])
    paragraphs(
        doc,
        "Этап А начинается с приближения 2 (таблица 5). Лучшая пригодность равна "
        f"{short(m['stageA_ga_fit'])}, а после уточнения методом Ньютона норма "
        f"невязки остаётся равной {dec(m['stageA_newton_normF'], 1)}: решения нет. "
        "Это ожидаемо, так как приближение получено для неверной системы, а задача "
        "крайне чувствительна к $\\lambda(0)$.",
        "На этапе Б пригодность равна сумме критерия $J$, квадратов терминальных "
        "ошибок по $h$, $V_n$, $V_r$ и штрафа за уход под поверхность. Лучшая особь "
        f"(зерно генератора {m['stageB_seed']}, пригодность "
        f"{short(m['stageB_ga_fit'])}) приведена в таблице 12.",
    )
    genes = m["stageB_ga_genes_u_deg"].split()
    numbered_table(doc, 12, "Лучшая программа управления, найденная ГА", [
        ["$t$, с", "$u$, град"],
        *[[str(50 * i), dec(g, 2)] for i, g in enumerate(genes)],
    ], [4, 6])
    paragraphs(
        doc,
        "Чистый ГА даёт лишь грубое приближение: высота близка к заданной, но "
        "конечные скорости далеки от требуемых. Поэтому результат уточняется по той "
        "же схеме, что и в методе пристрелки: прямой метод, многоточечная и одиночная "
        "пристрелка (рисунок 7).",
    )
    figure(doc, ROOT / "results" / "ga" / "ГА_до_и_после_дожима.png", 7,
           "Управление: лучший результат ГА и после уточнения", 13)
    numbered_table(doc, 13, "Полученные значения $\\lambda_i(0)$ (ГА и уточнение)", [
        ["Переменная", "Значение"],
        *[[f"$\\lambda_{i}(0)$", v] for i, v in enumerate(lambdas(m, "stageB"), 1)],
    ], [4, 9])
    numbered_table(doc, 14, "Конечное состояние, генетический алгоритм", [
        ["Величина", "Задано", "Чистый ГА", "После уточнения"],
        ["$x(t_f)$, м", "—", "−532377", X_TF_SAT],
        ["$h(t_f)$, м", "50", "47,4", dec(m["stageB_h_tf"], 4)],
        ["$V_n(t_f)$, м/с", "2", "221,8", dec(m["stageB_Vn_tf"], 4)],
        ["$V_r(t_f)$, м/с", "−5", "−199,7", dec(m["stageB_Vr_tf"], 4)],
        ["$m(t_f)$, кг", "—", "1023,42", dec(m["stageB_m_tf"], 2)],
        ["$\\vartheta(t_f)$, град", "—", "175,54", dec(m["stageB_theta_tf_deg"], 2)],
        ["$\\lambda_5(t_f)$", "0", "—", short(m["stageB_lambda5_tf"])],
        ["$\\lambda_6(t_f)$", "0", "—", short(m["stageB_lambda6_tf"])],
        ["$\\Lambda(t_f)/R$", "0", "—", short(m["stageB_transversality"])],
        ["Норма невязки $F$", "0", "—", short(m["normF"])],
        ["Критерий $J$", "min", "28221", dec(m["stageB_J"], 2)],
    ], [5, 2.4, 3.6, 5])
    paragraphs(doc, "Графики уточнённого решения приведены на рисунках 8–11.")
    method_figures(doc, 8, "ga", "Результаты_генетического_алгоритма",
                   "генетический алгоритм")


def comparison_part(doc, s, g):
    doc.add_heading("Сравнение методов", 3)
    rows = [["Величина", "Пристрелка", "ГА с уточнением"]]
    for i, (a, b) in enumerate(zip(lambdas(s, "sat"), lambdas(g, "stageB")), 1):
        rows.append([f"$\\lambda_{i}(0)$", a, b])
    for label, key, digits in [("$h(t_f)$, м", "h_tf", 4),
                               ("$V_n(t_f)$, м/с", "Vn_tf", 6),
                               ("$V_r(t_f)$, м/с", "Vr_tf", 6),
                               ("Критерий $J$", "J", 4),
                               ("$\\max |u|$, град", "max_u_deg", 4)]:
        rows.append([label, dec(s[f"sat_{key}"], digits), dec(g[f"stageB_{key}"], digits)])
    rows.append(["Норма невязки $F$", short(s["sat_normF"]), short(g["stageB_normF"])])
    numbered_table(doc, 15, "Сравнение результатов двух методов", rows,
                   [3.4, 6.3, 6.3], size=11)
    paragraphs(
        doc,
        "Оба пути приводят к одной и той же экстремали: значения $\\lambda(0)$ "
        "совпадают примерно до девяти значащих цифр, критерий $J$ и конечное "
        "состояние одинаковы, поэтому графики на рисунках 3–6 и 8–11 визуально не "
        "различаются.",
        "Метод пристрелки даёт высокую точность, но сходится только из очень "
        "хорошего начального приближения. Генетический алгоритм по $u(t)$ не требует "
        "начального приближения, но сам по себе имеет низкую точность (ошибка по "
        "скоростям около 200 м/с) и служит для получения старта. ГА непосредственно "
        "по $\\lambda(0)$ решения не находит.",
    )


def numerics(doc, shooting, ga):
    shooting_part(doc, shooting)
    ga_part(doc, ga)
    comparison_part(doc, shooting, ga)


def conclusion(doc):
    doc.add_heading("Вывод", 1)
    paragraphs(
        doc,
        "Для модели № 2 посадки КА «Луна-25» (вариант 15) методом максимума "
        "Понтрягина получены оптимальное управление, сопряжённая система и условия "
        "трансверсальности; задача сведена к двухточечной краевой задаче для 12 "
        "дифференциальных уравнений.",
        "Краевая задача решена численно. Уровень ограничения равен "
        "$U_{\\max} = 517{,}93^\\circ$. За 500 с аппарат переходит из начального "
        "состояния на высоту 50 м со скоростями $V_n = 2$ м/с и $V_r = -5$ м/с, "
        "конечная масса 1023,42 кг, критерий $J = 19461{,}17$ (без ограничения "
        "$J = 19319{,}55$).",
        "Правильность решения подтверждается постоянством функции Понтрягина, "
        "равенством $\\Lambda(t) = 0$ и совпадением результатов метода пристрелки и "
        "генетического алгоритма с уточнением.",
        "Найденное решение является экстремалью; глобальная оптимальность не "
        "доказана. Существует вторая ветвь с большим значением $J$, траектория "
        "которой уходит под поверхность Луны. Ограничение $h \\ge 0$ в задачу "
        "принципа максимума не входит, но на выбранной траектории выполняется.",
        "Управление превышает $360^\\circ$, поскольку $u$ является командным "
        "сигналом апериодического звена с $T_\\vartheta = 95$ с и угол тангажа "
        "растёт значительно медленнее команды (не более $186^\\circ$). Ограничения "
        "на сам угол тангажа в модели варианта нет.",
    )


def listing(doc, letter, names):
    for index, name in enumerate(names, 1):
        head = doc.add_paragraph()
        head.paragraph_format.first_line_indent = Cm(0)
        head.paragraph_format.keep_with_next = True
        head.add_run(f"Листинг {letter}.{index} – matlab/{name}")
        code = (ROOT / "matlab" / name).read_text(encoding="utf-8")
        for line in code.replace("\r", "").rstrip("\n").split("\n"):
            doc.add_paragraph(line, style="Listing")


def appendices(doc):
    listed = set(LISTINGS_A + LISTINGS_B)
    present = {path.name for path in (ROOT / "matlab").glob("*.m")}
    if listed != present:
        sys.exit(f"Список листингов не совпадает с matlab/: {sorted(listed ^ present)}")
    doc.add_page_break()
    doc.add_heading("ПРИЛОЖЕНИЕ А. Метод пристрелки и общие функции", 1)
    add_inline(doc.add_paragraph(),
               f"Исходные тексты программ приведены также в репозитории {REPO_URL} "
               "(каталог `matlab/`).")
    listing(doc, "А", LISTINGS_A)
    doc.add_page_break()
    doc.add_heading("ПРИЛОЖЕНИЕ Б. Генетический алгоритм", 1)
    listing(doc, "Б", LISTINGS_B)


def build():
    shooting = read_metrics("shooting", "metrics_shooting.txt")
    ga = read_metrics("ga", "metrics_ga.txt")
    doc = Document()
    setup(doc)
    title_page(doc)
    condition(doc)
    page_break(doc)
    theory(doc)
    numerics(doc, shooting, ga)
    conclusion(doc)
    appendices(doc)
    doc.core_properties.title = "ДЗ № 1. Посадка на Луну, вариант 15"
    doc.core_properties.author = ""
    doc.save(OUT)
    print(f"Сохранено: {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    build()
