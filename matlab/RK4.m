function Y = RK4(t, Y0, p)
% Классическая схема РК4 по равномерной сетке t.
    N = numel(t);
    Y = zeros(numel(Y0), N);
    Y(:, 1) = Y0(:);
    for k = 1:N-1
        h = t(k+1) - t(k);
        K1 = f_ode(Y(:, k), p);
        K2 = f_ode(Y(:, k) + 0.5*h*K1, p);
        K3 = f_ode(Y(:, k) + 0.5*h*K2, p);
        K4 = f_ode(Y(:, k) + h*K3, p);
        Y(:, k+1) = Y(:, k) + (h/6)*(K1 + 2*K2 + 2*K3 + K4);
    end
end