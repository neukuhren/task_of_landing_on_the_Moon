function [Z, ok, it, nr] = multiple_shooting(Z, p, NS, maxit, tol)
% Многоточечная пристрелка для краевой задачи ПМП.
% Z (12 x M) — [x; lambda] в начале каждого из M равных участков,
% Z(1:6,1) = x0 фиксировано; NS шагов РК4 на участок.
% Шаг Ньютона дробится по естественному критерию монотонности ||J\r||.
    M = size(Z, 2);
    SZ = [1e5; 1e4; 1e3; 1e2; 1e2; 1; 1e-2; 1e-1; 5; 10; 4; 1000];
    OFF = [0; p.Rm; 0; 0; 1000; 0; zeros(6, 1)];
    x0 = Z(1:6, 1);
    W = (Z - OFF) ./ SZ;
    w = [W(7:12, 1); reshape(W(:, 2:end), [], 1)];
    n = numel(w);
    fd = 1e-7;
    ok = false;

    for it = 0:maxit
        Z = nodes(w, x0, SZ, OFF, M);
        cols = repmat(Z, 1, 13);
        for i = 1:12
            cols(i, i*M + (1:M)) = cols(i, i*M + (1:M)) + fd*SZ(i);
        end
        E = reshape(propagate(cols, p, M, NS), 12, M, 13);
        base = E(:, :, 1);
        r = defects(base, Z, p, SZ, M);
        nr = norm(r);
        if nr < tol
            ok = true;
            return;
        end
        if it == maxit || ~isfinite(nr)
            return;
        end

        J = zeros(n, n);
        for k = 1:M
            Phi = (reshape(E(:, k, 2:13), 12, 12) - repmat(base(:, k), 1, 12)) / fd;
            if k == 1
                cs = 1:6;
                sel = 7:12;
            else
                cs = 6 + 12*(k-2) + (1:12);
                sel = 1:12;
            end
            if k < M
                rows = 12*(k-1) + (1:12);
                J(rows, cs) = Phi(:, sel) ./ SZ;
                J(rows, 6 + 12*(k-1) + (1:12)) = -eye(12);
            else
                F0 = residual_terminal(base(:, M), p);
                T = zeros(6, 12);
                for i = 1:12
                    T(:, i) = (residual_terminal(E(:, M, i+1), p) - F0) / fd;
                end
                J(n-5:n, cs) = T(:, sel);
            end
        end

        d = -J \ r;
        nd = norm(d);
        a = 1;
        while true
            Zn = nodes(w + a*d, x0, SZ, OFF, M);
            rn = defects(propagate(Zn, p, M, NS), Zn, p, SZ, M);
            if all(isfinite(rn)) && (norm(J \ rn) < (1 - a/4)*nd || norm(rn) < tol)
                break;
            end
            a = a / 2;
            if a < 0.05
                return;
            end
        end
        w = w + a*d;
    end
end

function Z = nodes(w, x0, SZ, OFF, M)
    Z = zeros(12, M);
    Z(1:6, 1) = x0;
    Z(7:12, 1) = w(1:6) .* SZ(7:12);
    Z(:, 2:M) = reshape(w(7:end), 12, M-1) .* SZ + OFF;
end

function Y = propagate(Y, p, M, NS)
    h = p.tf / M / NS;
    for k = 1:NS
        K1 = f_ode(Y, p);
        K2 = f_ode(Y + h/2*K1, p);
        K3 = f_ode(Y + h/2*K2, p);
        K4 = f_ode(Y + h*K3, p);
        Y = Y + h/6*(K1 + 2*K2 + 2*K3 + K4);
    end
end

function r = defects(E, Z, p, SZ, M)
    d = (E(:, 1:M-1) - Z(:, 2:M)) ./ SZ;
    r = [d(:); residual_terminal(E(:, M), p)];
end
