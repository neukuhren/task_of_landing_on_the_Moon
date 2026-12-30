function F = residual_from_q(q, sc, x0, p, N)
% Невязки краевой задачи как функция нормированного q = lambda(0)./sc.
    t = linspace(0, p.tf, N);
    Y = RK4(t, [x0(:); q(:) .* sc(:)], p);
    F = residual_terminal(Y(:, end), p);
end