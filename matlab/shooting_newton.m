function [Y, s, iter, F] = shooting_newton(x0, s0, p, tol, max_iter, N)
% Пристрелка: Ньютон с демпфированием шага и регуляризацией (Levenberg–Marquardt).
    sc = [1e-2; 1e-1; 5; 10; 4; 1000];
    q = s0 ./ sc;
    mu = 1e-2;

    [F, Y] = shooting_eval(q, sc, x0, p, N);
    for iter = 0:max_iter
        fprintf('Итерация %2d | ||F|| = %.3e\n', iter, norm(F));
        if norm(F) < tol || iter == max_iter
            break;
        end

        J = numeric_jacobian(@(qq) shooting_eval_F(qq, sc, x0, p, N), q);
        A = J' * J + mu * eye(6);
        d = -A \ (J' * F);

        a = 1;
        accepted = false;
        Fn = F;
        Yn = Y;
        while a > 1e-6
            qn = q + a * d;
            [Fn, Yn] = shooting_eval(qn, sc, x0, p, N);
            if all(isfinite(Fn)) && norm(Fn) < norm(F)
                accepted = true;
                break;
            end
            a = a / 2;
        end

        if ~accepted
            mu = min(mu * 10, 1e8);
            if mu >= 1e8
                warning('shooting_newton:НеудачныйШаг', ...
                    'Не удалось уменьшить невязку на шаге Ньютона.');
                break;
            end
            continue;
        end

        if norm(Fn) < 0.25 * norm(F)
            mu = max(mu / 10, 1e-10);
        else
            mu = min(mu * 3, 1e6);
        end
        q = qn;
        F = Fn;
        Y = Yn;
    end
    s = q .* sc;
end

function F = shooting_eval_F(q, sc, x0, p, N)
    F = shooting_eval(q, sc, x0, p, N);
end

function [F, Y] = shooting_eval(q, sc, x0, p, N)
    t = linspace(0, p.tf, N);
    Y = RK4(t, [x0(:); q(:) .* sc(:)], p);
    F = residual_terminal(Y(:, end), p);
end

function J = numeric_jacobian(fun, q)
    F0 = fun(q);
    n = numel(q);
    m = numel(F0);
    J = zeros(m, n);
    for j = 1:n
        h = 1e-5 * max(1, abs(q(j)));
        dq = zeros(n, 1);
        dq(j) = h;
        J(:, j) = (fun(q + dq) - F0) / h;
    end
end