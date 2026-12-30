% Генетический алгоритм + дожим Ньютоном (вариант 15).
clear; clc; close all;

ROOT = fileparts(mfilename('fullpath'));
addpath(ROOT);
REPO_ROOT = fileparts(ROOT);
RESULTS = fullfile(REPO_ROOT, 'results', 'ga');
if ~exist(RESULTS, 'dir')
    mkdir(RESULTS);
end

% Переменная окружения GA_FAST=1 — укороченный ГА (проверка в Octave/CI).
ga_fast = ~isempty(getenv('GA_FAST'));

p = default_model_params();
p.use_sat = true;

x0 = [0; p.Rm + 18000; -1650; 0; 1200; 0];

% Umax: вычисляется так же, как в пристрелке (если уже есть файл), иначе пересчёт.
shoot_metrics = fullfile(REPO_ROOT, 'results', 'shooting', 'metrics_shooting.txt');
if exist(shoot_metrics, 'file')
    txt = fileread(shoot_metrics);
    tok = regexp(txt, 'Umax_deg=([0-9.]+)', 'tokens', 'once');
    p.Umax = deg2rad(str2double(tok{1}));
    fprintf('Umax взят из пристрелки: %.4f град\n', str2double(tok{1}));
else
    warning('GA_ITOGI:Umax', ...
        'Сначала запустите PRISTRELKA_ITOGI.m — оцениваем Umax одним проходом.');
    p_tmp = p;
    p_tmp.use_sat = false;
    p_tmp.Umax = inf;
    s_tmp = [-1.98477657e-01; -2.86989192e-02; -3.76045922e+00; ...
             8.46566595e+00; -7.11330263e+01; -6.78490369e+02];
    t = linspace(0, p.tf, 1001);
    Y_tmp = RK4(t, [x0; s_tmp], p_tmp);
    p.Umax = 0.75 * max(abs(-Y_tmp(12,:) / (2*p.T)));
    fprintf('Umax ≈ %.4f град (грубая оценка без дожима пристрелки)\n', rad2deg(p.Umax));
end

% Стартовая хромосома (табл. 6 отчёта, лучший предварительный прогон)
s0 = [-1.16818068e-01; -1.14565650e-01; -9.19307570e+00; ...
      -1.37973415e+01; -4.58323733e+01;  1.20277440e+03];

ga_p.NPop = 2000;
ga_p.NGen = 200;
if ga_fast
    ga_p.NPop = 400;
    ga_p.NGen = 40;
    fprintf('Режим GA_FAST: NPop=%d, NGen=%d\n', ga_p.NPop, ga_p.NGen);
end
ga_p.NElite = 30;
ga_p.TournK = 3;
ga_p.Pc = 0.8;
ga_p.Pm = 0.10;
ga_p.Sigma0 = 0.05;
ga_p.Sigma1 = 1e-5;
ga_p.Alpha = 0.5;
ga_p.NSteps = 400;

sc = [1e-2; 1e-1; 5; 10; 4; 1000];
q0 = s0 ./ sc;
radius = 0.5 * ones(6, 1);
lb = q0 - radius;
ub = q0 + radius;

fprintf('Запуск генетического алгоритма:\n');
tic;
[bestQ, bestFit, bestGen] = ga_optimize(q0, lb, ub, ga_p, p, sc, x0);
t_ga = toc;
s_ga = bestQ .* sc;

t = linspace(0, p.tf, 1001);
Y_ga = RK4(t, [x0; s_ga], p);
print_results(t, Y_ga, s_ga, bestFit, bestGen, t_ga, p, 'Результаты ЧИСТОГО ГА');

fprintf('\nДожим решения ГА методом Ньютона:\n');
tic;
[Y_ref, s_ref, iter_ref, F_ref] = shooting_newton(x0, s_ga, p, 1e-6, 60, 1001);
t_newt = toc;
print_results(t, Y_ref, s_ref, norm(F_ref), iter_ref, t_newt, p, ...
    'ИТОГ ПОСЛЕ ДОЖИМА (ГА + Ньютон)');

fid = fopen(fullfile(RESULTS, 'metrics_ga.txt'), 'w');
if fid > 0
    fprintf(fid, 'ga_fit=%.12e\n', bestFit);
    fprintf(fid, 'normF_newton=%.12e\n', norm(F_ref));
    fclose(fid);
end

plot_results(t, Y_ref, p, 'Результаты генетического алгоритма', RESULTS);
fprintf('Графики: %s\n', RESULTS);