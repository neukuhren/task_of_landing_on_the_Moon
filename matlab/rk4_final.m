function Yf = rk4_final(x0, S, p, N)
% РК4 сразу для нескольких векторов lambda(0) (столбцы S); возвращает только Y(tf).
% Нужен для якобиана и дробления шага: один векторный проход вместо многих скалярных.
    Y = [repmat(x0(:), 1, size(S, 2)); S];
    h = p.tf / (N - 1);
    for k = 1:N-1
        K1 = f_ode(Y, p);
        K2 = f_ode(Y + 0.5*h*K1, p);
        K3 = f_ode(Y + 0.5*h*K2, p);
        K4 = f_ode(Y + h*K3, p);
        Y = Y + (h/6)*(K1 + 2*K2 + 2*K3 + K4);
    end
    Yf = Y;
end
