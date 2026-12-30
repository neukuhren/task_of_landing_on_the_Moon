% Генетический алгоритм (вариант 15). Запускать после PRISTRELKA_ITOGI (берётся Umax).
% Этап A: ГА по lambda(0) в рамке вокруг табл. 6 отчёта + дожим Ньютоном.
% Этап B: ГА по программе управления u(t) -> дожим: прямой метод ->
%         многоточечная -> одиночная пристрелка по lambda(0).
% GA_FAST=1 — укороченные популяции (проверка), иначе NPop=2000, NGen=200.
clear; clc; close all;

ROOT = fileparts(mfilename('fullpath'));
addpath(ROOT);
REPO_ROOT = fileparts(ROOT);
RESULTS = fullfile(REPO_ROOT, 'results', 'ga');
if ~exist(RESULTS, 'dir')
    mkdir(RESULTS);
end

fast_env = getenv('GA_FAST');
ga_fast = ~isempty(fast_env) && ~strcmp(fast_env, '0');

p = default_model_params();
p.use_sat = true;
x0 = initial_state(p);

shoot_metrics = fullfile(REPO_ROOT, 'results', 'shooting', 'metrics_shooting.txt');
if ~exist(shoot_metrics, 'file')
    error('Сначала запустите PRISTRELKA_ITOGI.m (нужен Umax).');
end
tok = regexp(fileread(shoot_metrics), 'Umax_deg=([0-9.]+)', 'tokens', 'once');
p.Umax = deg2rad(str2double(tok{1}));
fprintf('Umax из пристрелки: %.4f град\n', rad2deg(p.Umax));

ga_p.NPop = 2000;
ga_p.NGen = 200;
if ga_fast
    ga_p.NPop = 400;
    ga_p.NGen = 100;
    fprintf('Режим GA_FAST: NPop=%d, NGen=%d\n', ga_p.NPop, ga_p.NGen);
end
ga_p.NElite = 30;
ga_p.TournK = 3;
ga_p.Pc = 0.8;
ga_p.Pm = 0.10;
ga_p.Alpha = 0.5;

is_octave = exist('OCTAVE_VERSION', 'builtin') > 0;
N = 1001;
t = linspace(0, p.tf, N);
tol = 1e-4;

fid = fopen(fullfile(RESULTS, 'metrics_ga.txt'), 'w');
if fid < 0
    error('Не удалось открыть metrics_ga.txt на запись.');
end
fprintf(fid, 'NPop=%d\nNGen=%d\n', ga_p.NPop, ga_p.NGen);

%% Этап A: ГА по lambda(0)
if is_octave
    rand('state', 1); randn('state', 1);
else
    rng(1);
end
s0 = [-1.16818068e-01; -1.14565650e-01; -9.19307570e+00; ...
      -1.37973415e+01; -4.58323733e+01;  1.20277440e+03];
sc = [1e-2; 1e-1; 5; 10; 4; 1000];
q0 = s0 ./ sc;
lb = q0 - 0.5;
ub = q0 + 0.5;
ga_a = ga_p;
ga_a.Sigma0 = 0.05;
ga_a.Sigma1 = 1e-5;
ga_a.NSteps = 400;
Q0 = min(max(repmat(q0, 1, ga_a.NPop) + 0.1*randn(6, ga_a.NPop), lb), ub);
Q0(:, 1) = q0;

fprintf('\n=== Этап A: ГА по lambda(0) ===\n');
tic;
[bestQ, bestFit, bestGen] = ga_optimize(Q0, ...
    @(Q) ga_fitness_batch(Q, ga_a, p, sc, x0), lb, ub, ga_a);
fprintf('Лучшая пригодность %.6e (поколение %d), %.1f с\n', bestFit, bestGen, toc);
fprintf('\nДожим результата этапа A Ньютоном:\n');
[~, ~, iter_a, F_a] = shooting_newton(x0, bestQ .* sc, p, tol, 30, N);
fprintf(fid, 'stageA_ga_fit=%.6e\n', bestFit);
fprintf(fid, 'stageA_newton_iter=%d\n', iter_a);
fprintf(fid, 'stageA_newton_normF=%.3e\n', norm(F_a));

%% Этап B: ГА по программе управления
ng = 11;                        % значений u(t) в узлах через 50 с
ga_b = ga_p;
ga_b.Sigma0 = 0.2;
ga_b.Sigma1 = 1e-3;
tk_ga = linspace(0, p.tf, ng);
M = 25;
solved = false;
% Если дожим уходит в нефизичный локальный минимум — повтор с другим зерном.
for seed = 1:5
    if is_octave
        rand('state', seed); randn('state', seed);
    else
        rng(seed);
    end
    fprintf('\n=== Этап B: ГА по u(t), зерно %d ===\n', seed);
    Q0 = 2*rand(ng, ga_b.NPop) - 1;
    tic;
    [q, fitb, genb] = ga_optimize(Q0, @(Q) ga_control_fitness(Q, p, x0, 100), -1, 1, ga_b);
    fprintf('Лучшая пригодность %.6e (поколение %d), %.1f с\n', fitb, genb, toc);

    c0 = p.Umax * interp1(tk_ga, q, linspace(0, p.tf, 101)).';
    fprintf('Дожим: прямой метод\n');
    sol = direct_solve(x0, c0, p);
    if sol.minh < 0 || any(abs(sol.psi) > [0.05; 0.005; 0.005])
        fprintf('Зерно %d: дожим не дал допустимой траектории.\n', seed);
        continue;
    end
    Z = interp1(sol.t, [sol.X; sol.L].', (0:M-1)*p.tf/M).';
    [Z, ok, it, nr] = multiple_shooting(Z, p, (N-1)/M, 30, 1e-7);
    fprintf('Многоточечная пристрелка: сошлась=%d, итераций=%d, |r|=%.3e\n', ok, it, nr);
    if ok
        solved = true;
        break;
    end
end
if ~solved
    error('ГА + дожим не дали решения ни для одного зерна.');
end

u_ga = p.Umax * interp1(tk_ga, q, t);
fprintf('\n=== Одиночная пристрелка от результата ГА ===\n');
tic;
[Y, s, iter, F] = shooting_newton(x0, Z(7:12,1), p, tol, 15, N);
print_results(t, Y, s, norm(F), iter, toc, p, 'ИТОГ ПОСЛЕ ДОЖИМА (ГА + пристрелка)');

fprintf(fid, 'stageB_seed=%d\n', seed);
fprintf(fid, 'stageB_ga_fit=%.6e\n', fitb);
fprintf(fid, 'stageB_ga_genes_u_deg=%s\n', sprintf('%.2f ', rad2deg(p.Umax)*q));
fprintf(fid, 'stageB_direct_J=%.4f\n', sol.J);
write_metrics(fid, 'stageB', t, Y, p);
fprintf(fid, 'normF=%.12e\n', norm(F));
fclose(fid);

plot_results(t, Y, p, 'Результаты генетического алгоритма', RESULTS);
fig = figure('Color', 'w', 'visible', 'off');
plot(t, rad2deg(u_ga), '--', 'LineWidth', 2);
hold on;
plot(t, rad2deg(max(min(-Y(12,:)/(2*p.T), p.Umax), -p.Umax)), 'LineWidth', 2);
plot(t(1), rad2deg(u_ga(1)), 'go', 'MarkerFaceColor', 'g', 'MarkerSize', 8);
plot(t(end), rad2deg(u_ga(end)), 'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 8);
grid on;
xlabel('t, с');
ylabel('u, град');
title('Управление: лучший результат ГА и после дожима');
legend('ГА (11 узлов)', 'после дожима', 'Location', 'northeast');
print(fig, fullfile(RESULTS, 'ГА_до_и_после_дожима.png'), '-dpng', '-r150');
if ~is_octave
    set(fig, 'Visible', 'on');
    savefig(fig, fullfile(RESULTS, 'ГА_до_и_после_дожима.fig'));
end
close(fig);
fprintf('Графики и метрики: %s\n', RESULTS);
