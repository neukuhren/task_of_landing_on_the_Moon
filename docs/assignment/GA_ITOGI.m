clear; clc; close all;

%% Параметры модели (Таблица 1)
p.P  = 4414.5450;
p.mu = 4.9028e12;
p.K  = 8e-5;
p.T  = 95;
p.Rm = 1737400;
p.tf = 500;                              % Фиксированное конечное время, с
p.resScale = [25; 2; 2; 0.5; 50; 5e4];  % 6 нормировочных весов     -------- ОПРЕДЕЛЯБТСЯ ПОДБОРОМ

% Ограничение на управление |u| <= Umax (ku = 0.75)

p.use_sat = true;
p.Umax = deg2rad(635.7925);

% p.use_sat = false;
% p.Umax = inf;  

% Начальное состояние (Таблица 2)
x0 = [0; p.Rm + 18000; -1650; 0; 1200; 0];

% Стартовая точка для ГА (найденная ранее из подборов прогонов)
s0 = [-1.16730591e-01; -1.14558116e-01; -9.20198953e+00; ...
      -1.38020641e+01; -4.57039434e+01;  1.20419548e+03];

%% Параметры генетического алгоритма
ga_p.NPop   = 2000;
ga_p.NGen   = 200;
ga_p.NElite = 30;
ga_p.TournK = 3;
ga_p.Pc     = 0.8;
ga_p.Pm     = 0.10;
ga_p.Sigma0 = 0.05;
ga_p.Sigma1 = 1e-5;
ga_p.Alpha  = 0.5;
ga_p.NSteps = 400;

sc = [1e-2; 1e-1; 5; 10; 4; 1000];
q0 = s0 ./ sc;
radius = 0.5 * ones(6, 1);
lb = q0 - radius;
ub = q0 + radius;


%% Генетический алгоритм
fprintf('Запуск генетического алгоритма: \n');
tic;
[bestQ, bestFit, bestGen] = ga(q0, lb, ub, ga_p, p, sc, x0);
t_ga = toc;
s_ga = bestQ .* sc;

t = linspace(0, p.tf, 1001);
Y_ga = RK4(t, [x0; s_ga], p);
print_results(t, Y_ga, s_ga, bestFit, bestGen, t_ga, p, 'Результаты ЧИСТОГО ГА');


%% Дожим лучшего решения ГА методом Ньютона
fprintf('\nДожим решения ГА методом Ньютона: \n');
tic;
[Y_ref, s_ref, iter_ref, F_ref] = shooting(x0, s_ga, p, 1e-6, 40, 1001);
t_newt = toc;

print_results(t, Y_ref, s_ref, norm(F_ref), iter_ref, t_newt, p, 'ИТОГ ПОСЛЕ ДОЖИМА (ГА + Ньютон)');


%% Построение графиков по итоговому решению (LineWidth = 2.0)
plot_results(t, Y_ref, p, 'Результаты генетического алгоритма');






function [bestQ, bestFit, bestGen] = ga(q0, lb, ub, ga_p, p, sc, x0) % генетический алгоритм
    n = 6; N = ga_p.NPop;
    Q = min(max(repmat(q0, 1, N) + 0.1*randn(n, N), lb), ub);
    Q(:, 1) = q0;
    fit = otsenka(Q, ga_p, p, sc, x0);
    [bestFit, idx] = min(fit); bestQ = Q(:, idx); bestGen = 0;

    for gen = 1:ga_p.NGen
        [~, order] = sort(fit);
        newQ = Q(:, order(1:ga_p.NElite));

        parents = zeros(n, N - ga_p.NElite);
        for i = 1:size(parents, 2)
            cand = randi(N, 1, ga_p.TournK);
            [~, mi] = min(fit(cand));
            parents(:, i) = Q(:, cand(mi));
        end

        children = parents;
        for k = 1:2:size(children, 2)-1
            if rand < ga_p.Pc
                a = (1 + 2*ga_p.Alpha)*rand(n, 1) - ga_p.Alpha;
                children(:, k)   = a.*parents(:, k) + (1 - a).*parents(:, k+1);
                children(:, k+1) = a.*parents(:, k+1) + (1 - a).*parents(:, k);
            end
        end

        sigma = ga_p.Sigma0 + (ga_p.Sigma1 - ga_p.Sigma0)*(gen / ga_p.NGen);
        mut = rand(size(children)) < ga_p.Pm;
        children = min(max(children + mut.*(sigma*randn(size(children))), lb), ub);

        Q = [newQ, children];
        fit = otsenka(Q, ga_p, p, sc, x0);
        [curBest, idx] = min(fit);
        if curBest < bestFit
            bestFit = curBest; bestQ = Q(:, idx); bestGen = gen;
        end
        if mod(gen, 20) == 0 || gen == 1
            fprintf('Поколение %3d / %3d | fit = %.6e\n', gen, ga_p.NGen, bestFit);
        end
    end
end



function fit = otsenka(Q, ga_p, p, sc, x0) % оценка пригодности популяции по РК4
    N = size(Q, 2);
    Y = [repmat(x0, 1, N); Q .* sc];
    h = p.tf / ga_p.NSteps;
    minH = sqrt(Y(1,:).^2 + Y(2,:).^2) - p.Rm;

    for k = 1:ga_p.NSteps
        K1 = f_ode(Y, p);
        K2 = f_ode(Y + h/2*K1, p);
        K3 = f_ode(Y + h/2*K2, p);
        K4 = f_ode(Y + h*K3, p);
        Y = Y + h/6*(K1 + 2*K2 + 2*K3 + K4);
        minH = min(minH, sqrt(Y(1,:).^2 + Y(2,:).^2) - p.Rm);
    end

    x1 = Y(1,:); x2 = Y(2,:); x3 = Y(3,:); x4 = Y(4,:);
    R = sqrt(x1.^2 + x2.^2);
    H = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4)./R;
    Vn = (x1.*x4 - x2.*x3)./R;

    l1 = Y(7,:); l3 = Y(9,:); l4 = Y(10,:); l5 = Y(11,:); l6 = Y(12,:);
    phi1 = x2 ./ R.^2;
    trans = l1 + l3.*x4.*phi1 - l4.*x3.*phi1;

    F = [(H - 50)/p.resScale(1);
         (Vn - 2)/p.resScale(2);
         (Vr + 5)/p.resScale(3);
         l5/p.resScale(4);
         l6/p.resScale(5);
         trans/p.resScale(6)];

    fit = sum(F.^2, 1);
    bad = minH < 0 | ~isfinite(fit);
    fit(bad) = 1e12 + max(0, -minH(bad)).^2;
end



function [Y, s, iter, F] = shooting(x0, s0, p, tol, max_iter, N) % пристрелка
    sc = [1e-2; 1e-1; 5; 10; 4; 1000];
    q = s0 ./ sc;
    dq = 1e-7;   % мелкий шаг для устойчивости на полке насыщения

    [F, Y] = nevyazki(q, sc, x0, p, N);
    for iter = 0:max_iter
        fprintf('Итерация %2d | ||F|| = %.3e\n', iter, norm(F));
        if norm(F) < tol || iter == max_iter
            break;
        end
        J = zeros(6, 6);
        for j = 1:6
            e = zeros(6, 1); e(j) = dq;
            Fp = nevyazki(q + e, sc, x0, p, N);
            J(:, j) = (Fp - F) / dq;
        end
        d = -J \ F;
        a = 1; accepted = false;
        while a > 1e-4
            qn = q + a*d;
            [Fn, Yn] = nevyazki(qn, sc, x0, p, N);
            if isfinite(norm(Fn)) && norm(Fn) < norm(F)
                accepted = true; break;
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



function [F, Y] = nevyazki(q, sc, x0, p, N) % вычисление невязок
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
    x1 = Y(1,:); x2 = Y(2,:); x3 = Y(3,:); x4 = Y(4,:); x5 = Y(5,:); x6 = Y(6,:);
    l1 = Y(7,:); l2 = Y(8,:); l3 = Y(9,:); l4 = Y(10,:); l5 = Y(11,:); l6 = Y(12,:);

    R = sqrt(x1.^2 + x2.^2);
    phi = atan2(x1, x2);
    psi = x6 + phi;
    H = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4)./R;
    Vn = (x1.*x4 - x2.*x3)./R;

    S = l3.*sin(psi) + l4.*cos(psi);
    D = 1/200^2 - 1/1650^2;
    G = l3.*x1 + l4.*x2;

    u = -l6 / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u = max(min(u, p.Umax), -p.Umax);
    end

    dx1 = x3;
    dx2 = x4;
    dx3 = -p.mu*x1./R.^3 - p.P./x5.*cos(psi);
    dx4 = -p.mu*x2./R.^3 + p.P./x5.*sin(psi);
    dx5 = -p.K*p.P*ones(size(x5));
    dx6 = (u - x6) / p.T;

    dl1 =  2*H.*x1./(18000^2*R) - 2*Vr.*Vn*D.*x2./R.^2 + p.mu*l3./R.^3 - 3*p.mu*x1.*G./R.^5 - p.P*x2.*S./(x5.*R.^2);
    dl2 =  2*H.*x2./(18000^2*R) + 2*Vr.*Vn*D.*x1./R.^2 + p.mu*l4./R.^3 - 3*p.mu*x2.*G./R.^5 + p.P*x1.*S./(x5.*R.^2);
    dl3 =  2*Vr.*x1./(200^2*R)  - 2*Vn.*x2./(1650^2*R) - l1;
    dl4 =  2*Vr.*x2./(200^2*R)  + 2*Vn.*x1./(1650^2*R) - l2;
    dl5 = -p.P*(l3.*cos(psi) - l4.*sin(psi))./x5.^2;
    dl6 = -p.P*S./x5 + l6/p.T;

    dY = [dx1; dx2; dx3; dx4; dx5; dx6; dl1; dl2; dl3; dl4; dl5; dl6];
end



function Y = RK4(t, Y0, p)
    N = numel(t); Y = zeros(numel(Y0), N); Y(:, 1) = Y0;
    for k = 1:N-1
        h = t(k+1) - t(k);
        K1 = f_ode(Y(:, k), p);
        K2 = f_ode(Y(:, k) + h/2*K1, p);
        K3 = f_ode(Y(:, k) + h/2*K2, p);
        K4 = f_ode(Y(:, k) + h*K3, p);
        Y(:, k+1) = Y(:, k) + h/6*(K1 + 2*K2 + 2*K3 + K4);
    end
end



function print_results(t, Y, s, metric, count, tcalc, p, titleStr)
    x1 = Y(1,:); x2 = Y(2,:); x3 = Y(3,:); x4 = Y(4,:);
    R = sqrt(x1.^2 + x2.^2); H = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4)./R; Vn = (x1.*x4 - x2.*x3)./R;
    u_rad = -Y(12,:) / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u_rad = max(min(u_rad, p.Umax), -p.Umax);
    end
    J = trapz(t, (H/18000).^2 + (Vn/200).^2 + (Vr/1650).^2 + u_rad.^2);

    fprintf('\n--- %s (tf = %d с) ---\n', titleStr, p.tf);
    fprintf('Поколение/Итерация: %d | Невязка/Пригодность: %.6e | Время: %.2f с\n', count, metric, tcalc);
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
    m = Y(5,:); th = rad2deg(Y(6,:));
    R = sqrt(x1.^2 + x2.^2); H = R - p.Rm;
    Vr = (x1.*x3 + x2.*x4)./R; Vn = (x1.*x4 - x2.*x3)./R;
    u_rad = -Y(12,:) / (2*p.T);
    if p.use_sat && isfinite(p.Umax)
        u_rad = max(min(u_rad, p.Umax), -p.Umax);
    end
    u = rad2deg(u_rad);
    lam = Y(7:12,:);

    % 1. Вектор состояния
    figure('Name', [prefix ': Состояние'], 'Color', 'w', 'Position', [50 50 1200 850]);
    tiledlayout(3, 2, 'TileSpacing', 'compact');
    nexttile; plot(t, x1, 'LineWidth', 2); hold on; plot(t(1), x1(1), 'go', 'MarkerFaceColor', 'g'); grid on; xlabel('t, с'); ylabel('x, м'); title('Координата x');
    nexttile; plot(t, H, 'LineWidth', 2); hold on; plot(t(1), H(1), 'go', 'MarkerFaceColor', 'g'); plot(t(end), 50, 'ro', 'MarkerFaceColor', 'r'); grid on; xlabel('t, с'); ylabel('h, м'); title('Высота h');
    nexttile; plot(t, Vr, 'LineWidth', 2); hold on; plot(t(1), Vr(1), 'go', 'MarkerFaceColor', 'g'); plot(t(end), -5, 'ro', 'MarkerFaceColor', 'r'); grid on; xlabel('t, с'); ylabel('V_r, м/с'); title('Радиальная скорость V_r');
    nexttile; plot(t, Vn, 'LineWidth', 2); hold on; plot(t(1), Vn(1), 'go', 'MarkerFaceColor', 'g'); plot(t(end), 2, 'ro', 'MarkerFaceColor', 'r'); grid on; xlabel('t, с'); ylabel('V_n, м/с'); title('Нормальная скорость V_n');
    nexttile; plot(t, m, 'LineWidth', 2); hold on; plot(t(1), m(1), 'go', 'MarkerFaceColor', 'g'); grid on; xlabel('t, с'); ylabel('m, кг'); title('Масса m');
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
        yline(rad2deg(p.Umax), 'r--', 'LineWidth', 1.5);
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