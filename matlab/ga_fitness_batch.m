function fit = ga_fitness_batch(Q, ga_p, p, sc, x0)
% Фитнес популяции (столбцы Q — нормированные lambda(0)).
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
    Vr = (x1.*x3 + x2.*x4) ./ R;
    Vn = (x1.*x4 - x2.*x3) ./ R;

    l5 = Y(11,:);
    l6 = Y(12,:);
    l1 = Y(7,:);
    l2 = Y(8,:);
    l3 = Y(9,:);
    l4 = Y(10,:);
    trans = (l1.*x2 - l2.*x1 + l3.*x4 - l4.*x3) ./ R;

    F = [(H - p.h_term) / p.resScale(1);
         (Vn - p.Vn_term) / p.resScale(2);
         (Vr - p.Vr_term) / p.resScale(3);
         l5 / p.resScale(4);
         l6 / p.resScale(5);
         trans / p.resScale(6)];

    fit = sum(F.^2, 1);
    bad = minH < 0 | ~isfinite(fit);
    fit(bad) = 1e12 + max(0, -minH(bad)).^2;
end