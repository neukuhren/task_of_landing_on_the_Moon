function sol = direct_solve(x0, c0, p)
% Прямой метод: начальное приближение для пристрелки.
% u(t) кусочно-линейно по узлам c (рад), |u| <= p.Umax при p.use_sat.
% Условия h, Vn, Vr в tf — метод множителей (расширенный лагранжиан),
% внутренняя задача J -> min решается Левенбергом–Марквардтом.
% lambda(t) восстанавливается интегрированием сопряжённой системы назад
% из lambda(tf) = sum nu_i * grad(psi_i).
    N = 500;
    h = p.tf / N;
    c = c0(:);
    nc = numel(c);
    B = interp1(linspace(0, p.tf, nc), eye(nc), (0:2*N) * h/2);
    umax = inf;
    if p.use_sat
        umax = p.Umax;
    end

    w = h * ones(N+1, 1);
    w([1 end]) = h/2;
    wu = h/3 * ones(2*N+1, 1);
    wu(2:2:end) = 2*h/3;
    wu([1 end]) = h/6;

    nu = zeros(3, 1);
    rho = [1e-4; 1e-2; 1e-2];
    mu = 1e-1;
    for outer = 1:14
        resfun = @(C) direct_residual(C, B, x0, p, umax, N, nu, rho, sqrt(w), sqrt(wu));
        iters = 30;
        if outer == 1
            iters = 60;
        end
        [c, mu] = levenberg(c, resfun, iters, min(mu, 1));
        [r, psi, X, U] = resfun(c);
        J = sum(r(1:end-3).^2);
        nu = nu + rho .* psi;
        fprintf('  прямой метод, шаг %2d: J = %.2f | dh = %.3g м, dVn = %.3g, dVr = %.3g м/с\n', ...
            outer, J, psi(1), psi(2), psi(3));
        if all(abs(psi) < [0.05; 0.005; 0.005])
            break;
        end
        rho = min(rho*5, [1; 100; 100]);
    end

    X = reshape(X, 6, N+1);
    x1 = X(1,end); x2 = X(2,end); x3 = X(3,end); x4 = X(4,end);
    R = sqrt(x1^2 + x2^2);
    Vn = (x1*x4 - x2*x3) / R;
    Vr = (x1*x3 + x2*x4) / R;
    grad_h  = [x1/R; x2/R; 0; 0; 0; 0];
    grad_Vn = [x4/R - Vn*x1/R^2; -x3/R - Vn*x2/R^2; -x2/R; x1/R; 0; 0];
    grad_Vr = [x3/R - Vr*x1/R^2; x4/R - Vr*x2/R^2; x1/R; x2/R; 0; 0];
    L = zeros(6, N+1);
    lam = [grad_h, grad_Vn, grad_Vr] * nu;
    L(:, N+1) = lam;
    for k = N:-1:1
        xm = (X(:,k) + X(:,k+1)) / 2;
        k1 = costate_rhs(X(:,k+1), lam, p);
        k2 = costate_rhs(xm, lam - h/2*k1, p);
        k3 = costate_rhs(xm, lam - h/2*k2, p);
        k4 = costate_rhs(X(:,k), lam - h*k3, p);
        lam = lam - h/6*(k1 + 2*k2 + 2*k3 + k4);
        L(:, k) = lam;
    end

    sol.t = (0:N) * h;
    sol.X = X;
    sol.L = L;
    sol.U = U(1:2:end).';
    sol.c = c;
    sol.J = J;
    sol.psi = psi;
    sol.minh = min(sqrt(X(1,:).^2 + X(2,:).^2) - p.Rm);
    sol.s = L(:, 1);
end

function dl = costate_rhs(x, lam, p)
    d = f_ode([x; lam], p);
    dl = d(7:12);
end

function [r, psi, X, U] = direct_residual(C, B, x0, p, umax, N, nu, rho, sw, swu)
    U = min(max(B*C, -umax), umax);
    m = size(C, 2);
    h = p.tf / N;
    Y = repmat(x0(:), 1, m);
    X = zeros(6, m, N+1);
    X(:,:,1) = Y;
    for k = 1:N
        u0 = U(2*k-1, :); um = U(2*k, :); u1 = U(2*k+1, :);
        K1 = f_state(Y, u0, p);
        K2 = f_state(Y + h/2*K1, um, p);
        K3 = f_state(Y + h/2*K2, um, p);
        K4 = f_state(Y + h*K3, u1, p);
        Y = Y + h/6*(K1 + 2*K2 + 2*K3 + K4);
        X(:,:,k+1) = Y;
    end
    x1 = reshape(X(1,:,:), m, N+1).';
    x2 = reshape(X(2,:,:), m, N+1).';
    x3 = reshape(X(3,:,:), m, N+1).';
    x4 = reshape(X(4,:,:), m, N+1).';
    R = sqrt(x1.^2 + x2.^2);
    H = R - p.Rm;
    Vn = (x1.*x4 - x2.*x3) ./ R;
    Vr = (x1.*x3 + x2.*x4) ./ R;
    psi = [H(end,:) - p.h_term; Vn(end,:) - p.Vn_term; Vr(end,:) - p.Vr_term];
    r = [sw .* H / p.h_ref;
         sw .* Vn / p.Vn_ref;
         sw .* Vr / p.Vr_ref;
         swu .* U;
         sqrt(rho/2) .* (psi + nu ./ rho)];
end

function [c, mu] = levenberg(c, resfun, iters, mu)
    r = resfun(c);
    n = numel(c);
    alphas = [1 0.5 0.25 0.1];
    for it = 1:iters
        d = 1e-6 * max(1, abs(c));
        Jm = (resfun(repmat(c, 1, n) + diag(d)) - r) ./ d.';
        accepted = false;
        while mu < 1e12
            dc = -[Jm; sqrt(mu)*eye(n)] \ [r; zeros(n, 1)];
            Rn = resfun(c + dc*alphas);
            val = sum(Rn.^2, 1);
            val(~isfinite(val)) = inf;
            [best, k] = min(val);
            if best < r.'*r
                gain = (r.'*r - best) / (r.'*r);
                c = c + alphas(k)*dc;
                r = Rn(:, k);
                if alphas(k) == 1
                    mu = max(mu/5, 1e-8);
                else
                    mu = mu*2;
                end
                accepted = true;
                break;
            end
            mu = mu*10;
        end
        if ~accepted || gain < 1e-9
            break;
        end
    end
end
