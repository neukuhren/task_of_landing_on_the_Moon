function fit = ga_control_fitness(Q, p, x0, N)
% Пригодность программ управления: столбец Q — значения u/Umax в равноотстоящих узлах.
% fit = J + штраф за терминальные ошибки (h, Vn, Vr) и за уход под поверхность.
    m = size(Q, 2);
    h = p.tf / N;
    U = p.Umax * (interp1(linspace(0, p.tf, size(Q, 1)), eye(size(Q, 1)), (0:2*N) * h/2) * Q);
    Y = repmat(x0(:), 1, m);
    J = zeros(1, m);
    minh = inf(1, m);
    for k = 0:N
        R = sqrt(Y(1,:).^2 + Y(2,:).^2);
        H = R - p.Rm;
        Vn = (Y(1,:).*Y(4,:) - Y(2,:).*Y(3,:)) ./ R;
        Vr = (Y(1,:).*Y(3,:) + Y(2,:).*Y(4,:)) ./ R;
        minh = min(minh, H);
        weight = h;
        if k == 0 || k == N
            weight = h/2;
        end
        J = J + weight * ((H/p.h_ref).^2 + (Vn/p.Vn_ref).^2 + (Vr/p.Vr_ref).^2 + U(2*k+1,:).^2);
        if k < N
            um = U(2*k+2,:);
            K1 = f_state(Y, U(2*k+1,:), p);
            K2 = f_state(Y + h/2*K1, um, p);
            K3 = f_state(Y + h/2*K2, um, p);
            K4 = f_state(Y + h*K3, U(2*k+3,:), p);
            Y = Y + h/6*(K1 + 2*K2 + 2*K3 + K4);
        end
    end
    fit = J + (H - p.h_term).^2 + (Vn - p.Vn_term).^2 + (Vr - p.Vr_term).^2 ...
            + 10 * max(0, -minh).^2;
    fit(~isfinite(fit)) = 1e30;
end
