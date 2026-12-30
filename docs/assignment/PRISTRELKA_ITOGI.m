clear; clc; close all;

%% Параметры модели (Таблица 1)
p.P  = 4414.5450;
p.mu = 4.9028e12;
p.K  = 8e-5;
p.T  = 95;
p.Rm = 1737400;
p.tf = 500;                              % Фиксированное конечное время, с
p.resScale = [25; 2; 2; 0.5; 50; 5e4];  % 6 нормировочных весов     -------- ОПРЕДЕЛЯБТСЯ ПОДБОРОМ


% Начальное состояние (Таблица 2)
x0 = [0; p.Rm + 18000; -1650; 0; 1200; 0];

% Начальное приближение lambda(0)


 s0 = [-1.98477657e-01; -2.86989192e-02; -3.76045922e+00; ...
       8.46566595e+00; -7.11330263e+01;  -6.78490369e+02];

N = 1001;
t = linspace(0, p.tf, N);
tol = 1e-6;
max_iter = 40;

%% ШАГ 1: Пристрелка без ограничений на управление (для определения Umax)
p.use_sat = false;
p.Umax    = inf;

fprintf('Пристрелка без ограничений\n');
tic;
[Y0, s_unlim, iter0, F0] = shooting(x0, s0, p, tol, max_iter, N);
t_calc0 = toc;
print_results(t, Y0, s_unlim, norm(F0), iter0, t_calc0, p, 'Шаг 1 (без ограничений)');

u0_rad   = -Y0(12, :) / (2 * p.T);
Umax_rad = 0.75 * max(abs(u0_rad));
fprintf('max|u0| = %.4f град | Umax (ku=0.75) = %.4f град (%.6f рад)\n\n', ...
    rad2deg(max(abs(u0_rad))), rad2deg(Umax_rad), Umax_rad);


%% ШАГ 2: Пристрелка С ограничением |u| <= Umax
p.use_sat = true;
p.Umax    = Umax_rad;
fprintf('Пристрелка С ограничением |u| <= Umax\n');
tic;
[Y, s, iter, F] = shooting(x0, s_unlim, p, tol, max_iter, N);
t_calc = toc;
print_results(t, Y, s, norm(F), iter, t_calc, p, 'Шаг 2 (с ограничением)');


%% Графики итогового решения
plot_results(t, Y, p, 'Метод пристрелки');







function [Y, s, iter, F] = shooting(x0, s0, p, tol, max_iter, N) % пристрелка
    sc = [1e-2; 1e-1; 5; 10; 4; 1000];
    q  = s0 ./ sc;
    dq = 1e-7;   % мелкий шаг для устойчивости на границе насыщения

    [F, Y] = otsenka(q, sc, x0, p, N);
    for iter = 0:max_iter
        fprintf('Итерация %2d | ||F|| = %.3e\n', iter, norm(F));
        if norm(F) < tol || iter == max_iter
            break;
        end

        % Матрица Якоби 6x6
        J = zeros(6, 6);
        for j = 1:6
            e = zeros(6, 1); e(j) = dq;
            Fp = otsenka(q + e, sc, x0, p, N);
            J(:, j) = (Fp - F) / dq;
        end

        % Направление Ньютона и демпфирование шага (backtracking)
        d = -J \ F;
        a = 1; accepted = false;
        while a > 1e-4
            qn = q + a * d;
            [Fn, Yn] = otsenka(qn, sc, x0, p, N);
            if all(isfinite(Fn)) && norm(Fn) < norm(F)
                accepted = true;
                break;
            end
            a = a / 2;
        end

        if ~accepted
            warning('Не удалось уменьшить невязку на шаге Ньютона.');
            break;
        end
        q = qn; F = Fn; Y = Yn;
    end
    s = q .* sc;
end




function [F, Y] = otsenka(q, sc, x0, p, N) % оценка пригодности популяции по РК4
    t = linspace(0, p.tf, N);
    Y = RK4(t, [x0; q.*sc], p);
    z = Y(:, end);

    x1 = z(1); x2 = z(2); x3 = z(3); x4 = z(4);
    R = sqrt(x1^2 + x2^2);
    H = R - p.Rm;
    Vr = (x1*x3 + x2*x4) / R;
    Vn = (x1*x4 - x2*x3) / R;

    l1 = z(7); l3 = z(9); l4 = z(10); l5 = z(11); l6 = z(12);
    phi1 = x2 / R^2;
    trans = l1 + l3*x4*phi1 - l4*x3*phi1;

    F = [(H - 50)/p.resScale(1);
         (Vn - 2)/p.resScale(2);
         (Vr + 5)/p.resScale(3);
         l5/p.resScale(4);
         l6/p.resScale(5);
         trans/p.resScale(6)];

%[25; 2; 2; 0.5; 500; 5e4]


end



function dY = f_ode(Y, p) % правые части ДУ
    x1 = Y(1); x2 = Y(2); x3 = Y(3); x4 = Y(4); x5 = Y(5); x6 = Y(6);
    l1 = Y(7); l2 = Y(8); l3 = Y(9); l4 = Y(10); l5 = Y(11); l6 = Y(12);

    R   = sqrt(x1^2 + x2^2);
    phi = atan2(x1, x2);
    psi = x6 + phi;
    H   = R - p.Rm;
    Vr  = (x1*x3 + x2*x4) / R;
    Vn  = (x1*x4 - x2*x3) / R;

    S = l3*sin(psi) + l4*cos(psi);
    D = 1/200^2 - 1/1650^2;
    G = l3*x1 + l4*x2;

    u = -l6 / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u = max(min(u, p.Umax), -p.Umax);
    end

    dx1 = x3;
    dx2 = x4;
    dx3 = -p.mu*x1/R^3 - p.P/x5*cos(psi);
    dx4 = -p.mu*x2/R^3 + p.P/x5*sin(psi);
    dx5 = -p.K*p.P;
    dx6 = (u - x6) / p.T;

    dl1 =  2*H*x1/(18000^2*R) - 2*Vr*Vn*D*x2/R^2 + p.mu*l3/R^3 - 3*p.mu*x1*G/R^5 - p.P*x2*S/(x5*R^2);
    dl2 =  2*H*x2/(18000^2*R) + 2*Vr*Vn*D*x1/R^2 + p.mu*l4/R^3 - 3*p.mu*x2*G/R^5 + p.P*x1*S/(x5*R^2);
    dl3 =  2*Vr*x1/(200^2*R)  - 2*Vn*x2/(1650^2*R) - l1;
    dl4 =  2*Vr*x2/(200^2*R)  + 2*Vn*x1/(1650^2*R) - l2;
    dl5 = -p.P*(l3*cos(psi) - l4*sin(psi)) / x5^2;
    dl6 = -p.P*S/x5 + l6/p.T;

    dY = [dx1; dx2; dx3; dx4; dx5; dx6; dl1; dl2; dl3; dl4; dl5; dl6];
end



function Y = RK4(t, Y0, p)
    N = numel(t);
    Y = zeros(numel(Y0), N);
    Y(:, 1) = Y0;
    for k = 1:N-1
        h  = t(k+1) - t(k);
        K1 = f_ode(Y(:, k), p);
        K2 = f_ode(Y(:, k) + 0.5*h*K1, p);
        K3 = f_ode(Y(:, k) + 0.5*h*K2, p);
        K4 = f_ode(Y(:, k) + h*K3, p);
        Y(:, k+1) = Y(:, k) + (h/6)*(K1 + 2*K2 + 2*K3 + K4);
    end
end




function print_results(t, Y, s, metric, count, tcalc, p, titleStr)
    x1 = Y(1,:); x2 = Y(2,:); x3 = Y(3,:); x4 = Y(4,:);
    R  = sqrt(x1.^2 + x2.^2);
    H  = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4) ./ R;
    Vn = (x1.*x4 - x2.*x3) ./ R;
    u_rad = -Y(12,:) / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u_rad = max(min(u_rad, p.Umax), -p.Umax);
    end
    J = trapz(t, (H/18000).^2 + (Vn/200).^2 + (Vr/1650).^2 + u_rad.^2);

    fprintf('\n--- %s (tf = %d с) ---\n', titleStr, p.tf);
    fprintf('Итерация: %d | Невязка: %.6e | Время: %.2f с\n', count, metric, tcalc);
    for i = 1:6
        fprintf('lambda%d(0) = %.8e\n', i, s(i));
    end
    fprintf('h(tf)       = %.6f м (цель 50)\n', H(end));
    fprintf('Vn(tf)      = %.6f м/с (цель 2)\n', Vn(end));
    fprintf('Vr(tf)      = %.6f м/с (цель -5)\n', Vr(end));
    fprintf('m(tf)       = %.3f кг\n', Y(5,end));
    fprintf('lambda5(tf) = %.3e (цель 0)\n', Y(11,end));
    fprintf('lambda6(tf) = %.3e (цель 0)\n', Y(12,end));
    fprintf('max|u|      = %.4f град | Критерий J = %.6f\n', rad2deg(max(abs(u_rad))), J);
end




function plot_results(t, Y, p, prefix)
    x1 = Y(1,:); x2 = Y(2,:); x3 = Y(3,:); x4 = Y(4,:);
    m  = Y(5,:); th = rad2deg(Y(6,:));
    R  = sqrt(x1.^2 + x2.^2);
    H  = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4) ./ R;
    Vn = (x1.*x4 - x2.*x3) ./ R;
    u_rad = -Y(12,:) / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u_rad = max(min(u_rad, p.Umax), -p.Umax);
    end
    u   = rad2deg(u_rad);
    lam = Y(7:12,:);

    % 1. Вектор состояния
    figure('Name', [prefix ': Состояние'], 'Color', 'w', 'Position', [50 50 1200 850]);
    tiledlayout(3, 2, 'TileSpacing', 'compact');
    nexttile; plot(t, x1, 'LineWidth', 2); hold on; plot(t(1), x1(1), 'go', 'MarkerFaceColor', 'g'); grid on; xlabel('t, с'); ylabel('x, м'); title('Координата x');
    nexttile; plot(t, H,  'LineWidth', 2); hold on; plot(t(1), H(1),  'go', 'MarkerFaceColor', 'g'); plot(t(end), 50, 'ro', 'MarkerFaceColor', 'r'); grid on; xlabel('t, с'); ylabel('h, м'); title('Высота h');
    nexttile; plot(t, Vr, 'LineWidth', 2); hold on; plot(t(1), Vr(1), 'go', 'MarkerFaceColor', 'g'); plot(t(end), -5, 'ro', 'MarkerFaceColor', 'r'); grid on; xlabel('t, с'); ylabel('V_r, м/с'); title('Радиальная скорость V_r');
    nexttile; plot(t, Vn, 'LineWidth', 2); hold on; plot(t(1), Vn(1), 'go', 'MarkerFaceColor', 'g'); plot(t(end),  2, 'ro', 'MarkerFaceColor', 'r'); grid on; xlabel('t, с'); ylabel('V_n, м/с'); title('Нормальная скорость V_n');
    nexttile; plot(t, m,  'LineWidth', 2); hold on; plot(t(1), m(1),  'go', 'MarkerFaceColor', 'g'); grid on; xlabel('t, с'); ylabel('m, кг'); title('Масса m');
    nexttile; plot(t, th, 'LineWidth', 2); hold on; plot(t(1), th(1), 'go', 'MarkerFaceColor', 'g'); grid on; xlabel('t, с'); ylabel('\theta, град'); title('Угол тангажа \theta');

    % 2. Траектория
    figure('Name', [prefix ': Траектория'], 'Color', 'w');
    plot(x1, x2, 'LineWidth', 2); hold on;
    plot(x1(1), x2(1), 'go', 'MarkerFaceColor', 'g', 'MarkerSize', 8);
    plot(x1(end), x2(end), 'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 8);
    grid on; axis equal; xlabel('x, м'); ylabel('y, м'); title('Траектория полёта КА');
    legend('Траектория', 'Начальная точка', 'Конечная точка', 'Location', 'best');

    % 3. Управление
    figure('Name', [prefix ': Управление'], 'Color', 'w');
    plot(t, u, 'LineWidth', 2); hold on;
    plot(t(1), u(1), 'go', 'MarkerFaceColor', 'g', 'MarkerSize', 8);
    if p.use_sat && isfinite(p.Umax)
        yline( rad2deg(p.Umax), 'r--', 'LineWidth', 1.5);
        yline(-rad2deg(p.Umax), 'r--', 'LineWidth', 1.5);
    end
    grid on; xlabel('t, с'); ylabel('u^*, град'); title('Оптимальное управление');

    % 4. Сопряжённые переменные
    figure('Name', [prefix ': Лямбда'], 'Color', 'w', 'Position', [100 50 1200 850]);
    tiledlayout(3, 2, 'TileSpacing', 'compact');
    for i = 1:6
        nexttile; plot(t, lam(i,:), 'LineWidth', 2); hold on;
        plot(t(1), lam(i,1), 'go', 'MarkerFaceColor', 'g');
        grid on; xlabel('t, с'); ylabel(sprintf('\\lambda_%d', i)); title(sprintf('\\lambda_%d(t)', i));
    end
end