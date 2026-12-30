function [Y, s, iter, F] = shooting_newton(x0, s0, p, tol, max_iter, N)
% Пристрелка: Ньютон с регуляризацией (Левенберг–Марквардт) и дроблением шага.
    sc = [1e-2; 1e-1; 5; 10; 4; 1000];
    q = s0(:) ./ sc;
    mu = 1e-2;
    alphas = 0.5 .^ (0:7);

    F = residuals(q, sc, x0, p, N);
    for iter = 0:max_iter
        if mod(iter, 10) == 0 || norm(F) < tol
            fprintf('Итерация %3d | ||F|| = %.3e\n', iter, norm(F));
        end
        if norm(F) < tol || iter == max_iter
            break;
        end

        % Центральные разности: задача плохо обусловлена (старшее сингулярное
        % число якобиана ~1e9), односторонние разности дают неверное направление.
        h = 1e-8 * max(1, abs(q));
        Q = repmat(q, 1, 12) + [diag(h), -diag(h)];
        Fd = residuals(Q, sc, x0, p, N);
        J = (Fd(:, 1:6) - Fd(:, 7:12)) ./ repmat(2*h.', 6, 1);

        accepted = false;
        while mu < 1e10
            d = -[J; sqrt(mu)*eye(6)] \ [F; zeros(6, 1)];
            Fn = residuals(repmat(q, 1, numel(alphas)) + d*alphas, sc, x0, p, N);
            nrm = sqrt(sum(Fn.^2, 1));
            nrm(~isfinite(nrm) | imag(nrm) ~= 0) = inf;
            [best, k] = min(nrm);
            if best < norm(F)
                if alphas(k) == 1
                    mu = max(mu/10, 1e-12);
                else
                    mu = min(mu*3, 1e6);
                end
                q = q + alphas(k)*d;
                F = Fn(:, k);
                accepted = true;
                break;
            end
            mu = mu * 10;
        end
        if ~accepted
            fprintf('Итерация %3d | ||F|| = %.3e: уменьшить невязку не удаётся.\n', ...
                iter, norm(F));
            break;
        end
    end
    s = q .* sc;
    Y = RK4(linspace(0, p.tf, N), [x0(:); s], p);
end

function F = residuals(Q, sc, x0, p, N)
    Yf = rk4_final(x0, Q .* repmat(sc, 1, size(Q, 2)), p, N);
    F = zeros(6, size(Q, 2));
    for j = 1:size(Q, 2)
        F(:, j) = residual_terminal(Yf(:, j), p);
    end
end
