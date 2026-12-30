% Пристрелка для варианта 15 (Луна-25, модель 2).
% Шаг 0: Ньютон напрямую от lambda(0) из табл. 5 и табл. 6 отчёта (диагностика).
% Шаг 1: без ограничения на u — прямой метод (начальное приближение) ->
%        многоточечная пристрелка -> проверка одиночной пристрелкой.
% Шаг 2: Umax = ku*max|u0|, продолжение по Umax -> решение с |u| <= Umax.
clear; clc; close all;

ROOT = fileparts(mfilename('fullpath'));
addpath(ROOT);
REPO_ROOT = fileparts(ROOT);
RESULTS = fullfile(REPO_ROOT, 'results', 'shooting');
if ~exist(RESULTS, 'dir')
    mkdir(RESULTS);
end

p = default_model_params();
x0 = initial_state(p);

N = 1001;                       % узлов РК4 для одиночной пристрелки
M = 25;                         % участков многоточечной пристрелки
NS = (N - 1) / M;               % шагов РК4 на участок (та же сетка)
t = linspace(0, p.tf, N);
tol = 1e-4;                     % ниже ~1e-5 не даёт точность разностного якобиана

s_table = [-1.98477657e-01, -1.16818068e-01;
           -2.86989192e-02, -1.14565650e-01;
           -3.76045922e+00, -9.19307570e+00;
            8.46566595e+00, -1.37973415e+01;
           -7.11330263e+01, -4.58323733e+01;
           -6.78490369e+02,  1.20277440e+03];
table_names = {'table5', 'table6'};

fid = fopen(fullfile(RESULTS, 'metrics_shooting.txt'), 'w');
if fid < 0
    error('Не удалось открыть metrics_shooting.txt на запись.');
end

%% Шаг 0a: Ньютон от табличных lambda(0), без ограничения
for k = 1:2
    fprintf('\n=== Ньютон от %s, без ограничения ===\n', table_names{k});
    [~, ~, it, F] = shooting_newton(x0, s_table(:,k), p, tol, 30, N);
    fprintf(fid, '%s_unlim_newton_iter=%d\n', table_names{k}, it);
    fprintf(fid, '%s_unlim_newton_normF=%.3e\n', table_names{k}, norm(F));
end

%% Шаг 1: без ограничения
starts = [pi, -pi];
best = [];
for k = 1:numel(starts)
    fprintf('\n=== Прямой метод, старт u(t) = %+.0f град ===\n', rad2deg(starts(k)));
    sol = direct_solve(x0, starts(k)*ones(101, 1), p);
    fprintf('  J = %.2f, min h(t) = %.1f м\n', sol.J, sol.minh);
    fprintf(fid, 'direct_start%+d_J=%.2f\n', round(rad2deg(starts(k))), sol.J);
    fprintf(fid, 'direct_start%+d_min_h=%.1f\n', round(rad2deg(starts(k))), sol.minh);
    % Экстремали, уходящие под поверхность, физически не реализуемы.
    if sol.minh >= 0 && (isempty(best) || sol.J < best.J)
        best = sol;
    end
end
if isempty(best)
    error('Прямой метод не нашёл траектории с h(t) >= 0.');
end

tk = (0:M-1) * p.tf / M;
Z = interp1(best.t, [best.X; best.L].', tk).';
[Z, ok, it, nr] = multiple_shooting(Z, p, NS, 30, 1e-7);
fprintf('\nМноготочечная пристрелка: сошлась=%d, итераций=%d, |r|=%.3e\n', ok, it, nr);
if ~ok
    error('Многоточечная пристрелка не сошлась.');
end

fprintf('\n=== Одиночная пристрелка, без ограничения ===\n');
tic;
[Y0, s_unlim, iter0, F0] = shooting_newton(x0, Z(7:12,1), p, tol, 15, N);
print_results(t, Y0, s_unlim, norm(F0), iter0, toc, p, 'Шаг 1 (без ограничений)');
write_metrics(fid, 'unlim', t, Y0, p);

umax0 = max(abs(-Y0(12,:) / (2*p.T)));
p.Umax = p.ku * umax0;
fprintf('\nmax|u0| = %.4f град, Umax = %.2f*max|u0| = %.4f град\n', ...
    rad2deg(umax0), p.ku, rad2deg(p.Umax));
fprintf(fid, 'Umax_deg=%.6f\n', rad2deg(p.Umax));

%% Шаг 2: с ограничением |u| <= Umax (продолжение по величине ограничения)
p.use_sat = true;
Umax = p.Umax;
for um = linspace(umax0, Umax, 5)
    if um == umax0
        continue;
    end
    p.Umax = um;
    [Z, ok, it, nr] = multiple_shooting(Z, p, NS, 30, 1e-7);
    fprintf('Umax = %.3f град: сошлась=%d, итераций=%d, |r|=%.3e\n', ...
        rad2deg(um), ok, it, nr);
    if ~ok
        error('Продолжение по Umax не сошлось.');
    end
end
p.Umax = Umax;

fprintf('\n=== Одиночная пристрелка, |u| <= Umax ===\n');
tic;
[Y, s, iter, F] = shooting_newton(x0, Z(7:12,1), p, tol, 15, N);
print_results(t, Y, s, norm(F), iter, toc, p, 'Шаг 2 (с ограничением)');
write_metrics(fid, 'sat', t, Y, p);
fprintf(fid, 'normF=%.12e\n', norm(F));

%% Шаг 0b: Ньютон от табличных lambda(0), с ограничением
for k = 1:2
    fprintf('\n=== Ньютон от %s, |u| <= Umax ===\n', table_names{k});
    [~, ~, it, Fk] = shooting_newton(x0, s_table(:,k), p, tol, 30, N);
    fprintf(fid, '%s_sat_newton_iter=%d\n', table_names{k}, it);
    fprintf(fid, '%s_sat_newton_normF=%.3e\n', table_names{k}, norm(Fk));
end
fclose(fid);

p_unlim = p;
p_unlim.use_sat = false;
p_unlim.Umax = inf;
plot_results(t, Y0, p_unlim, 'Пристрелка без ограничения', RESULTS);
plot_results(t, Y, p, 'Метод пристрелки', RESULTS);
fprintf('Графики и метрики: %s\n', RESULTS);
