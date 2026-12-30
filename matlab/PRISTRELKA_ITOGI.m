% Пристрелка + Ньютон для варианта 15 (Луна-25, модель 2).
% Шаг 1: без насыщения u → Umax = ku*max|u|; шаг 2: с |u|<=Umax.
clear; clc; close all;

ROOT = fileparts(mfilename('fullpath'));
addpath(ROOT);
REPO_ROOT = fileparts(ROOT);
RESULTS = fullfile(REPO_ROOT, 'results', 'shooting');
if ~exist(RESULTS, 'dir')
    mkdir(RESULTS);
end

p = default_model_params();

x0 = [0; p.Rm + 18000; -1650; 0; 1200; 0];

s0 = [-1.98477657e-01; -2.86989192e-02; -3.76045922e+00; ...
      8.46566595e+00; -7.11330263e+01;  -6.78490369e+02];

N = 1001;
t = linspace(0, p.tf, N);
tol = 1e-6;
max_iter = 10;  % с s0 из табл. 5 полный терминал не достигается (см. отчёт)

%% Шаг 1a: оценка Umax по одному прогону РК4 при начальном s0 (как в методичке)
p.use_sat = false;
p.Umax = inf;
Y_est = RK4(t, [x0; s0], p);
u0_rad = -Y_est(12, :) / (2 * p.T);
Umax_rad = 0.75 * max(abs(u0_rad));
fprintf('Оценка без ограничений (при s0 из табл. 5):\n');
fprintf('max|u0| = %.4f град | Umax (ku=0.75) = %.4f град (%.6f рад)\n\n', ...
    rad2deg(max(abs(u0_rad))), rad2deg(Umax_rad), Umax_rad);

%% Шаг 1b: пристрелка без насыщения (диагностика сходимости Ньютона)
fprintf('Пристрелка без ограничений (Ньютон)\n');
tic;
[Y0, s_unlim, iter0, F0] = shooting_newton(x0, s0, p, tol, max_iter, N);
t_calc0 = toc;
print_results(t, Y0, s_unlim, norm(F0), iter0, t_calc0, p, 'Шаг 1 (без ограничений)');

%% Шаг 2: с насыщением
p.use_sat = true;
p.Umax = Umax_rad;
fprintf('Пристрелка С ограничением |u| <= Umax\n');
tic;
[Y, s, iter, F] = shooting_newton(x0, s_unlim, p, tol, max_iter, N);
t_calc = toc;
print_results(t, Y, s, norm(F), iter, t_calc, p, 'Шаг 2 (с ограничением)');

fid = fopen(fullfile(RESULTS, 'metrics_shooting.txt'), 'w');
if fid > 0
    fprintf(fid, 'Umax_deg=%.6f\n', rad2deg(Umax_rad));
    fprintf(fid, 'normF=%.12e\n', norm(F));
    fclose(fid);
end

plot_results(t, Y, p, 'Метод пристрелки', RESULTS);
fprintf('Графики: %s\n', RESULTS);