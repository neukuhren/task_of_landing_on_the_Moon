# Аналитическое решение задачи посадки КА «Луна-25» методом максимума Понтрягина (вариант 15)

> Численные таблицы черновика PDF ($U_{\max}$, таблицы 5–8, графики) устарели до пересчёта, см. раздел «Служебные замечания».

## 1. Постановка задачи

### 1.1. Математическая модель

Рассматривается участок 2–4 посадки КА «Луна-25» в плоскости $xy$. Тяга двигателя постоянна, управление осуществляется изменением угла тангажа. По варианту 15 используется модель №2, учитывающая инерционность контура управления.

Вектор состояния:

$$\mathbf{x} = \begin{bmatrix} x_1 & x_2 & x_3 & x_4 & x_5 & x_6 \end{bmatrix}^{\mathrm{T}} = \begin{bmatrix} x & y & V_x & V_y & m & \vartheta \end{bmatrix}^{\mathrm{T}} \qquad (1)$$

Вспомогательные величины: расстояние до центра Луны $R$, угол положения $\varphi$, угол направления тяги $\psi$, высота $h$, ускорения от притяжения $A$ и от тяги $B$:

$$R = \sqrt{x_1^2 + x_2^2}, \quad \sin\varphi = \frac{x_1}{R}, \quad \cos\varphi = \frac{x_2}{R}, \quad \psi = x_6 + \varphi, \quad h = R - R_L, \quad A = \frac{\mu}{R^2}, \quad B = \frac{P}{x_5} \qquad (2)$$

Радиальная и нормальная составляющие скорости:

$$V_r = x_3 \sin\varphi + x_4 \cos\varphi, \qquad V_n = x_4 \sin\varphi - x_3 \cos\varphi \qquad (3)$$

Уравнения движения в нормальной форме Коши $\dot{\mathbf{x}} = \mathbf{f}(\mathbf{x}, u)$:

$$\begin{cases} \dot{x}_1 = x_3, \\ \dot{x}_2 = x_4, \\ \dot{x}_3 = -A \sin\varphi - B \cos\psi, \\ \dot{x}_4 = -A \cos\varphi + B \sin\psi, \\ \dot{x}_5 = -K P, \\ \dot{x}_6 = \dfrac{u - x_6}{T_\vartheta}. \end{cases} \qquad (4)$$

Все углы и управление $u$ в уравнениях и в функционале качества выражены в радианах; в градусы они переводятся только при построении графиков.

### 1.2. Параметры модели

| Параметр | Значение |
|---|---|
| Тяга двигателя $P$ | 4414,545 Н |
| Гравитационный параметр Луны $\mu$ | $4{,}9028 \cdot 10^{12}$ м³/с² |
| Коэффициент расхода $K$ | $8 \cdot 10^{-5}$ кг/(Н·с) |
| Постоянная времени $T_\vartheta$ | 95 с |
| Радиус Луны $R_L$ | 1 737 400 м |

### 1.3. Функционал качества и тип задачи

Время окончания фиксировано: $t_0 = 0$, $t_f = 500$ с. Управление ограничено: $|u(t)| \le U_{\max}$, $k_u = 0{,}75$. Минимизируется функционал

$$J = \int_{t_0}^{t_f} \left( \mathbf{q}^{\mathrm{T}} \mathbf{Q} \mathbf{q} + u^2 \right) dt, \qquad (5)$$

где

$$\mathbf{q} = \begin{bmatrix} h \\ V_n \\ V_r \end{bmatrix}, \qquad \mathbf{Q} = \begin{bmatrix} 18000^{-2} & 0 & 0 \\ 0 & 200^{-2} & 0 \\ 0 & 0 & 1650^{-2} \end{bmatrix} \qquad (6)$$

Подынтегральная функция (функция Лагранжа):

$$L(\mathbf{x}, u) = \frac{h^2}{18000^2} + \frac{V_n^2}{200^2} + \frac{V_r^2}{1650^2} + u^2 \qquad (7)$$

## 2. Функция Понтрягина

Введём вектор вспомогательных переменных $\boldsymbol{\lambda} = [\lambda_1, \ldots, \lambda_6]^{\mathrm{T}}$ и функцию

$$H(\mathbf{x}, \boldsymbol{\lambda}, u) = L(\mathbf{x}, u) + \boldsymbol{\lambda}^{\mathrm{T}} \mathbf{f}(\mathbf{x}, u) \qquad (8)$$

В развёрнутом виде:

$$\begin{aligned} H = {} & \frac{h^2}{18000^2} + \frac{V_n^2}{200^2} + \frac{V_r^2}{1650^2} + u^2 + \lambda_1 x_3 + \lambda_2 x_4 + \lambda_3 \left( -A \sin\varphi - B \cos\psi \right) \\ & + \lambda_4 \left( -A \cos\varphi + B \sin\psi \right) - \lambda_5 K P + \lambda_6 \frac{u - x_6}{T_\vartheta} \end{aligned} \qquad (9)$$

Классическая запись принципа максимума использует функцию $\mathcal{H} = -L + \boldsymbol{\Psi}^{\mathrm{T}} \mathbf{f}$, которая на оптимальном управлении достигает максимума. При замене $\boldsymbol{\lambda} = -\boldsymbol{\Psi}$ имеем $H = -\mathcal{H}$, поэтому максимум $\mathcal{H}$ по $u$ равносилен минимуму $H$ по $u$:

$$u^*(t) = \arg\min_{|u| \le U_{\max}} H(\mathbf{x}^*(t), \boldsymbol{\lambda}^*(t), u) \qquad (10)$$

## 3. Оптимальное управление

### 3.1. Без ограничения

Функция $H$ зависит от управления только через слагаемые $u^2 + \lambda_6 u / T_\vartheta$. Условие стационарности:

$$\frac{\partial H}{\partial u} = 2u + \frac{\lambda_6}{T_\vartheta} = 0 \qquad (11)$$

откуда

$$u_0(t) = -\frac{\lambda_6(t)}{2 T_\vartheta} = -\frac{\lambda_6(t)}{190} \qquad (12)$$

Так как $\partial^2 H / \partial u^2 = 2 > 0$, найденная точка доставляет минимум $H$.

### 3.2. С ограничением $|u| \le U_{\max}$

Функция $H$ является выпуклой квадратичной функцией $u$, поэтому её минимум на отрезке $[-U_{\max}, U_{\max}]$ достигается в точке (12), если она принадлежит отрезку, и на ближайшей границе в противном случае:

$$u^*(t) = \begin{cases} U_{\max}, & -\dfrac{\lambda_6(t)}{2 T_\vartheta} > U_{\max}, \\ -\dfrac{\lambda_6(t)}{2 T_\vartheta}, & \left| \dfrac{\lambda_6(t)}{2 T_\vartheta} \right| \le U_{\max}, \\ -U_{\max}, & -\dfrac{\lambda_6(t)}{2 T_\vartheta} < -U_{\max}. \end{cases} \qquad (13)$$

Уровень ограничения определяется по решению краевой задачи без ограничения:

$$U_{\max} = k_u \max_{t \in [t_0, t_f]} |U_0(t)|, \qquad k_u = 0{,}75, \qquad (14)$$

где $U_0(t)$ есть управление (12), полученное из этого решения.

## 4. Уравнения для вспомогательных переменных

Вспомогательные переменные удовлетворяют системе

$$\dot{\lambda}_i = -\frac{\partial H}{\partial x_i}, \qquad i = 1, \ldots, 6. \qquad (15)$$

Ограничение на управление не зависит от $\mathbf{x}$, поэтому при насыщении уравнения (15) не меняются.

### 4.1. Вспомогательные производные

Производные $R$, $\varphi$ и $A$ по координатам:

$$\frac{\partial R}{\partial x_1} = \frac{x_1}{R}, \quad \frac{\partial R}{\partial x_2} = \frac{x_2}{R}, \quad \frac{\partial \varphi}{\partial x_1} = \frac{x_2}{R^2}, \quad \frac{\partial \varphi}{\partial x_2} = -\frac{x_1}{R^2}, \quad \frac{\partial A}{\partial x_1} = -\frac{2 \mu x_1}{R^4}, \quad \frac{\partial A}{\partial x_2} = -\frac{2 \mu x_2}{R^4} \qquad (16)$$

Из (3) следует $\partial V_r / \partial \varphi = -V_n$ и $\partial V_n / \partial \varphi = V_r$, поэтому

$$\frac{\partial V_r}{\partial x_1} = -V_n \frac{x_2}{R^2}, \quad \frac{\partial V_r}{\partial x_2} = V_n \frac{x_1}{R^2}, \quad \frac{\partial V_n}{\partial x_1} = V_r \frac{x_2}{R^2}, \quad \frac{\partial V_n}{\partial x_2} = -V_r \frac{x_1}{R^2} \qquad (17)$$

$$\frac{\partial V_r}{\partial x_3} = \frac{x_1}{R}, \quad \frac{\partial V_r}{\partial x_4} = \frac{x_2}{R}, \quad \frac{\partial V_n}{\partial x_3} = -\frac{x_2}{R}, \quad \frac{\partial V_n}{\partial x_4} = \frac{x_1}{R} \qquad (18)$$

Обозначим

$$D = \frac{1}{200^2} - \frac{1}{1650^2} \qquad (19)$$

Тогда производные функции Лагранжа:

$$\begin{cases} \dfrac{\partial L}{\partial x_1} = \dfrac{2 h x_1}{18000^2 R} + 2 D V_r V_n \dfrac{x_2}{R^2}, \\ \dfrac{\partial L}{\partial x_2} = \dfrac{2 h x_2}{18000^2 R} - 2 D V_r V_n \dfrac{x_1}{R^2}, \\ \dfrac{\partial L}{\partial x_3} = \dfrac{2 V_r x_1}{1650^2 R} - \dfrac{2 V_n x_2}{200^2 R}, \\ \dfrac{\partial L}{\partial x_4} = \dfrac{2 V_r x_2}{1650^2 R} + \dfrac{2 V_n x_1}{200^2 R}, \\ \dfrac{\partial L}{\partial x_5} = \dfrac{\partial L}{\partial x_6} = 0. \end{cases} \qquad (20)$$

Производные правых частей $g_3 = -A \sin\varphi - B \cos\psi$ и $g_4 = -A \cos\varphi + B \sin\psi$:

$$\begin{cases} \dfrac{\partial g_3}{\partial x_1} = \dfrac{2 \mu x_1}{R^4} \sin\varphi + \left( -A \cos\varphi + B \sin\psi \right) \dfrac{x_2}{R^2}, \\ \dfrac{\partial g_3}{\partial x_2} = \dfrac{2 \mu x_2}{R^4} \sin\varphi - \left( -A \cos\varphi + B \sin\psi \right) \dfrac{x_1}{R^2}, \\ \dfrac{\partial g_4}{\partial x_1} = \dfrac{2 \mu x_1}{R^4} \cos\varphi + \left( A \sin\varphi + B \cos\psi \right) \dfrac{x_2}{R^2}, \\ \dfrac{\partial g_4}{\partial x_2} = \dfrac{2 \mu x_2}{R^4} \cos\varphi - \left( A \sin\varphi + B \cos\psi \right) \dfrac{x_1}{R^2}, \end{cases} \qquad (21)$$

$$\frac{\partial g_3}{\partial x_5} = \frac{P}{x_5^2} \cos\psi, \quad \frac{\partial g_4}{\partial x_5} = -\frac{P}{x_5^2} \sin\psi, \quad \frac{\partial g_3}{\partial x_6} = B \sin\psi, \quad \frac{\partial g_4}{\partial x_6} = B \cos\psi \qquad (22)$$

### 4.2. Система для $\boldsymbol{\lambda}(t)$

Введём обозначения

$$G = \lambda_3 x_1 + \lambda_4 x_2, \qquad S = \lambda_3 \sin\psi + \lambda_4 \cos\psi, \qquad C = \lambda_3 \cos\psi - \lambda_4 \sin\psi \qquad (23)$$

Подставляя (20)–(22) в (15), получаем:

$$\begin{cases} \dot{\lambda}_1 = -\dfrac{2 h x_1}{18000^2 R} - 2 D V_r V_n \dfrac{x_2}{R^2} + \dfrac{\mu \lambda_3}{R^3} - \dfrac{3 \mu x_1 G}{R^5} - \dfrac{P x_2 S}{x_5 R^2}, \\ \dot{\lambda}_2 = -\dfrac{2 h x_2}{18000^2 R} + 2 D V_r V_n \dfrac{x_1}{R^2} + \dfrac{\mu \lambda_4}{R^3} - \dfrac{3 \mu x_2 G}{R^5} + \dfrac{P x_1 S}{x_5 R^2}, \\ \dot{\lambda}_3 = -\lambda_1 - \dfrac{2 V_r x_1}{1650^2 R} + \dfrac{2 V_n x_2}{200^2 R}, \\ \dot{\lambda}_4 = -\lambda_2 - \dfrac{2 V_r x_2}{1650^2 R} - \dfrac{2 V_n x_1}{200^2 R}, \\ \dot{\lambda}_5 = -\dfrac{P C}{x_5^2}, \\ \dot{\lambda}_6 = -\dfrac{P S}{x_5} + \dfrac{\lambda_6}{T_\vartheta}. \end{cases} \qquad (24)$$

## 5. Граничные условия

### 5.1. Начальные условия, $t_0 = 0$

Начальные значения: $x = 0$, $h = 18000$ м, $V_r = 0$, $V_n = 1650$ м/с, $m = 1200$ кг, $\vartheta = 0$. Из (3) при $\varphi = 0$ имеем $V_n = -x_3$ и $V_r = x_4$, поэтому

$$\mathbf{x}(0) = \begin{bmatrix} 0 & R_L + 18000 & -1650 & 0 & 1200 & 0 \end{bmatrix}^{\mathrm{T}} \qquad (25)$$

### 5.2. Терминальные условия, $t_f = 500$ с

$$\begin{cases} h(t_f) = \sqrt{x_1^2(t_f) + x_2^2(t_f)} - R_L = 50 \text{ м}, \\ V_r(t_f) = x_3(t_f) \sin\varphi(t_f) + x_4(t_f) \cos\varphi(t_f) = -5 \text{ м/с}, \\ V_n(t_f) = x_4(t_f) \sin\varphi(t_f) - x_3(t_f) \cos\varphi(t_f) = 2 \text{ м/с}. \end{cases} \qquad (26)$$

Величины $x(t_f)$, $m(t_f)$ и $\vartheta(t_f)$ не заданы.

## 6. Условия трансверсальности

Терминального слагаемого в функционале (5) нет, а конечное состояние принадлежит многообразию $\mathbf{g}(\mathbf{x}(t_f)) = 0$, где $\mathbf{g} = [h - 50, \; V_r + 5, \; V_n - 2]^{\mathrm{T}}$. Условие трансверсальности требует, чтобы вектор $\boldsymbol{\lambda}(t_f)$ был ортогонален любому касательному вектору этого многообразия:

$$\boldsymbol{\lambda}^{\mathrm{T}}(t_f) \, \delta \mathbf{x}(t_f) = 0 \quad \text{при} \quad \frac{\partial \mathbf{g}}{\partial \mathbf{x}} \delta \mathbf{x}(t_f) = 0 \qquad (27)$$

### 6.1. Свободные масса и угол тангажа

Условия (26) не содержат $x_5$ и $x_6$, поэтому

$$\lambda_5(t_f) = 0, \qquad \lambda_6(t_f) = 0 \qquad (28)$$

### 6.2. Свободное положение вдоль поверхности

При постоянных $h$, $V_r$, $V_n$ свободным остаётся угол $\varphi$. Многообразие параметризуется так:

$$x_1 = R \sin\varphi, \quad x_2 = R \cos\varphi, \quad x_3 = V_r \sin\varphi - V_n \cos\varphi, \quad x_4 = V_r \cos\varphi + V_n \sin\varphi \qquad (29)$$

Дифференцируя по $\varphi$, получаем касательный вектор

$$\frac{\partial}{\partial \varphi} \begin{bmatrix} x_1 \\ x_2 \\ x_3 \\ x_4 \end{bmatrix} = \begin{bmatrix} x_2 \\ -x_1 \\ x_4 \\ -x_3 \end{bmatrix} \qquad (30)$$

Следовательно, третье условие трансверсальности имеет вид

$$x_2(t_f) \lambda_1(t_f) - x_1(t_f) \lambda_2(t_f) + x_4(t_f) \lambda_3(t_f) - x_3(t_f) \lambda_4(t_f) = 0 \qquad (31)$$

или, после деления на $x_2(t_f) \ne 0$,

$$\lambda_1(t_f) - \lambda_2(t_f) \frac{x_1(t_f)}{x_2(t_f)} + \frac{\lambda_3(t_f) x_4(t_f) - \lambda_4(t_f) x_3(t_f)}{x_2(t_f)} = 0 \qquad (32)$$

Всего получено 12 граничных условий для 12 дифференциальных уравнений: шесть начальных (25), три терминальных (26) и три условия трансверсальности (28), (31).

## 7. Оптимальная траектория $\mathbf{x}^*(t)$, $\boldsymbol{\lambda}^*(t)$

Функции $\mathbf{x}^*(t)$ и $\boldsymbol{\lambda}^*(t)$ являются решением двухточечной краевой задачи для системы

$$\dot{\mathbf{x}}^* = \mathbf{f}(\mathbf{x}^*, u^*), \qquad \dot{\boldsymbol{\lambda}}^* = -\left. \frac{\partial H}{\partial \mathbf{x}} \right|_{\mathbf{x}^*, \boldsymbol{\lambda}^*, u^*} \qquad (33)$$

то есть уравнений (4) и (24) с управлением (13) и условиями (25), (26), (28), (31).

### 7.1. Составляющие, выражаемые в квадратурах

Масса находится явно:

$$m^*(t) = x_5^*(t) = 1200 - K P t, \qquad m^*(t_f) \approx 1023{,}42 \text{ кг} \qquad (34)$$

Угол тангажа выражается через управление:

$$\vartheta^*(t) = x_6^*(t) = \frac{1}{T_\vartheta} \int_0^t e^{-(t - s)/T_\vartheta} u^*(s) \, ds \qquad (35)$$

С учётом (28)

$$\lambda_5^*(t) = \int_t^{t_f} \frac{P C(s)}{x_5^2(s)} \, ds, \qquad \lambda_6^*(t) = \int_t^{t_f} e^{-(s - t)/T_\vartheta} \frac{P S(s)}{x_5(s)} \, ds \qquad (36)$$

Для $x_1^*, \ldots, x_4^*$ и $\lambda_1^*, \ldots, \lambda_4^*$ аналитического решения в элементарных функциях получить не удаётся, они определяются численно.

### 7.2. Первые интегралы

Система автономна, поэтому на оптимальной траектории

$$H(\mathbf{x}^*(t), \boldsymbol{\lambda}^*(t), u^*(t)) = \mathrm{const} \qquad (37)$$

Задача инвариантна относительно поворота вокруг центра Луны, поэтому сохраняется величина

$$\Lambda(t) = x_2 \lambda_1 - x_1 \lambda_2 + x_4 \lambda_3 - x_3 \lambda_4 = \mathrm{const} \qquad (38)$$

Из условия (31) следует $\Lambda(t) \equiv 0$. Подстановка (25) в (38) даёт связь начальных значений:

$$\lambda_1(0) = -\frac{1650 \, \lambda_4(0)}{R_L + 18000} \qquad (39)$$

Интегралы (37) и (38) служат проверкой правильности численного решения.

## 8. Краевая задача для численного решения

Неизвестным является вектор начальных значений вспомогательных переменных

$$\boldsymbol{\alpha} = \begin{bmatrix} \lambda_1(0) & \lambda_2(0) & \lambda_3(0) & \lambda_4(0) & \lambda_5(0) & \lambda_6(0) \end{bmatrix}^{\mathrm{T}} \qquad (40)$$

Он должен обращать в нуль вектор невязок

$$\mathbf{F}(\boldsymbol{\alpha}) = \begin{bmatrix} h(t_f) - 50 \\ V_n(t_f) - 2 \\ V_r(t_f) + 5 \\ \lambda_5(t_f) \\ \lambda_6(t_f) \\ \Lambda(t_f) / x_2(t_f) \end{bmatrix} = 0 \qquad (41)$$

Связь (39) позволяет исключить $\lambda_1(0)$; тогда остаётся пять неизвестных и первые пять невязок. Уравнение $\mathbf{F}(\boldsymbol{\alpha}) = 0$ решается методом пристрелки (метод Ньютона) и генетическим алгоритмом; компоненты $\mathbf{F}$ при этом нормируются.

## Служебные замечания (удалить перед сдачей)

### Что устарело в черновике PDF

Численные результаты черновика получены по программе с ошибками в уравнениях для $\lambda_1, \ldots, \lambda_4$ и в условии трансверсальности. До пересчёта их нельзя переносить в отчёт:

- $\max |U_0| = 847{,}7233^\circ$ и $U_{\max} = 635{,}7925^\circ$;
- таблицы 5–8 (значения $\lambda_i(0)$ и конечное состояние);
- рисунки 2–9;
- выводы о сходимости пристрелки и генетического алгоритма.

То же относится к графикам и метрикам в `results/`, полученным той же версией программы. Заданные $h$, $V_n$, $V_r$ на такой программе достижимы, но найденное управление не является экстремалью.

### Отличия от черновика и от программы

1. Формулы (37), (38) черновика: пропущено слагаемое с $\lambda_2$ и использована частная производная $\partial\varphi / \partial x_1$ вместо производной вдоль многообразия. Верно условие (31).
2. Система (32) черновика совпадает с (24), но листинг в приложении и `matlab/f_ode.m` (коммит 8d82099) ей не соответствуют: в $\dot{\lambda}_1$, $\dot{\lambda}_2$ неверен знак слагаемого с $h$; в $\dot{\lambda}_3$, $\dot{\lambda}_4$ неверны знак и переставлены веса $200^{-2}$ и $1650^{-2}$.
3. В `residual_terminal.m` и `ga_fitness_batch.m` той же версии пропущено слагаемое с $\lambda_2$.

### Проверка формул

Правые части (24) сверены в пробной точке в GNU Octave с численными производными $-\partial H / \partial x_i$: максимальное относительное расхождение $9{,}5 \cdot 10^{-8}$. На пробной траектории с формулами (24) величины $H$ и $\Lambda$ сохраняются; со старым `f_ode.m` значение $H$ (около 294) изменяется на 75.

### Что уточнить у преподавателя

Порядок компонент $\mathbf{q}$ в методичке однозначно не задан. Здесь принят порядок $[h, V_n, V_r]$, как в таблице 3, черновике и программе. По смыслу нормировки веса могли предназначаться для порядка $[h, V_r, V_n]$, так как $V_n(0) = 1650$ м/с. Если верен второй вариант, в (6), (7), (19), (20) и (24) веса $200^{-2}$ и $1650^{-2}$ меняются местами.

### К защите

При принятых в методичке знаках и $\vartheta = 0$ тяга в начальный момент направлена по скорости ($x_3(0) < 0$ и $\dot{x}_3 = -B < 0$). Для торможения угол $\psi$ должен быть близок к $180^\circ$, поэтому управление достигает сотен градусов.
